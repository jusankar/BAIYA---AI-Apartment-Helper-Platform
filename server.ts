import 'dotenv/config';
import express from 'express';
import fs from 'fs';
import path from 'path';
import { createServer as createViteServer } from 'vite';
import { GoogleGenAI, Type } from '@google/genai';

const app = express();
const PORT = 3000;

app.use(express.json({ limit: '15mb' }));

function getGenAIClient() {
  return new GoogleGenAI({
    apiKey: process.env.GEMINI_API_KEY,
    httpOptions: {
      headers: {
        'User-Agent': 'aistudio-build',
      },
    },
  });
}

export interface PricingRuleInput {
  version: number;
  baseCharge: number;
  timeRatePerMinute: number;
  waitingRatePerMinute: number;
  travelRatePerKm: number;
  weightRatePerKg: number;
  effortMultipliers: {
    light: number;
    medium: number;
    heavy: number;
    very_heavy: number;
  };
  complexityCharges: {
    simple: number;
    medium: number;
    complex: number;
    very_complex: number;
  };
  specialConditionCharges: {
    difficult_access: number;
    multiple_locations: number;
    additional_assistance: number;
    exceptional_conditions: number;
  };
  minimumPayment: number;
  maximumPayment: number;
  deviationThresholdPercent: number;
  roundingRule: 'nearest_1' | 'nearest_5' | 'nearest_10';
  platformFeeModel: 'fixed' | 'percentage' | 'subscription';
  platformFeeFixed: number;
  platformFeePercentage: number;
  monthlySubscriptionFee: number;
  serviceProfiles?: Record<string, string[]>;
}

const DEFAULT_PRICING_RULES: PricingRuleInput = {
  version: 1,
  baseCharge: 15,
  timeRatePerMinute: 1.0,
  waitingRatePerMinute: 0.75,
  travelRatePerKm: 10,
  weightRatePerKg: 2.0,
  effortMultipliers: {
    light: 0,
    medium: 15,
    heavy: 30,
    very_heavy: 55,
  },
  complexityCharges: {
    simple: 0,
    medium: 10,
    complex: 25,
    very_complex: 45,
  },
  specialConditionCharges: {
    difficult_access: 15,
    multiple_locations: 20,
    additional_assistance: 25,
    exceptional_conditions: 30,
  },
  minimumPayment: 20,
  maximumPayment: 600,
  deviationThresholdPercent: 25,
  roundingRule: 'nearest_5',
  platformFeeModel: 'fixed',
  platformFeeFixed: 5,
  platformFeePercentage: 8,
  monthlySubscriptionFee: 150,
  serviceProfiles: {
    grocery_shopping: ['time', 'distance', 'weight', 'number_of_items', 'effort'],
    electricity_bill_payment: ['time', 'distance', 'waiting_time'],
    train_ticket_assistance: ['time', 'complexity'],
    high_shelf_assistance: ['time', 'weight', 'effort'],
    laundry_ironing: ['time', 'distance', 'number_of_items'],
    home_arrangement: ['time', 'effort', 'complexity'],
    elderly_walking_assistance: ['time', 'distance', 'effort'],
    other_work: ['time', 'distance', 'effort', 'complexity'],
  },
};

function applyRounding(value: number, rule: 'nearest_1' | 'nearest_5' | 'nearest_10' = 'nearest_5'): number {
  if (rule === 'nearest_10') return Math.round(value / 10) * 10;
  if (rule === 'nearest_5') return Math.round(value / 5) * 5;
  return Math.round(value);
}

/**
 * Section 8.6 & 9.3: Deterministic, configurable Pricing Calculation Engine
 * Runs server-side to guarantee financial integrity and prevent double-charging.
 */
function calculatePricingBreakdown(
  workType: string,
  params: {
    durationMinutes: number;
    waitingMinutes?: number;
    distanceKm: number;
    weightKg: number;
    numberOfItems: number;
    physicalEffort: 'light' | 'medium' | 'heavy' | 'very_heavy';
    complexity: 'simple' | 'medium' | 'complex' | 'very_complex';
    specialConditions?: string[];
  },
  rulesInput?: Partial<PricingRuleInput>
) {
  const rules: PricingRuleInput = {
    ...DEFAULT_PRICING_RULES,
    ...rulesInput,
    effortMultipliers: { ...DEFAULT_PRICING_RULES.effortMultipliers, ...(rulesInput?.effortMultipliers || {}) },
    complexityCharges: { ...DEFAULT_PRICING_RULES.complexityCharges, ...(rulesInput?.complexityCharges || {}) },
    specialConditionCharges: { ...DEFAULT_PRICING_RULES.specialConditionCharges, ...(rulesInput?.specialConditionCharges || {}) },
    serviceProfiles: { ...DEFAULT_PRICING_RULES.serviceProfiles, ...(rulesInput?.serviceProfiles || {}) },
  };

  const activeProfile =
    rules.serviceProfiles?.[workType] ||
    rules.serviceProfiles?.other_work ||
    ['time', 'distance', 'effort', 'complexity'];

  const baseCharge = rules.baseCharge;

  // Time Charge
  let timeCharge = 0;
  if (activeProfile.includes('time')) {
    timeCharge += Math.max(0, params.durationMinutes) * rules.timeRatePerMinute;
  }
  if (activeProfile.includes('waiting_time') && params.waitingMinutes) {
    timeCharge += Math.max(0, params.waitingMinutes) * rules.waitingRatePerMinute;
  }
  timeCharge = Math.round(timeCharge);

  // Travel Charge
  let travelCharge = 0;
  if (activeProfile.includes('distance')) {
    travelCharge = Math.round(Math.max(0, params.distanceKm) * rules.travelRatePerKm);
  }

  // Physical Effort Charge
  let effortCharge = 0;
  if (activeProfile.includes('effort')) {
    effortCharge = rules.effortMultipliers[params.physicalEffort] ?? 0;
  }

  // Weight / Load Charge — prevent double charging with effort when light load (<3kg)
  let weightCharge = 0;
  if (activeProfile.includes('weight') && params.weightKg > 2) {
    weightCharge = Math.round((params.weightKg - 2) * rules.weightRatePerKg);
  } else if (
    activeProfile.includes('number_of_items') &&
    !activeProfile.includes('weight') &&
    params.numberOfItems > 5
  ) {
    weightCharge = Math.round((params.numberOfItems - 5) * 1.5);
  }

  // Complexity Charge — only applied when complexity is in the service profile (prevents double-charging with effort)
  let complexityCharge = 0;
  if (activeProfile.includes('complexity')) {
    complexityCharge = rules.complexityCharges[params.complexity] ?? 0;
  }

  // Special Conditions
  let specialConditionCharge = 0;
  if (Array.isArray(params.specialConditions)) {
    for (const cond of params.specialConditions) {
      const key = cond as keyof typeof rules.specialConditionCharges;
      if (rules.specialConditionCharges[key]) {
        specialConditionCharge += rules.specialConditionCharges[key];
      }
    }
  }

  const rawBaiyaPayment =
    baseCharge +
    timeCharge +
    travelCharge +
    effortCharge +
    weightCharge +
    complexityCharge +
    specialConditionCharge;

  const clampedBaiyaPayment = Math.min(
    rules.maximumPayment,
    Math.max(rules.minimumPayment, rawBaiyaPayment)
  );
  const baiyaPayment = applyRounding(clampedBaiyaPayment, rules.roundingRule);

  // Platform Fee Calculation (Section 9.2 & 9.3)
  let platformFee = 0;
  if (rules.platformFeeModel === 'fixed') {
    platformFee = rules.platformFeeFixed;
  } else if (rules.platformFeeModel === 'percentage') {
    platformFee = Math.round((baiyaPayment * rules.platformFeePercentage) / 100);
  } else {
    // Monthly apartment subscription model covers per-job fee (0 per work order)
    platformFee = 0;
  }

  const totalHouseOwnerPayment = baiyaPayment + platformFee;

  return {
    baseCharge,
    timeCharge,
    travelCharge,
    effortCharge,
    weightCharge,
    complexityCharge,
    specialConditionCharge,
    baiyaPayment,
    platformFee,
    totalHouseOwnerPayment,
    estimatedMin: Math.max(rules.minimumPayment, applyRounding(baiyaPayment * 0.9, rules.roundingRule)),
    estimatedMax: Math.min(rules.maximumPayment, applyRounding(baiyaPayment * 1.15, rules.roundingRule)),
    appliedParameters: activeProfile,
    ruleVersion: rules.version,
  };
}

// POST /api/ai/analyze-request
// 1. Optional Speech-to-Text with gemini-3.5-transcribe
// 2. Multilingual detection, translation & structured work assessment with gemini-4-hydrogen
// 3. Deterministic estimated pricing engine
app.post('/api/ai/analyze-request', async (req, res) => {
  try {
    const {
      text,
      audioBase64,
      audioMimeType = 'audio/webm',
      targetLanguage = 'Hindi',
      pricingRules,
    } = req.body;

    const ai = getGenAIClient();
    let inputTranscript = (text || '').trim();

    // Step 1: If voice recording is attached and no transcript yet, transcribe via gemini-3.5-transcribe
    if (audioBase64) {
      const cleanBase64 = audioBase64.includes(',') ? audioBase64.split(',')[1] : audioBase64;
      const transcriptionResp = await ai.models.generateContent({
        model: 'gemini-3.5-transcribe',
        contents: {
          parts: [
            {
              inlineData: {
                mimeType: audioMimeType,
                data: cleanBase64,
              },
            },
            {
              text: 'Transcribe this spoken apartment resident request accurately in its original spoken script and language.',
            },
          ],
        },
      });
      const transcribed = (transcriptionResp.text || '').trim();
      if (transcribed) {
        inputTranscript = inputTranscript ? `${inputTranscript} (${transcribed})` : transcribed;
      }
    }

    if (!inputTranscript) {
      return res.status(400).json({ error: 'Please provide either a voice recording or text request.' });
    }

    // Step 2: Structured AI Assessment + Language Detection + Translation using gemini-4-hydrogen
    const assessmentPrompt = `You are the AI engine for BAIYA, an apartment helper service platform.
Analyze the following apartment resident (House Owner) request and return a structured JSON assessment.

House Owner Request: "${inputTranscript}"
Baiya's Preferred Language for Translation: "${targetLanguage}"

Rules:
1. Automatically detect the original language (e.g., Tamil, English, Hindi, Telugu, Kannada, Malayalam).
2. Translate the request clearly and naturally into "${targetLanguage}" so the apartment helper (Baiya) can listen to and read it easily.
3. Classify work_type into one of:
   - "grocery_shopping"
   - "electricity_bill_payment"
   - "train_ticket_assistance"
   - "high_shelf_assistance"
   - "laundry_ironing"
   - "home_arrangement"
   - "elderly_walking_assistance"
   - "other_work"
4. Differentiate small tasks vs heavy tasks carefully:
   - Small purchase (e.g., 100g sugar, nearby shop 500m, 5-10 mins) -> physical_effort: "light", estimated_weight_kg: 0.2, estimated_distance_km: 0.5, estimated_duration_minutes: 10.
   - Large purchase (e.g., 25kg rice + groceries, market 2km away, 60-90 mins) -> physical_effort: "heavy", estimated_weight_kg: 25, estimated_distance_km: 2.0, estimated_duration_minutes: 75.
5. Do not invent unknown parameters if completely irrelevant; set reasonable estimates for pricing calculation and list any ambiguous items in missing_parameters.`;

    const aiResponse = await ai.models.generateContent({
      model: 'gemini-4-hydrogen',
      contents: assessmentPrompt,
      config: {
        responseMimeType: 'application/json',
        responseSchema: {
          type: Type.OBJECT,
          properties: {
            detected_language: { type: Type.STRING, description: 'Detected language of the House Owner request (e.g. Tamil, English, Hindi, Telugu, Kannada, Malayalam).' },
            original_text_cleaned: { type: Type.STRING, description: 'Original request text in its original language.' },
            translated_text: { type: Type.STRING, description: 'Request translated into Baiya preferred language.' },
            work_type: {
              type: Type.STRING,
              description: 'One of grocery_shopping, electricity_bill_payment, train_ticket_assistance, high_shelf_assistance, laundry_ironing, home_arrangement, elderly_walking_assistance, other_work',
            },
            work_type_label: { type: Type.STRING, description: 'Clean display title for the identified work type.' },
            is_urgent: { type: Type.BOOLEAN, description: 'True if the resident indicates an emergency or urgent need.' },
            parameters: {
              type: Type.OBJECT,
              properties: {
                number_of_items: { type: Type.NUMBER, description: 'Estimated count of items/clothes/tickets (0 if not applicable).' },
                estimated_weight_kg: { type: Type.NUMBER, description: 'Estimated weight in kg (0 if not applicable).' },
                estimated_duration_minutes: { type: Type.NUMBER, description: 'Estimated duration in minutes.' },
                estimated_distance_km: { type: Type.NUMBER, description: 'Estimated travel distance in km (0 if inside the house).' },
                waiting_time_minutes: { type: Type.NUMBER, description: 'Estimated queue/waiting time in minutes.' },
                physical_effort: { type: Type.STRING, description: 'One of light, medium, heavy, very_heavy' },
                complexity: { type: Type.STRING, description: 'One of simple, medium, complex, very_complex' },
                special_conditions: {
                  type: Type.ARRAY,
                  items: { type: Type.STRING },
                  description: 'Applicable special conditions from difficult_access, multiple_locations, additional_assistance, exceptional_conditions',
                },
              },
              required: [
                'number_of_items',
                'estimated_weight_kg',
                'estimated_duration_minutes',
                'estimated_distance_km',
                'waiting_time_minutes',
                'physical_effort',
                'complexity',
                'special_conditions',
              ],
            },
            confidence: { type: Type.NUMBER, description: 'Confidence score between 0.0 and 1.0' },
            missing_parameters: {
              type: Type.ARRAY,
              items: { type: Type.STRING },
              description: 'List of parameters that Baiya should confirm upon completion.',
            },
            requires_confirmation: { type: Type.BOOLEAN, description: 'True if Baiya needs to confirm weight/distance/time after completion.' },
            reasoning_summary: { type: Type.STRING, description: '1-sentence explanation of effort and parameter selection.' },
          },
          required: [
            'detected_language',
            'original_text_cleaned',
            'translated_text',
            'work_type',
            'work_type_label',
            'is_urgent',
            'parameters',
            'confidence',
            'missing_parameters',
            'requires_confirmation',
            'reasoning_summary',
          ],
        },
      },
    });

    const parsed = JSON.parse((aiResponse.text || '{}').trim());
    const p = parsed.parameters || {};
    const effort = (['light', 'medium', 'heavy', 'very_heavy'].includes(p.physical_effort)
      ? p.physical_effort
      : 'light') as 'light' | 'medium' | 'heavy' | 'very_heavy';
    const complexity = (['simple', 'medium', 'complex', 'very_complex'].includes(p.complexity)
      ? p.complexity
      : 'simple') as 'simple' | 'medium' | 'complex' | 'very_complex';

    const estimatedPricing = calculatePricingBreakdown(
      parsed.work_type || 'other_work',
      {
        durationMinutes: Number(p.estimated_duration_minutes) || 15,
        waitingMinutes: Number(p.waiting_time_minutes) || 0,
        distanceKm: Number(p.estimated_distance_km) || 0,
        weightKg: Number(p.estimated_weight_kg) || 0,
        numberOfItems: Number(p.number_of_items) || 1,
        physicalEffort: effort,
        complexity,
        specialConditions: Array.isArray(p.special_conditions) ? p.special_conditions : [],
      },
      pricingRules
    );

    return res.json({
      transcript: parsed.original_text_cleaned || inputTranscript,
      detectedLanguage: parsed.detected_language || 'English',
      translatedText: parsed.translated_text || inputTranscript,
      targetLanguage,
      isUrgent: Boolean(parsed.is_urgent),
      aiAssessment: {
        work_type: parsed.work_type || 'other_work',
        work_type_label: parsed.work_type_label || 'General Assistance',
        parameters: {
          number_of_items: Number(p.number_of_items) || 0,
          estimated_weight_kg: Number(p.estimated_weight_kg) || 0,
          estimated_duration_minutes: Number(p.estimated_duration_minutes) || 15,
          estimated_distance_km: Number(p.estimated_distance_km) || 0,
          waiting_time_minutes: Number(p.waiting_time_minutes) || 0,
          physical_effort: effort,
          complexity,
          special_conditions: Array.isArray(p.special_conditions) ? p.special_conditions : [],
        },
        confidence: Number(parsed.confidence) || 0.9,
        missing_parameters: Array.isArray(parsed.missing_parameters) ? parsed.missing_parameters : [],
        requires_confirmation: Boolean(parsed.requires_confirmation),
        reasoning_summary: parsed.reasoning_summary || 'AI analyzed work duration, effort, and distance.',
      },
      estimatedPricing,
    });
  } catch (error: unknown) {
    console.error('Error in /api/ai/analyze-request:', error);
    const message = error instanceof Error ? error.message : 'Failed to analyze request with Gemini AI';
    return res.status(500).json({ error: message });
  }
});

// POST /api/ai/tts
// Generates voice output in Baiya's preferred language using gemini-3.8-flash-lite-tts
app.post('/api/ai/tts', async (req, res) => {
  try {
    const { text, language = 'Hindi' } = req.body;
    if (!text || typeof text !== 'string') {
      return res.status(400).json({ error: 'Text is required for speech generation.' });
    }

    const ai = getGenAIClient();
    const response = await ai.models.generateContent({
      model: 'gemini-3.8-flash-lite-tts',
      contents: [
        {
          role: 'user',
          parts: [
            {
              text: `Read this apartment work request clearly in ${language}: ${text}`,
              speechMetadata: {
                style: 'Clear, helpful, friendly voice assistant',
              },
            },
          ],
        },
      ],
      config: {
        responseModalities: ['AUDIO'],
        speechConfig: {
          voiceConfig: {
            prebuiltVoiceConfig: { voiceName: 'Kore' },
          },
        },
      },
    });

    const base64Audio = response.candidates?.[0]?.content?.parts?.[0]?.inlineData?.data;
    if (!base64Audio) {
      return res.status(500).json({ error: 'No audio data returned from Gemini TTS model.' });
    }

    return res.json({
      audioBase64: base64Audio,
      mimeType: 'audio/wav',
    });
  } catch (error: unknown) {
    console.error('Error in /api/ai/tts:', error);
    const message = error instanceof Error ? error.message : 'Failed to synthesize voice output';
    return res.status(500).json({ error: message });
  }
});

// POST /api/pricing/calculate-final
// Server-side deterministic calculation of final Baiya payment & platform fee after work completion
app.post('/api/pricing/calculate-final', (req, res) => {
  try {
    const {
      workType = 'other_work',
      actualParameters,
      pricingRules,
      estimatedBaiyaPayment = 0,
    } = req.body;

    const breakdown = calculatePricingBreakdown(
      workType,
      {
        durationMinutes: Number(actualParameters?.durationMinutes) || 15,
        waitingMinutes: Number(actualParameters?.waitingMinutes) || 0,
        distanceKm: Number(actualParameters?.distanceKm) || 0,
        weightKg: Number(actualParameters?.weightKg) || 0,
        numberOfItems: Number(actualParameters?.numberOfItems) || 1,
        physicalEffort: actualParameters?.physicalEffort || 'light',
        complexity: actualParameters?.complexity || 'simple',
        specialConditions: actualParameters?.specialConditions || [],
      },
      pricingRules
    );

    const thresholdPercent = Number(pricingRules?.deviationThresholdPercent ?? DEFAULT_PRICING_RULES.deviationThresholdPercent);
    let deviationPercent = 0;
    if (estimatedBaiyaPayment > 0) {
      deviationPercent = Math.round(((breakdown.baiyaPayment - estimatedBaiyaPayment) / estimatedBaiyaPayment) * 100);
    }

    const requiresAdminVerification =
      deviationPercent > thresholdPercent || Boolean(actualParameters?.unexpectedComplexityFlag);

    return res.json({
      finalPricing: {
        ...breakdown,
        deviationPercent,
        requiresAdminVerification,
      },
      adminVerificationStatus: requiresAdminVerification ? 'pending' : 'not_required',
    });
  } catch (error: unknown) {
    console.error('Error in /api/pricing/calculate-final:', error);
    const message = error instanceof Error ? error.message : 'Failed to calculate final pricing';
    return res.status(500).json({ error: message });
  }
});

// GET /api/flutter/project
// Returns all real native Flutter/Dart mobile project files from /flutter_app/ and /firestore.rules
app.get('/api/flutter/project', (_req, res) => {
  try {
    const baseDir = path.join(process.cwd(), 'flutter_app');
    const files: { path: string; content: string }[] = [];

    function walkDir(currentPath: string, relPrefix: string) {
      if (!fs.existsSync(currentPath)) return;
      const entries = fs.readdirSync(currentPath, { withFileTypes: true });
      for (const entry of entries) {
        const fullPath = path.join(currentPath, entry.name);
        const relPath = relPrefix ? `${relPrefix}/${entry.name}` : entry.name;
        if (entry.isDirectory()) {
          walkDir(fullPath, relPath);
        } else {
          files.push({
            path: `flutter_app/${relPath}`,
            content: fs.readFileSync(fullPath, 'utf-8'),
          });
        }
      }
    }

    walkDir(baseDir, '');

    const rulesPath = path.join(process.cwd(), 'firestore.rules');
    if (fs.existsSync(rulesPath)) {
      files.push({
        path: 'firestore.rules',
        content: fs.readFileSync(rulesPath, 'utf-8'),
      });
    }

    return res.json({ files });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : 'Unable to read Flutter project files';
    return res.status(500).json({ error: message });
  }
});

async function startServer() {
  if (process.env.NODE_ENV !== 'production') {
    const vite = await createViteServer({
      server: { middlewareMode: true },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  } else {
    const distPath = path.join(process.cwd(), 'dist');
    app.use(express.static(distPath));
    app.get('*', (_req, res) => {
      res.sendFile(path.join(distPath, 'index.html'));
    });
  }

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`BAIYA server running on http://localhost:${PORT}`);
  });
}

startServer();
