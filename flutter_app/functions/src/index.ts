/**
 * Firebase Cloud Functions for BAIYA Mobile Application (Section 3, 8, 9, 12, 14)
 * - Keeps Gemini API keys strictly on the backend (never exposed in the Flutter mobile binary)
 * - Executes deterministic pricing calculations & transactional financial ledger updates
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { GoogleGenAI, Type } from '@google/genai';

admin.initializeApp();
const db = admin.firestore();

export const createWorkOrderWithGeminiAI = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }

    const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });
    const { apartmentId, houseId, doorNumber, ownerId, ownerName, text, targetLanguage = 'Hindi' } = data;

    const aiResp = await ai.models.generateContent({
      model: 'gemini-4-hydrogen',
      contents: `Analyze apartment helper request: "${text}". Translate to ${targetLanguage} and classify work_type, duration, distance, weight, physical_effort, complexity.`,
      config: {
        responseMimeType: 'application/json',
        responseSchema: {
          type: Type.OBJECT,
          properties: {
            detected_language: { type: Type.STRING },
            translated_text: { type: Type.STRING },
            work_type: { type: Type.STRING },
            estimated_duration_minutes: { type: Type.NUMBER },
            estimated_distance_km: { type: Type.NUMBER },
            estimated_weight_kg: { type: Type.NUMBER },
            physical_effort: { type: Type.STRING },
            is_urgent: { type: Type.BOOLEAN },
          },
        },
      },
    });

    const parsed = JSON.parse(aiResp.text || '{}');
    const baseCharge = 15;
    const timeCharge = Math.round((parsed.estimated_duration_minutes || 15) * 1.0);
    const travelCharge = Math.round((parsed.estimated_distance_km || 0) * 10);
    const effortCharge = parsed.physical_effort === 'heavy' ? 30 : parsed.physical_effort === 'medium' ? 15 : 0;
    const weightCharge = (parsed.estimated_weight_kg || 0) > 2 ? Math.round((parsed.estimated_weight_kg - 2) * 2) : 0;
    const baiyaPayment = baseCharge + timeCharge + travelCharge + effortCharge + weightCharge;
    const platformFee = 5;

    const orderRef = db.collection('work_orders').doc();
    await db.runTransaction(async (tx) => {
      tx.set(orderRef, {
        id: orderRef.id,
        requestId: `REQ-${Date.now()}`,
        apartmentId,
        houseId,
        doorNumber,
        ownerId,
        ownerName,
        originalText: text,
        originalLanguage: parsed.detected_language || 'Tamil',
        translatedText: parsed.translated_text || text,
        targetLanguage,
        status: 'new',
        isUrgent: Boolean(parsed.is_urgent),
        estimatedPricing: {
          baseCharge,
          timeCharge,
          travelCharge,
          effortCharge,
          weightCharge,
          baiyaPayment,
          platformFee,
          totalHouseOwnerPayment: baiyaPayment + platformFee,
        },
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString(),
      });

      tx.update(db.collection('houses').doc(houseId), {
        currentStatus: parsed.is_urgent ? 'red' : 'orange',
        pendingRequestsCount: admin.firestore.FieldValue.increment(1),
        updatedAt: new Date().toISOString(),
      });
    });

    return { workOrderId: orderRef.id };
  }
);
