import React, { useState, useRef } from 'react';
import {
  Apartment,
  AppUser,
  HouseUnit,
  OwnerBill,
  WorkOrder,
} from '../types';
import {
  Mic,
  Square,
  Play,
  Send,
  MessageSquareText,
  ListChecks,
  ReceiptIndianRupee,
  Loader2,
  XCircle,
  CheckCircle2,
  Home,
  Volume2,
  Download,
} from 'lucide-react';
import {
  downloadMonthlyReportPdf,
  limitReportDescription,
} from '../utils/pdfReportGenerator';

interface HouseOwnerModuleProps {
  currentUser: AppUser;
  apartments: Apartment[];
  houses: HouseUnit[];
  workOrders: WorkOrder[];
  ownerBills: OwnerBill[];
  onSelectHouseOwnerHouse: (house: HouseUnit) => void;
  onSubmitNewRequest: (payload: {
    text: string;
    audioBase64?: string;
    audioMimeType?: string;
    house: HouseUnit;
    apartment: Apartment;
  }) => Promise<void>;
  onCancelRequest: (order: WorkOrder) => Promise<void>;
}

const MULTILINGUAL_QUICK_EXAMPLES = [
  {
    lang: 'Tamil (Scenario B - Heavy Grocery)',
    text: 'காய்கறி கடையில் காய்கறி மற்றும் 25 கிலோ அரிசி மூட்டை வாங்கி கொண்டு வாருங்கள். மார்க்கெட் 2 கி.மீ தூரத்தில் உள்ளது.',
  },
  {
    lang: 'English (Scenario A - Small Grocery)',
    text: 'Please buy 100g sugar from the shop 500 metres away.',
  },
  {
    lang: 'Telugu (Electricity Bill)',
    text: 'కరెంట్ బిల్లు కట్టి రండి, ఆఫీస్ 1.5 కి.మీ దూరంలో ఉంది.',
  },
  {
    lang: 'Hindi (Urgent High Shelf)',
    text: 'अर्जेंट: ऊपर के शेल्फ से भारी सूटकेस नीचे उतारने में तुरंत मदद चाहिए।',
  },
  {
    lang: 'Malayalam (Elderly Walking)',
    text: 'വൈകുന്നേരം പാർക്കിൽ 30 മിനിറ്റ് നടക്കാൻ അച്ഛനെ സഹായിക്കണം.',
  },
  {
    lang: 'Kannada (Laundry & Ironing)',
    text: '೧೨ ಬಟ್ಟೆಗಳನ್ನು ಇಸ್ತ್ರಿ ಅಂಗಡಿಗೆ ಕೊಟ್ಟು ಬನ್ನಿ.',
  },
];

export const HouseOwnerModule: React.FC<HouseOwnerModuleProps> = ({
  currentUser,
  apartments,
  houses,
  workOrders,
  ownerBills,
  onSelectHouseOwnerHouse,
  onSubmitNewRequest,
  onCancelRequest,
}) => {
  const [activeView, setActiveView] = useState<
    'home' | 'voice' | 'text' | 'requests' | 'billing'
  >('home');

  // Voice recording states (Section 6.3)
  const [isRecording, setIsRecording] = useState<boolean>(false);
  const [recordingSeconds, setRecordingSeconds] = useState<number>(0);
  const [recordedAudioUrl, setRecordedAudioUrl] = useState<string | null>(null);
  const [recordedAudioBase64, setRecordedAudioBase64] = useState<string | undefined>(undefined);
  const [recordedMimeType, setRecordedMimeType] = useState<string>('audio/webm');
  const [voiceTranscriptNote, setVoiceTranscriptNote] = useState<string>('');

  // Text request state (Section 6.4)
  const [textInput, setTextInput] = useState<string>('');
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);
  const [submitSuccessMsg, setSubmitSuccessMsg] = useState<string | null>(null);
  const [submitErrorMsg, setSubmitErrorMsg] = useState<string | null>(null);

  // Selected request for detailed tracking (Section 6.5)
  const [selectedOrderId, setSelectedOrderId] = useState<string | null>(null);

  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const timerRef = useRef<number | null>(null);

  const currentHouse =
    houses.find((h) => h.id === currentUser.houseId) ||
    houses.find((h) => h.doorNumber === currentUser.doorNumber) ||
    houses[1] ||
    houses[0];

  const currentApartment =
    apartments.find((a) => a.id === currentHouse?.apartmentId) || apartments[0];

  const myOrders = workOrders.filter(
    (wo) =>
      wo.houseId === currentHouse?.id ||
      (wo.doorNumber === currentHouse?.doorNumber &&
        wo.apartmentId === currentApartment?.id)
  );

  const myBills = ownerBills.filter(
    (b) =>
      b.doorNumber === currentHouse?.doorNumber &&
      b.apartmentId === currentApartment?.id
  );

  const startVoiceRecording = async () => {
    setSubmitErrorMsg(null);
    setRecordedAudioUrl(null);
    setRecordedAudioBase64(undefined);
    chunksRef.current = [];

    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      const mimeType = MediaRecorder.isTypeSupported('audio/webm')
        ? 'audio/webm'
        : 'audio/mp4';
      setRecordedMimeType(mimeType);
      const recorder = new MediaRecorder(stream);
      mediaRecorderRef.current = recorder;

      recorder.ondataavailable = (e) => {
        if (e.data.size > 0) {
          chunksRef.current.push(e.data);
        }
      };

      recorder.onstop = () => {
        const blob = new Blob(chunksRef.current, { type: mimeType });
        const url = URL.createObjectURL(blob);
        setRecordedAudioUrl(url);

        const reader = new FileReader();
        reader.onloadend = () => {
          const base64data = reader.result as string;
          setRecordedAudioBase64(base64data);
        };
        reader.readAsDataURL(blob);
        stream.getTracks().forEach((t) => t.stop());
      };

      recorder.start();
      setIsRecording(true);
      setRecordingSeconds(0);
      timerRef.current = window.setInterval(() => {
        setRecordingSeconds((prev) => prev + 1);
      }, 1000);
    } catch {
      setSubmitErrorMsg(
        'Microphone access unavailable in this browser frame. You can tap any spoken language sample below or type your request.'
      );
    }
  };

  const stopVoiceRecording = () => {
    if (mediaRecorderRef.current && isRecording) {
      mediaRecorderRef.current.stop();
    }
    if (timerRef.current) {
      window.clearInterval(timerRef.current);
      timerRef.current = null;
    }
    setIsRecording(false);
  };

  const handleSubmission = async (textPayload: string, audioB64?: string) => {
    if (!currentHouse || !currentApartment) return;
    if (!textPayload.trim() && !audioB64) {
      setSubmitErrorMsg('Please record your voice or enter what help you need.');
      return;
    }

    setIsSubmitting(true);
    setSubmitErrorMsg(null);
    setSubmitSuccessMsg(null);

    try {
      await onSubmitNewRequest({
        text: textPayload.trim(),
        audioBase64: audioB64,
        audioMimeType: recordedMimeType,
        house: currentHouse,
        apartment: currentApartment,
      });
      setTextInput('');
      setVoiceTranscriptNote('');
      setRecordedAudioUrl(null);
      setRecordedAudioBase64(undefined);
      setSubmitSuccessMsg(
        `Your request for House [${currentHouse.doorNumber}] has been sent to Baiya! AI automatically detected the language and calculated the estimated service charge.`
      );
      setActiveView('requests');
    } catch (err: unknown) {
      setSubmitErrorMsg(
        err instanceof Error ? err.message : 'Could not submit request. Please try again.'
      );
    } finally {
      setIsSubmitting(false);
    }
  };

  const selectedOrder =
    myOrders.find((o) => o.id === selectedOrderId) || myOrders[0] || null;

  return (
    <div className="max-w-4xl mx-auto px-4 sm:px-6 py-6 pb-24">
      {/* Elderly-Friendly Clean Header (Section 6.2) */}
      <div className="bg-white border border-slate-200 rounded-3xl p-6 mb-6 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <div className="text-sm font-medium text-slate-500">
            {currentApartment?.name || 'Green Valley Apartments'} · {currentHouse?.floorName}
          </div>
          <h1 className="text-2xl sm:text-3xl font-bold text-slate-900 mt-1">
            Welcome, {currentHouse?.ownerName || currentUser.name}
          </h1>
          <p className="text-base text-slate-600 mt-1">
            Tell Baiya what help you need in your own language. No forms or categories required.
          </p>
        </div>

        {/* Door Number Selector so user can test any apartment house */}
        <div className="bg-slate-900 text-white rounded-2xl px-5 py-3.5 shrink-0 flex flex-col items-start sm:items-end">
          <span className="text-xs text-slate-300">Your Door Number</span>
          <div className="flex items-center gap-2 mt-1">
            <Home className="w-5 h-5 text-amber-400" />
            <select
              value={currentHouse?.id || ''}
              onChange={(e) => {
                const found = houses.find((h) => h.id === e.target.value);
                if (found) onSelectHouseOwnerHouse(found);
              }}
              aria-label="Select Your Door Number"
              className="bg-slate-800 text-white font-mono text-xl font-bold rounded-xl px-2.5 py-1 focus:outline-none"
            >
              {houses
                .filter((h) => h.apartmentId === currentApartment?.id)
                .map((h) => (
                  <option key={h.id} value={h.id}>
                    [{h.doorNumber}] {h.ownerName}
                  </option>
                ))}
            </select>
          </div>
        </div>
      </div>

      {/* Feedback Banner */}
      {submitSuccessMsg && (
        <div className="bg-emerald-50 border border-emerald-300 text-emerald-950 rounded-2xl p-4 mb-6 flex items-start justify-between gap-3">
          <div className="flex items-center gap-3">
            <CheckCircle2 className="w-6 h-6 text-emerald-600 shrink-0" />
            <p className="text-sm sm:text-base font-medium">{submitSuccessMsg}</p>
          </div>
          <button
            onClick={() => setSubmitSuccessMsg(null)}
            className="text-xs font-bold text-emerald-800 underline shrink-0"
          >
            Dismiss
          </button>
        </div>
      )}

      {submitErrorMsg && (
        <div className="bg-red-50 border border-red-300 text-red-950 rounded-2xl p-4 mb-6 flex items-center justify-between gap-3">
          <p className="text-sm font-medium">{submitErrorMsg}</p>
          <button
            onClick={() => setSubmitErrorMsg(null)}
            className="text-xs font-bold text-red-800 underline shrink-0"
          >
            Close
          </button>
        </div>
      )}

      {/* Minimal Large Action Buttons (Section 6.2: Large Record Request, Type Request, My Requests, Billing) */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-6">
        <button
          onClick={() => setActiveView('voice')}
          className={`min-h-[72px] p-4 rounded-2xl font-bold text-base transition-all flex flex-col items-center justify-center gap-2 border ${
            activeView === 'voice' || activeView === 'home'
              ? 'bg-slate-900 text-white border-slate-900 shadow-sm'
              : 'bg-white text-slate-900 border-slate-200 hover:bg-slate-50'
          }`}
        >
          <Mic className="w-6 h-6" />
          <span>Record Request</span>
        </button>

        <button
          onClick={() => setActiveView('text')}
          className={`min-h-[72px] p-4 rounded-2xl font-bold text-base transition-all flex flex-col items-center justify-center gap-2 border ${
            activeView === 'text'
              ? 'bg-slate-900 text-white border-slate-900 shadow-sm'
              : 'bg-white text-slate-900 border-slate-200 hover:bg-slate-50'
          }`}
        >
          <MessageSquareText className="w-6 h-6" />
          <span>Type Request</span>
        </button>

        <button
          onClick={() => setActiveView('requests')}
          className={`min-h-[72px] p-4 rounded-2xl font-bold text-base transition-all flex flex-col items-center justify-center gap-2 border ${
            activeView === 'requests'
              ? 'bg-slate-900 text-white border-slate-900 shadow-sm'
              : 'bg-white text-slate-900 border-slate-200 hover:bg-slate-50'
          }`}
        >
          <ListChecks className="w-6 h-6" />
          <span>My Requests ({myOrders.length})</span>
        </button>

        <button
          onClick={() => setActiveView('billing')}
          className={`min-h-[72px] p-4 rounded-2xl font-bold text-base transition-all flex flex-col items-center justify-center gap-2 border ${
            activeView === 'billing'
              ? 'bg-slate-900 text-white border-slate-900 shadow-sm'
              : 'bg-white text-slate-900 border-slate-200 hover:bg-slate-50'
          }`}
        >
          <ReceiptIndianRupee className="w-6 h-6" />
          <span>Monthly Bill</span>
        </button>
      </div>

      {/* VIEW 1: VOICE REQUEST (Section 6.3) */}
      {(activeView === 'home' || activeView === 'voice') && (
        <div className="bg-white border border-slate-200 rounded-3xl p-6 sm:p-8 space-y-6">
          <div className="text-center max-w-xl mx-auto">
            <h2 className="text-2xl font-bold text-slate-900">
              Speak Your Request to Baiya
            </h2>
            <p className="text-base text-slate-600 mt-1">
              Speak naturally in Tamil, English, Hindi, Telugu, Kannada, or Malayalam. Language is detected automatically.
            </p>
          </div>

          {/* Large Centered Microphone Button */}
          <div className="flex flex-col items-center justify-center py-4">
            {!isRecording ? (
              <button
                onClick={startVoiceRecording}
                disabled={isSubmitting}
                className="w-36 h-36 rounded-full bg-slate-900 hover:bg-slate-800 text-white flex flex-col items-center justify-center gap-2 shadow-lg transition-transform active:scale-95"
              >
                <Mic className="w-12 h-12 text-amber-400" />
                <span className="text-sm font-bold">Tap to Speak</span>
              </button>
            ) : (
              <button
                onClick={stopVoiceRecording}
                className="w-36 h-36 rounded-full bg-red-600 hover:bg-red-700 text-white flex flex-col items-center justify-center gap-2 shadow-lg transition-transform active:scale-95"
              >
                <Square className="w-10 h-10" />
                <span className="text-sm font-bold font-mono tabular-nums">
                  Stop ({recordingSeconds}s)
                </span>
              </button>
            )}

            {isRecording && (
              <p className="text-sm font-semibold text-red-600 mt-3">
                Recording voice... Tap the red circle when finished.
              </p>
            )}
          </div>

          {/* Playback before submission (Section 6.3 Step 4 & 5) */}
          {recordedAudioUrl && (
            <div className="bg-slate-50 border border-slate-200 rounded-2xl p-5 space-y-4">
              <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
                <div>
                  <div className="text-sm font-bold text-slate-900">
                    Voice Recording Ready
                  </div>
                  <div className="text-xs text-slate-500">
                    Listen to your recording before sending to Baiya
                  </div>
                </div>
                <audio controls src={recordedAudioUrl} className="h-10" />
              </div>

              <div>
                <label className="block text-xs font-medium text-slate-600 mb-1">
                  Optional note (or leave blank for Gemini Speech-to-Text transcription):
                </label>
                <input
                  type="text"
                  value={voiceTranscriptNote}
                  onChange={(e) => setVoiceTranscriptNote(e.target.value)}
                  placeholder="Optional additional instruction..."
                  className="w-full px-4 py-3 bg-white border border-slate-300 rounded-xl text-base"
                />
              </div>

              <button
                onClick={() => handleSubmission(voiceTranscriptNote, recordedAudioBase64)}
                disabled={isSubmitting}
                className="w-full min-h-[56px] px-6 py-4 bg-emerald-600 hover:bg-emerald-700 text-white text-lg font-bold rounded-2xl transition-colors flex items-center justify-center gap-3"
              >
                {isSubmitting ? (
                  <>
                    <Loader2 className="w-6 h-6 animate-spin" />
                    <span>Gemini AI is Translating & Estimating Price...</span>
                  </>
                ) : (
                  <>
                    <Send className="w-5 h-5" />
                    <span>Send Voice Request to Baiya</span>
                  </>
                )}
              </button>
            </div>
          )}

          {/* One-Tap Multilingual Spoken Samples for Instant Testing */}
          <div className="pt-6 border-t border-slate-200">
            <div className="flex items-center justify-between mb-3">
              <span className="text-sm font-bold text-slate-800">
                Or Tap a Sample Spoken Request (Multilingual AI Test):
              </span>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              {MULTILINGUAL_QUICK_EXAMPLES.map((sample) => (
                <button
                  key={sample.lang}
                  onClick={() => handleSubmission(sample.text)}
                  disabled={isSubmitting}
                  className="p-4 rounded-2xl border border-slate-200 hover:border-slate-400 bg-slate-50 hover:bg-white text-left transition-colors flex flex-col justify-between gap-2"
                >
                  <div className="flex items-center justify-between text-xs font-bold text-slate-600">
                    <span>{sample.lang}</span>
                    <Volume2 className="w-4 h-4 text-slate-400" />
                  </div>
                  <p className="text-sm font-medium text-slate-900 leading-snug">
                    “{sample.text}”
                  </p>
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* VIEW 2: SIMPLE TEXT REQUEST (Section 6.4) */}
      {activeView === 'text' && (
        <div className="bg-white border border-slate-200 rounded-3xl p-6 sm:p-8 space-y-5">
          <div>
            <h2 className="text-2xl font-bold text-slate-900">
              Type What Help You Need
            </h2>
            <p className="text-base text-slate-600 mt-1">
              Type in any language. Do not worry about categories, weight, or charges — BAIYA handles everything automatically.
            </p>
          </div>

          <textarea
            rows={4}
            value={textInput}
            onChange={(e) => setTextInput(e.target.value)}
            placeholder="Example: Please buy 25kg rice and vegetables from the market 2km away, or type in Tamil / Hindi / Telugu / Kannada / Malayalam..."
            className="w-full p-4 border border-slate-300 rounded-2xl text-lg text-slate-900 focus:outline-none focus:border-slate-900"
          />

          <div className="text-xs text-slate-500">
            Automatically captured: House [{currentHouse?.doorNumber}] · {currentApartment?.name} · Resident: {currentHouse?.ownerName || currentUser.name}
          </div>

          <button
            onClick={() => handleSubmission(textInput)}
            disabled={isSubmitting || !textInput.trim()}
            className="w-full min-h-[56px] px-6 py-4 bg-slate-900 hover:bg-slate-800 disabled:opacity-50 text-white text-lg font-bold rounded-2xl transition-colors flex items-center justify-center gap-3"
          >
            {isSubmitting ? (
              <>
                <Loader2 className="w-6 h-6 animate-spin" />
                <span>AI Analysing Work & Calculating Estimate...</span>
              </>
            ) : (
              <>
                <Send className="w-5 h-5" />
                <span>Submit Request to Baiya</span>
              </>
            )}
          </button>
        </div>
      )}

      {/* VIEW 3: REQUEST TRACKING (Section 6.5) */}
      {activeView === 'requests' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-6 bg-white border border-slate-200 rounded-3xl p-6 space-y-4">
            <h2 className="text-xl font-bold text-slate-900">
              My Requests · House [{currentHouse?.doorNumber}]
            </h2>
            {myOrders.length === 0 ? (
              <div className="py-10 text-center">
                <p className="text-base text-slate-600 mb-3">
                  No requests submitted from House [{currentHouse?.doorNumber}] yet.
                </p>
                <button
                  onClick={() => setActiveView('voice')}
                  className="min-h-[48px] px-5 py-2.5 bg-slate-900 text-white text-sm font-bold rounded-xl"
                >
                  Record First Request
                </button>
              </div>
            ) : (
              <div className="space-y-3">
                {myOrders.map((ord) => (
                  <button
                    key={ord.id}
                    onClick={() => setSelectedOrderId(ord.id)}
                    className={`w-full p-4 rounded-2xl border text-left transition-all ${
                      selectedOrder?.id === ord.id
                        ? 'bg-slate-900 text-white border-slate-900'
                        : 'bg-slate-50 text-slate-900 border-slate-200 hover:bg-white'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-2 mb-1">
                      <span className="text-xs font-mono opacity-75">
                        {ord.requestId} · {ord.originalLanguage || 'Auto'}
                      </span>
                      <span className="text-xs font-bold uppercase">
                        {ord.status.replace('_', ' ')}
                      </span>
                    </div>
                    <p className="text-base font-semibold line-clamp-2">
                      {ord.originalText}
                    </p>
                    <div className="flex items-center justify-between text-xs mt-2 opacity-80 font-mono tabular-nums">
                      <span>
                        {ord.finalPricing
                          ? `Final Total: ₹${ord.finalPricing.totalHouseOwnerPayment}`
                          : `Estimated Service Charge: ₹${ord.estimatedPricing?.totalHouseOwnerPayment ?? 45}`}
                      </span>
                      <span>
                        {ord.createdAt ? new Date(ord.createdAt).toLocaleTimeString() : 'Today'}
                      </span>
                    </div>
                  </button>
                ))}
              </div>
            )}
          </div>

          {/* Detailed Request Card (Section 6.5) */}
          <div className="lg:col-span-6 bg-white border border-slate-200 rounded-3xl p-6">
            {selectedOrder ? (
              <div className="space-y-4">
                <div className="flex items-center justify-between border-b border-slate-100 pb-3">
                  <div>
                    <span className="text-xs font-mono text-slate-500">
                      {selectedOrder.requestId}
                    </span>
                    <h3 className="text-lg font-bold text-slate-900">
                      {selectedOrder.aiAssessment?.work_type_label || 'Helper Request'}
                    </h3>
                  </div>
                  <span className="text-sm font-bold capitalize text-slate-800">
                    Status: {selectedOrder.status.replace('_', ' ')}
                  </span>
                </div>

                <div>
                  <div className="text-xs text-slate-500 mb-1">Your Request</div>
                  <p className="text-base font-medium text-slate-900 bg-slate-50 p-3.5 rounded-xl border border-slate-200">
                    {selectedOrder.originalText}
                  </p>
                </div>

                <div className="grid grid-cols-2 gap-3 text-sm">
                  <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
                    <div className="text-xs text-slate-500">Assigned Baiya</div>
                    <div className="font-bold text-slate-900 mt-0.5">
                      {selectedOrder.assignedBaiyaName || 'Raju Kumar'}
                    </div>
                  </div>
                  <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
                    <div className="text-xs text-slate-500">Payment Status</div>
                    <div className="font-bold text-slate-900 capitalize mt-0.5">
                      {selectedOrder.paymentStatus || 'Pending Monthly Bill'}
                    </div>
                  </div>
                </div>

                {/* Transparent Estimated & Final Pricing (Section 8.7 & 9.3) */}
                <div className="p-4 bg-slate-50 border border-slate-200 rounded-2xl space-y-2">
                  <div className="text-xs font-bold text-slate-700">
                    {selectedOrder.finalPricing
                      ? 'Final Service Charge Breakdown'
                      : 'AI Estimated Service Charge'}
                  </div>
                  <div className="flex items-center justify-between text-sm">
                    <span className="text-slate-600">Baiya Service Payment:</span>
                    <span className="font-mono font-semibold tabular-nums">
                      ₹
                      {selectedOrder.finalPricing?.baiyaPayment ??
                        selectedOrder.estimatedPricing?.baiyaPayment ??
                        40}
                    </span>
                  </div>
                  <div className="flex items-center justify-between text-sm">
                    <span className="text-slate-600">Platform Fee:</span>
                    <span className="font-mono font-semibold tabular-nums">
                      ₹
                      {selectedOrder.finalPricing?.platformFee ??
                        selectedOrder.estimatedPricing?.platformFee ??
                        5}
                    </span>
                  </div>
                  <div className="pt-2 border-t border-slate-200 flex items-center justify-between text-base font-bold text-slate-900">
                    <span>Total Service Charge:</span>
                    <span className="font-mono tabular-nums">
                      ₹
                      {selectedOrder.finalPricing?.totalHouseOwnerPayment ??
                        selectedOrder.estimatedPricing?.totalHouseOwnerPayment ??
                        45}
                    </span>
                  </div>
                  <p className="text-xs text-slate-500 pt-1">
                    Note: Actual store/bill purchase expenses are settled directly with Baiya and are not included in service billing.
                  </p>
                </div>

                {/* Allow cancellation before work starts (Section 6.5) */}
                {(selectedOrder.status === 'new' ||
                  selectedOrder.status === 'accepted') && (
                  <button
                    onClick={() => onCancelRequest(selectedOrder)}
                    className="w-full min-h-[48px] px-4 py-3 bg-white border border-red-300 hover:bg-red-50 text-red-700 text-sm font-bold rounded-xl transition-colors flex items-center justify-center gap-2"
                  >
                    <XCircle className="w-4 h-4" />
                    <span>Cancel Request (Before Work Starts)</span>
                  </button>
                )}
              </div>
            ) : (
              <div className="py-12 text-center text-sm text-slate-500">
                Select a request from the list to view its live status and service charge.
              </div>
            )}
          </div>
        </div>
      )}

      {/* VIEW 4: HOUSE OWNER BILLING SUMMARY (Section 9.5) */}
      {activeView === 'billing' && (
        <div className="bg-white border border-slate-200 rounded-3xl p-6 sm:p-8 space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 className="text-2xl font-bold text-slate-900">
                Monthly Service Billing · House [{currentHouse?.doorNumber}]
              </h2>
              <p className="text-sm text-slate-600 mt-1">
                Includes only Baiya service payments and platform fees. Work descriptions limited to 45 characters.
              </p>
            </div>
            <button
              onClick={() => {
                const completedMine = myOrders.filter(
                  (o) => o.status === 'completed'
                );
                const serviceSum = completedMine.reduce(
                  (s, o) =>
                    s +
                    (o.finalPricing?.baiyaPayment ??
                      o.estimatedPricing?.baiyaPayment ??
                      40),
                  0
                );
                const feeSum = completedMine.reduce(
                  (s, o) =>
                    s +
                    (o.finalPricing?.platformFee ??
                      o.estimatedPricing?.platformFee ??
                      5),
                  0
                );
                downloadMonthlyReportPdf({
                  fileNamePrefix: `Owner_Expense_${currentHouse?.doorNumber || 'Door'}`,
                  reportTitle: 'Owner Monthly Expense Report',
                  subtitle: `House [${currentHouse?.doorNumber}] - ${currentUser.name}`,
                  filterSummary: 'All Completed Services',
                  summaryItems: [
                    { label: 'Jobs', value: `${completedMine.length}` },
                    { label: 'Service', value: `Rs.${serviceSum}` },
                    { label: 'Platform Fee', value: `Rs.${feeSum}` },
                    { label: 'Total Expense', value: `Rs.${serviceSum + feeSum}` },
                  ],
                  rows: completedMine.map((o) => {
                    const total =
                      o.finalPricing?.totalHouseOwnerPayment ??
                      o.estimatedPricing?.totalHouseOwnerPayment ??
                      45;
                    return {
                      code: o.requestId,
                      partyOrDoor: o.assignedBaiyaName || 'Baiya Helper',
                      description: limitReportDescription(o.originalText, 45),
                      date: o.createdAt
                        ? new Date(o.createdAt).toLocaleDateString()
                        : 'Current',
                      amountText: `Rs.${total}`,
                    };
                  }),
                });
              }}
              className="min-h-[42px] px-4 py-2.5 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
            >
              <Download className="w-4 h-4" />
              <span>Download PDF</span>
            </button>
          </div>

          {myBills.length === 0 ? (
            <div className="p-6 bg-slate-50 border border-slate-200 rounded-2xl text-sm text-slate-600">
              No monthly bill statement generated yet for House [{currentHouse?.doorNumber}]. Completed requests will automatically update your monthly statement.
            </div>
          ) : (
            <div className="space-y-4">
              {myBills.map((bill) => (
                <div
                  key={bill.id}
                  className="p-5 bg-slate-50 border border-slate-200 rounded-2xl space-y-4"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-200 pb-3">
                    <div>
                      <div className="text-xs text-slate-500">Statement Month</div>
                      <div className="text-lg font-bold font-mono text-slate-900">
                        {bill.monthKey} · House [{bill.doorNumber}]
                      </div>
                    </div>
                    <span className="text-sm font-bold capitalize text-slate-900">
                      Status: {bill.paymentStatus}
                    </span>
                  </div>

                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 text-sm">
                    <div>
                      <div className="text-xs text-slate-500">Completed Jobs</div>
                      <div className="text-lg font-bold font-mono tabular-nums text-slate-900">
                        {bill.completedJobsCount}
                      </div>
                    </div>
                    <div>
                      <div className="text-xs text-slate-500">Baiya Service Payments</div>
                      <div className="text-lg font-bold font-mono tabular-nums text-slate-900">
                        ₹{bill.baiyaServicePayments}
                      </div>
                    </div>
                    <div>
                      <div className="text-xs text-slate-500">Platform Fees</div>
                      <div className="text-lg font-bold font-mono tabular-nums text-slate-900">
                        ₹{bill.platformFees}
                      </div>
                    </div>
                    <div>
                      <div className="text-xs text-slate-500">Outstanding Amount</div>
                      <div className="text-lg font-bold font-mono tabular-nums text-emerald-700">
                        ₹{bill.outstandingAmount}
                      </div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
};
