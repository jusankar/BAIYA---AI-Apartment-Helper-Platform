import React, { useState, useEffect, useRef } from 'react';
import {
  Apartment,
  AppUser,
  BaiyaSettlement,
  GridStatusColor,
  HouseUnit,
  PhysicalEffortLevel,
  PricingRuleConfig,
  SupportedLanguage,
  WorkOrder,
} from '../types';
import {
  Volume2,
  Play,
  CheckCircle2,
  XCircle,
  Clock,
  Navigation,
  AlertTriangle,
  Building2,
  Globe,
  IndianRupee,
  History,
  UserCheck,
  Loader2,
  Flag,
  Download,
} from 'lucide-react';
import {
  downloadMonthlyReportPdf,
  limitReportDescription,
} from '../utils/pdfReportGenerator';

interface BaiyaModuleProps {
  currentUser: AppUser;
  apartments: Apartment[];
  houses: HouseUnit[];
  workOrders: WorkOrder[];
  settlements: BaiyaSettlement[];
  pricingRules: PricingRuleConfig;
  onAcceptOrder: (order: WorkOrder) => Promise<void>;
  onRejectOrder: (order: WorkOrder, reason: string) => Promise<void>;
  onStartOrder: (order: WorkOrder) => Promise<void>;
  onCompleteOrder: (
    order: WorkOrder,
    actualParams: {
      durationMinutes: number;
      waitingMinutes: number;
      distanceKm: number;
      weightKg: number;
      numberOfItems: number;
      physicalEffort: PhysicalEffortLevel;
      unexpectedComplexityFlag: boolean;
      unexpectedComplexityNote: string;
      completionRemarks: string;
      gpsUsed: boolean;
    }
  ) => Promise<void>;
  onUpdateLanguage: (language: SupportedLanguage) => Promise<void>;
  onRetranslateOrder: (order: WorkOrder, targetLang: SupportedLanguage) => Promise<void>;
}

const LANGUAGES: SupportedLanguage[] = [
  'Hindi',
  'Tamil',
  'English',
  'Telugu',
  'Kannada',
  'Malayalam',
];

export const BaiyaModule: React.FC<BaiyaModuleProps> = ({
  currentUser,
  apartments,
  houses,
  workOrders,
  settlements,
  onAcceptOrder,
  onRejectOrder,
  onStartOrder,
  onCompleteOrder,
  onUpdateLanguage,
  onRetranslateOrder,
}) => {
  const [activeTab, setActiveTab] = useState<'grid' | 'requests' | 'history' | 'profile'>('grid');
  const [selectedApartmentId, setSelectedApartmentId] = useState<string>(
    currentUser.apartmentId || apartments[0]?.id || 'apt_green_valley'
  );
  const [selectedHouseId, setSelectedHouseId] = useState<string | null>(null);
  const [selectedOrderId, setSelectedOrderId] = useState<string | null>(null);

  // Voice playback state
  const [ttsLoadingId, setTtsLoadingId] = useState<string | null>(null);
  const [ttsError, setTtsError] = useState<string | null>(null);
  const audioRef = useRef<HTMLAudioElement | null>(null);

  // Reject modal state
  const [rejectingOrderId, setRejectingOrderId] = useState<string | null>(null);
  const [rejectionReason, setRejectionReason] = useState<string>('');

  // Active work timer & session-only GPS tracking state (Section 8.4)
  const [activeTimerSeconds, setActiveTimerSeconds] = useState<number>(0);
  const [gpsTrackingActive, setGpsTrackingActive] = useState<boolean>(false);
  const [gpsDistanceKm, setGpsDistanceKm] = useState<number>(0);
  const [gpsStatusText, setGpsStatusText] = useState<string>('GPS Standby (Only active during work)');
  const watchIdRef = useRef<number | null>(null);
  const lastCoordsRef = useRef<{ lat: number; lng: number } | null>(null);

  // Completion confirmation state
  const [completingOrder, setCompletingOrder] = useState<WorkOrder | null>(null);
  const [actualDuration, setActualDuration] = useState<number>(20);
  const [actualWaiting, setActualWaiting] = useState<number>(0);
  const [actualDistance, setActualDistance] = useState<number>(1.0);
  const [actualWeight, setActualWeight] = useState<number>(2);
  const [actualItems, setActualItems] = useState<number>(2);
  const [actualEffort, setActualEffort] = useState<PhysicalEffortLevel>('medium');
  const [unexpectedFlag, setUnexpectedFlag] = useState<boolean>(false);
  const [unexpectedNote, setUnexpectedNote] = useState<string>('');
  const [completionRemarks, setCompletionRemarks] = useState<string>('');
  const [submittingCompletion, setSubmittingCompletion] = useState<boolean>(false);

  const currentApartment =
    apartments.find((a) => a.id === selectedApartmentId) || apartments[0];

  const apartmentHouses = houses
    .filter((h) => h.apartmentId === selectedApartmentId)
    .sort((a, b) => a.floorOrder - b.floorOrder || a.doorNumber.localeCompare(b.doorNumber));

  const apartmentOrders = workOrders.filter((wo) => wo.apartmentId === selectedApartmentId);

  // Group houses by floorName in floorOrder sequence
  const floorsMap = new Map<string, HouseUnit[]>();
  for (const h of apartmentHouses) {
    if (!floorsMap.has(h.floorName)) {
      floorsMap.set(h.floorName, []);
    }
    floorsMap.get(h.floorName)!.push(h);
  }

  // Find currently active in_progress order for timer
  const inProgressOrder = apartmentOrders.find((o) => o.status === 'in_progress');

  useEffect(() => {
    if (!inProgressOrder) {
      setActiveTimerSeconds(0);
      return;
    }
    const startMs = inProgressOrder.startedAt
      ? new Date(inProgressOrder.startedAt).getTime()
      : Date.now() - 600000;
    const updateTimer = () => {
      const diffSec = Math.max(0, Math.floor((Date.now() - startMs) / 1000));
      setActiveTimerSeconds(diffSec);
    };
    updateTimer();
    const interval = window.setInterval(updateTimer, 1000);
    return () => window.clearInterval(interval);
  }, [inProgressOrder]);

  // Stop GPS tracking immediately when no work is in progress (Section 8.4)
  useEffect(() => {
    if (!inProgressOrder && watchIdRef.current !== null) {
      navigator.geolocation.clearWatch(watchIdRef.current);
      watchIdRef.current = null;
      setGpsTrackingActive(false);
      setGpsStatusText('GPS Stopped (Work session ended)');
    }
  }, [inProgressOrder]);

  const startSessionGps = () => {
    if (!('geolocation' in navigator)) {
      setGpsStatusText('GPS unavailable on device — manual distance entry enabled');
      return;
    }
    setGpsTrackingActive(true);
    setGpsStatusText('GPS Active for current work session');
    watchIdRef.current = navigator.geolocation.watchPosition(
      (pos) => {
        const { latitude, longitude } = pos.coords;
        if (lastCoordsRef.current) {
          const R = 6371;
          const dLat = ((latitude - lastCoordsRef.current.lat) * Math.PI) / 180;
          const dLon = ((longitude - lastCoordsRef.current.lng) * Math.PI) / 180;
          const a =
            Math.sin(dLat / 2) * Math.sin(dLat / 2) +
            Math.cos((lastCoordsRef.current.lat * Math.PI) / 180) *
              Math.cos((latitude * Math.PI) / 180) *
              Math.sin(dLon / 2) *
              Math.sin(dLon / 2);
          const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
          const deltaKm = R * c;
          if (deltaKm > 0.005) {
            setGpsDistanceKm((prev) => Number((prev + deltaKm).toFixed(2)));
          }
        }
        lastCoordsRef.current = { lat: latitude, lng: longitude };
      },
      () => {
        setGpsStatusText('GPS permission declined — manual distance entry enabled');
        setGpsTrackingActive(false);
      },
      { enableHighAccuracy: true }
    );
  };

  // Compute live house status from workOrders so grid updates in real-time
  const getLiveHouseStatus = (house: HouseUnit): {
    status: GridStatusColor;
    pendingCount: number;
    houseOrders: WorkOrder[];
  } => {
    const houseOrders = apartmentOrders.filter((wo) => wo.houseId === house.id);
    const activeOrders = houseOrders.filter(
      (wo) => wo.status === 'new' || wo.status === 'accepted' || wo.status === 'in_progress'
    );
    const hasUrgent = activeOrders.some((wo) => wo.isUrgent);
    const hasInProgressOrAccepted = activeOrders.some(
      (wo) => wo.status === 'in_progress' || wo.status === 'accepted'
    );
    const hasNew = activeOrders.some((wo) => wo.status === 'new');
    const hasCompleted = houseOrders.some((wo) => wo.status === 'completed');

    let status: GridStatusColor = 'grey';
    if (hasUrgent) status = 'red';
    else if (hasInProgressOrAccepted) status = 'blue';
    else if (hasNew) status = 'orange';
    else if (hasCompleted) status = 'green';

    return {
      status,
      pendingCount: activeOrders.length,
      houseOrders,
    };
  };

  const getStatusStyle = (status: GridStatusColor) => {
    switch (status) {
      case 'red':
        return {
          box: 'bg-red-50 border-2 border-red-600 text-red-950 shadow-sm',
          badge: 'bg-red-600 text-white',
          label: 'Urgent',
        };
      case 'orange':
        return {
          box: 'bg-amber-50 border-2 border-amber-500 text-amber-950 shadow-sm',
          badge: 'bg-amber-600 text-white',
          label: 'New Request',
        };
      case 'blue':
        return {
          box: 'bg-blue-50 border-2 border-blue-600 text-blue-950 shadow-sm',
          badge: 'bg-blue-600 text-white',
          label: 'In Progress',
        };
      case 'green':
        return {
          box: 'bg-emerald-50 border-2 border-emerald-600 text-emerald-950',
          badge: 'bg-emerald-600 text-white',
          label: 'Completed',
        };
      default:
        return {
          box: 'bg-white border border-slate-200 text-slate-700 hover:border-slate-300',
          badge: 'bg-slate-200 text-slate-700',
          label: 'Idle',
        };
    }
  };

  const handlePlayVoice = async (order: WorkOrder, mode: 'original' | 'translated') => {
    setTtsError(null);
    const textToSpeak =
      mode === 'original'
        ? order.originalText
        : order.translatedText || order.originalText;
    const langToSpeak =
      mode === 'original'
        ? order.originalLanguage || 'Tamil'
        : order.targetLanguage || currentUser.preferredLanguage;

    // If original recorded audio exists and mode is original, play it directly
    if (mode === 'original' && order.voiceBase64) {
      if (audioRef.current) {
        audioRef.current.pause();
      }
      const src = order.voiceBase64.startsWith('data:')
        ? order.voiceBase64
        : `data:audio/webm;base64,${order.voiceBase64}`;
      const audio = new Audio(src);
      audioRef.current = audio;
      await audio.play();
      return;
    }

    const loadingKey = `${order.id}_${mode}`;
    setTtsLoadingId(loadingKey);
    try {
      const response = await fetch('/api/ai/tts', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          text: textToSpeak,
          language: langToSpeak,
        }),
      });
      const data = await response.json();
      if (!response.ok || !data.audioBase64) {
        throw new Error(data.error || 'Voice playback unavailable');
      }
      if (audioRef.current) {
        audioRef.current.pause();
      }
      const audio = new Audio(`data:${data.mimeType || 'audio/wav'};base64,${data.audioBase64}`);
      audioRef.current = audio;
      await audio.play();
    } catch (err: unknown) {
      // Fallback to browser SpeechSynthesis if network/TTS quota fails
      if ('speechSynthesis' in window) {
        const utterance = new SpeechSynthesisUtterance(textToSpeak);
        window.speechSynthesis.speak(utterance);
      } else {
        setTtsError(err instanceof Error ? err.message : 'Unable to play voice output');
      }
    } finally {
      setTtsLoadingId(null);
    }
  };

  const openCompleteModal = (order: WorkOrder) => {
    const est = order.aiAssessment?.parameters;
    const timerMins =
      activeTimerSeconds > 60
        ? Math.max(1, Math.round(activeTimerSeconds / 60))
        : est?.estimated_duration_minutes || 20;
    setCompletingOrder(order);
    setActualDuration(timerMins);
    setActualWaiting(est?.waiting_time_minutes || 0);
    setActualDistance(
      gpsDistanceKm > 0 ? gpsDistanceKm : est?.estimated_distance_km ?? 1.0
    );
    setActualWeight(est?.estimated_weight_kg ?? 1);
    setActualItems(est?.number_of_items ?? 1);
    setActualEffort(est?.physical_effort || 'light');
    setUnexpectedFlag(false);
    setUnexpectedNote('');
    setCompletionRemarks('');
  };

  const handleConfirmComplete = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!completingOrder) return;
    setSubmittingCompletion(true);
    try {
      await onCompleteOrder(completingOrder, {
        durationMinutes: actualDuration,
        waitingMinutes: actualWaiting,
        distanceKm: actualDistance,
        weightKg: actualWeight,
        numberOfItems: actualItems,
        physicalEffort: actualEffort,
        unexpectedComplexityFlag: unexpectedFlag,
        unexpectedComplexityNote: unexpectedNote,
        completionRemarks,
        gpsUsed: gpsTrackingActive || gpsDistanceKm > 0,
      });
      setCompletingOrder(null);
    } finally {
      setSubmittingCompletion(false);
    }
  };

  const selectedHouse =
    apartmentHouses.find((h) => h.id === selectedHouseId) || null;

  const isOrderActive = (o: WorkOrder) =>
    o.status === 'new' || o.status === 'accepted' || o.status === 'in_progress';

  const displayedOrders = selectedHouse
    ? apartmentOrders.filter(
        (o) =>
          o.houseId === selectedHouse.id &&
          (activeTab === 'history'
            ? o.status === 'completed' || o.status === 'rejected' || o.status === 'cancelled'
            : isOrderActive(o))
      )
    : apartmentOrders.filter((o) =>
        activeTab === 'history'
          ? o.status === 'completed' || o.status === 'rejected' || o.status === 'cancelled'
          : isOrderActive(o)
      );

  const selectedOrder =
    displayedOrders.find((o) => o.id === selectedOrderId) ||
    displayedOrders[0] ||
    null;

  const formatTimer = (sec: number) => {
    const mins = Math.floor(sec / 60);
    const remSec = sec % 60;
    return `${String(mins).padStart(2, '0')}:${String(remSec).padStart(2, '0')}`;
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 py-6 pb-24">
      {/* Top Baiya Operational Bar */}
      <div className="bg-white border border-slate-200 rounded-2xl p-4 sm:p-5 mb-6 flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4">
        <div>
          <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500 mb-1">
            <span>Module 1 · Baiya Helper Workspace</span>
            <span aria-hidden="true">·</span>
            <span>Preferred Voice Language: {currentUser.preferredLanguage}</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold text-slate-900">
            Namaste, {currentUser.name}
          </h1>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          {/* Apartment Selector */}
          <div className="flex items-center gap-2 bg-slate-100 rounded-xl px-3 py-2">
            <Building2 className="w-4 h-4 text-slate-600 shrink-0" />
            <select
              value={selectedApartmentId}
              onChange={(e) => {
                setSelectedApartmentId(e.target.value);
                setSelectedHouseId(null);
                setSelectedOrderId(null);
              }}
              aria-label="Select Assigned Apartment"
              className="bg-transparent text-sm font-semibold text-slate-900 focus:outline-none"
            >
              {apartments.map((apt) => (
                <option key={apt.id} value={apt.id}>
                  {apt.name}
                </option>
              ))}
            </select>
          </div>

          {/* Preferred Language Quick Selector (Section 5.4) */}
          <div className="flex items-center gap-2 bg-slate-100 rounded-xl px-3 py-2">
            <Globe className="w-4 h-4 text-slate-600 shrink-0" />
            <span className="text-xs text-slate-500">Language:</span>
            <select
              value={currentUser.preferredLanguage}
              onChange={(e) => onUpdateLanguage(e.target.value as SupportedLanguage)}
              aria-label="Preferred Translation Language"
              className="bg-transparent text-sm font-semibold text-slate-900 focus:outline-none"
            >
              {LANGUAGES.map((lang) => (
                <option key={lang} value={lang}>
                  {lang}
                </option>
              ))}
            </select>
          </div>
        </div>
      </div>

      {/* Active Work Session Banner (Automatic Timer + Session-Only GPS per Section 8.4) */}
      {inProgressOrder && (
        <div className="bg-blue-950 text-white rounded-2xl p-4 sm:p-5 mb-6 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div>
            <div className="text-xs text-blue-200 mb-1">
              Active Work Order · House {inProgressOrder.doorNumber} ({inProgressOrder.requestId})
            </div>
            <p className="text-base font-semibold">
              {inProgressOrder.translatedText || inProgressOrder.originalText}
            </p>
            <div className="flex flex-wrap items-center gap-3 text-xs text-blue-200 mt-1.5">
              <span className="flex items-center gap-1 font-mono tabular-nums">
                <Clock className="w-3.5 h-3.5" />
                Elapsed: {formatTimer(activeTimerSeconds)}
              </span>
              <span aria-hidden="true">·</span>
              <span className="flex items-center gap-1 font-mono tabular-nums">
                <Navigation className="w-3.5 h-3.5" />
                {gpsStatusText} ({gpsDistanceKm} km)
              </span>
            </div>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            {!gpsTrackingActive && (
              <button
                onClick={startSessionGps}
                className="min-h-[44px] px-3.5 py-2 bg-blue-800 hover:bg-blue-700 text-white text-xs font-medium rounded-xl transition-colors flex items-center gap-1.5 whitespace-nowrap"
              >
                <Navigation className="w-4 h-4" />
                <span>Enable Session GPS</span>
              </button>
            )}
            <button
              onClick={() => openCompleteModal(inProgressOrder)}
              className="min-h-[44px] px-4 py-2 bg-emerald-500 hover:bg-emerald-400 text-slate-950 text-xs font-bold rounded-xl transition-colors flex items-center gap-1.5 whitespace-nowrap"
            >
              <CheckCircle2 className="w-4 h-4" />
              <span>Complete Work</span>
            </button>
          </div>
        </div>
      )}

      {/* Sub-navigation Tabs */}
      <div className="flex items-center gap-1.5 p-1 bg-slate-200/80 rounded-xl mb-6 overflow-x-auto">
        <button
          onClick={() => setActiveTab('grid')}
          className={`min-h-[44px] px-4 py-2 rounded-lg text-sm font-semibold transition-colors whitespace-nowrap flex items-center gap-2 ${
            activeTab === 'grid'
              ? 'bg-white text-slate-900 shadow-sm'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          <Building2 className="w-4 h-4" />
          <span>Apartment Door Grid</span>
        </button>
        <button
          onClick={() => {
            setSelectedHouseId(null);
            setActiveTab('requests');
          }}
          className={`min-h-[44px] px-4 py-2 rounded-lg text-sm font-semibold transition-colors whitespace-nowrap flex items-center gap-2 ${
            activeTab === 'requests'
              ? 'bg-white text-slate-900 shadow-sm'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          <Volume2 className="w-4 h-4" />
          <span>
            Active Requests (
            {
              apartmentOrders.filter(
                (o) =>
                  o.status === 'new' ||
                  o.status === 'accepted' ||
                  o.status === 'in_progress'
              ).length
            }
            )
          </span>
        </button>
        <button
          onClick={() => {
            setSelectedHouseId(null);
            setActiveTab('history');
          }}
          className={`min-h-[44px] px-4 py-2 rounded-lg text-sm font-semibold transition-colors whitespace-nowrap flex items-center gap-2 ${
            activeTab === 'history'
              ? 'bg-white text-slate-900 shadow-sm'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          <History className="w-4 h-4" />
          <span>Completed & Earnings</span>
        </button>
        <button
          onClick={() => setActiveTab('profile')}
          className={`min-h-[44px] px-4 py-2 rounded-lg text-sm font-semibold transition-colors whitespace-nowrap flex items-center gap-2 ${
            activeTab === 'profile'
              ? 'bg-white text-slate-900 shadow-sm'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          <UserCheck className="w-4 h-4" />
          <span>Profile & Language</span>
        </button>
      </div>

      {/* TAB 1 & 2: VISUAL APARTMENT GRID + REQUEST DETAILS */}
      {(activeTab === 'grid' || activeTab === 'requests') && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          {/* Left Column: Visual Apartment Door-Number Grid (Section 5.1 & 5.2) */}
          <div className="lg:col-span-7 bg-white border border-slate-200 rounded-2xl p-5">
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2 pb-4 mb-4 border-b border-slate-100">
              <div>
                <h2 className="text-lg font-bold text-slate-900">
                  {currentApartment?.name || 'Apartment Grid'}
                </h2>
                <p className="text-xs text-slate-500">
                  Tap any door number box to inspect voice instructions and update work status
                </p>
              </div>
              {selectedHouse && (
                <button
                  onClick={() => setSelectedHouseId(null)}
                  className="text-xs font-semibold text-slate-600 hover:text-slate-900 underline self-start sm:self-auto"
                >
                  Show All Houses
                </button>
              )}
            </div>

            {/* 5.2 Grid Status Color Legend */}
            <div className="grid grid-cols-2 sm:grid-cols-5 gap-2 mb-5 text-xs">
              <div className="flex items-center gap-2 px-2.5 py-1.5 rounded-lg bg-slate-50 border border-slate-200 text-slate-700">
                <span className="w-3 h-3 rounded-sm bg-slate-300 shrink-0" />
                <span>Grey: Idle</span>
              </div>
              <div className="flex items-center gap-2 px-2.5 py-1.5 rounded-lg bg-amber-50 border border-amber-300 text-amber-900">
                <span className="w-3 h-3 rounded-sm bg-amber-500 shrink-0" />
                <span>Orange: New</span>
              </div>
              <div className="flex items-center gap-2 px-2.5 py-1.5 rounded-lg bg-blue-50 border border-blue-300 text-blue-900">
                <span className="w-3 h-3 rounded-sm bg-blue-600 shrink-0" />
                <span>Blue: Active</span>
              </div>
              <div className="flex items-center gap-2 px-2.5 py-1.5 rounded-lg bg-emerald-50 border border-emerald-300 text-emerald-900">
                <span className="w-3 h-3 rounded-sm bg-emerald-600 shrink-0" />
                <span>Green: Done</span>
              </div>
              <div className="flex items-center gap-2 px-2.5 py-1.5 rounded-lg bg-red-50 border border-red-300 text-red-900">
                <span className="w-3 h-3 rounded-sm bg-red-600 shrink-0" />
                <span>Red: Urgent</span>
              </div>
            </div>

            {/* Floor-by-Floor Door Number Boxes ([G1..G4], [F1..F4], [S1..S4], [T1..T4]) */}
            <div className="space-y-5">
              {Array.from(floorsMap.entries()).map(([floorName, floorHouses]) => (
                <div key={floorName}>
                  <div className="text-xs font-semibold text-slate-500 mb-2">
                    {floorName}:
                  </div>
                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
                    {floorHouses.map((house) => {
                      const live = getLiveHouseStatus(house);
                      const style = getStatusStyle(live.status);
                      const isSelected = selectedHouseId === house.id;

                      return (
                        <button
                          key={house.id}
                          onClick={() => {
                            setSelectedHouseId(house.id);
                            if (live.houseOrders.length > 0) {
                              setSelectedOrderId(live.houseOrders[0].id);
                            } else {
                              setSelectedOrderId(null);
                            }
                          }}
                          className={`relative min-h-[84px] p-3 rounded-xl text-left transition-all flex flex-col justify-between ${
                            style.box
                          } ${isSelected ? 'ring-2 ring-slate-900 ring-offset-2' : ''}`}
                        >
                          <div className="flex items-start justify-between w-full">
                            <span className="text-lg font-bold font-mono tabular-nums">
                              [{house.doorNumber}]
                            </span>
                            {live.pendingCount > 0 && (
                              <span
                                className={`px-2 py-0.5 text-xs font-bold font-mono tabular-nums rounded-md ${style.badge}`}
                                title={`${live.pendingCount} pending request(s)`}
                              >
                                {live.pendingCount}
                              </span>
                            )}
                          </div>
                          <div className="mt-2">
                            <div className="text-xs font-medium truncate">
                              {house.ownerName || 'Resident'}
                            </div>
                            <div className="text-[11px] opacity-80 font-medium">
                              {style.label}
                            </div>
                          </div>
                        </button>
                      );
                    })}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Right Column: Selected House Request List & Multilingual Voice/Work Order Details */}
          <div className="lg:col-span-5 bg-white border border-slate-200 rounded-2xl p-5">
            <div className="pb-4 mb-4 border-b border-slate-100 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">
                  {selectedHouse
                    ? `House [${selectedHouse.doorNumber}] Requests`
                    : 'Apartment Request Queue'}
                </h2>
                <p className="text-xs text-slate-500">
                  {selectedHouse
                    ? `${selectedHouse.floorName} · Resident: ${selectedHouse.ownerName || 'Owner'}`
                    : 'Select a request below to listen, accept, or complete work'}
                </p>
              </div>
            </div>

            {displayedOrders.length === 0 ? (
              <div className="py-12 text-center">
                <p className="text-sm font-medium text-slate-700 mb-1">
                  No requests for {selectedHouse ? `House [${selectedHouse.doorNumber}]` : 'this view'}
                </p>
                <p className="text-xs text-slate-500">
                  Tap an Orange, Red, Blue, or Green house box on the grid to inspect its requests.
                </p>
              </div>
            ) : (
              <div className="space-y-4">
                {/* Selector strip if house has multiple requests */}
                {displayedOrders.length > 1 && (
                  <div className="flex items-center gap-2 overflow-x-auto pb-2">
                    {displayedOrders.map((ord) => (
                      <button
                        key={ord.id}
                        onClick={() => setSelectedOrderId(ord.id)}
                        className={`min-h-[40px] px-3 py-1.5 rounded-lg text-xs font-semibold whitespace-nowrap transition-colors ${
                          selectedOrder?.id === ord.id
                            ? 'bg-slate-900 text-white'
                            : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
                        }`}
                      >
                        [{ord.doorNumber}] · {ord.requestId} ({ord.status.replace('_', ' ')})
                      </button>
                    ))}
                  </div>
                )}

                {selectedOrder && (
                  <div className="space-y-4">
                    {/* Metadata Summary Header (Section 5.3) */}
                    <div className="bg-slate-50 border border-slate-200 rounded-xl p-4">
                      <div className="flex flex-wrap items-center justify-between gap-2 mb-2">
                        <div className="flex items-center gap-2">
                          <span className="text-base font-bold font-mono text-slate-900">
                            House [{selectedOrder.doorNumber}]
                          </span>
                          <span className="text-slate-400">·</span>
                          <span className="text-xs font-mono text-slate-600">
                            {selectedOrder.requestId}
                          </span>
                        </div>
                        <span className="text-xs font-semibold text-slate-700 capitalize">
                          Status: {selectedOrder.status.replace('_', ' ')}
                          {selectedOrder.isUrgent ? ' · URGENT' : ''}
                        </span>
                      </div>

                      <div className="text-xs text-slate-500 flex flex-wrap items-center gap-2">
                        <span>Resident: {selectedOrder.ownerName || 'House Owner'}</span>
                        <span aria-hidden="true">·</span>
                        <span className="font-mono tabular-nums">
                          {selectedOrder.createdAt
                            ? new Date(selectedOrder.createdAt).toLocaleString()
                            : 'Today'}
                        </span>
                      </div>
                    </div>

                    {/* Section 5.4: Multilingual Voice Processing & Translation Box */}
                    <div className="space-y-3">
                      {/* Translated Instruction in Baiya's Preferred Language */}
                      <div className="bg-slate-900 text-white rounded-xl p-4">
                        <div className="flex items-center justify-between gap-2 mb-2">
                          <span className="text-xs font-medium text-slate-300">
                            Translated Instruction ({selectedOrder.targetLanguage || currentUser.preferredLanguage})
                          </span>
                          {selectedOrder.targetLanguage !== currentUser.preferredLanguage && (
                            <button
                              onClick={() =>
                                onRetranslateOrder(selectedOrder, currentUser.preferredLanguage)
                              }
                              className="text-xs text-amber-300 hover:underline font-medium"
                            >
                              Translate to {currentUser.preferredLanguage}
                            </button>
                          )}
                        </div>
                        <p className="text-base font-semibold leading-relaxed mb-3">
                          {selectedOrder.translatedText || selectedOrder.originalText}
                        </p>
                        <button
                          onClick={() => handlePlayVoice(selectedOrder, 'translated')}
                          disabled={ttsLoadingId === `${selectedOrder.id}_translated`}
                          className="w-full min-h-[44px] px-4 py-2.5 bg-white text-slate-900 hover:bg-slate-100 rounded-xl text-xs font-bold transition-colors flex items-center justify-center gap-2"
                        >
                          {ttsLoadingId === `${selectedOrder.id}_translated` ? (
                            <>
                              <Loader2 className="w-4 h-4 animate-spin" />
                              <span>Generating {currentUser.preferredLanguage} Voice (Gemini TTS)...</span>
                            </>
                          ) : (
                            <>
                              <Volume2 className="w-4 h-4" />
                              <span>
                                Listen in {selectedOrder.targetLanguage || currentUser.preferredLanguage}
                              </span>
                            </>
                          )}
                        </button>
                      </div>

                      {/* Original House Owner Recording & Text */}
                      <div className="bg-slate-50 border border-slate-200 rounded-xl p-4">
                        <div className="text-xs text-slate-500 mb-1">
                          Original House Owner Request ({selectedOrder.originalLanguage || 'Auto-detected'})
                        </div>
                        <p className="text-sm text-slate-800 mb-3">
                          {selectedOrder.originalText}
                        </p>
                        <button
                          onClick={() => handlePlayVoice(selectedOrder, 'original')}
                          disabled={ttsLoadingId === `${selectedOrder.id}_original`}
                          className="min-h-[44px] px-3.5 py-2 bg-white border border-slate-300 hover:bg-slate-100 text-slate-800 rounded-xl text-xs font-semibold transition-colors flex items-center gap-2"
                        >
                          {ttsLoadingId === `${selectedOrder.id}_original` ? (
                            <Loader2 className="w-4 h-4 animate-spin" />
                          ) : (
                            <Play className="w-4 h-4" />
                          )}
                          <span>Listen to Original ({selectedOrder.originalLanguage || 'Original'})</span>
                        </button>
                      </div>

                      {ttsError && (
                        <p className="text-xs text-red-600">{ttsError}</p>
                      )}
                    </div>

                    {/* AI Work Assessment & Estimated/Final Payment Box */}
                    <div className="bg-slate-50 border border-slate-200 rounded-xl p-4 space-y-2">
                      <div className="flex items-center justify-between">
                        <span className="text-xs font-semibold text-slate-600">
                          AI Identified Work Type
                        </span>
                        <span className="text-xs font-bold text-slate-900">
                          {selectedOrder.aiAssessment?.work_type_label || 'Helper Task'}
                        </span>
                      </div>

                      <div className="grid grid-cols-2 gap-2 pt-2 border-t border-slate-200/70 text-xs">
                        <div>
                          <span className="text-slate-500">Est. Duration:</span>{' '}
                          <span className="font-mono font-semibold text-slate-900 tabular-nums">
                            {selectedOrder.aiAssessment?.parameters.estimated_duration_minutes || 15} mins
                          </span>
                        </div>
                        <div>
                          <span className="text-slate-500">Est. Distance:</span>{' '}
                          <span className="font-mono font-semibold text-slate-900 tabular-nums">
                            {selectedOrder.aiAssessment?.parameters.estimated_distance_km ?? 0} km
                          </span>
                        </div>
                        <div>
                          <span className="text-slate-500">Physical Effort:</span>{' '}
                          <span className="font-semibold text-slate-900 capitalize">
                            {selectedOrder.aiAssessment?.parameters.physical_effort?.replace('_', ' ') || 'Light'}
                          </span>
                        </div>
                        <div>
                          <span className="text-slate-500">Est. Weight:</span>{' '}
                          <span className="font-mono font-semibold text-slate-900 tabular-nums">
                            {selectedOrder.aiAssessment?.parameters.estimated_weight_kg ?? 0} kg
                          </span>
                        </div>
                      </div>

                      <div className="pt-2 border-t border-slate-200 flex items-center justify-between">
                        <span className="text-xs font-semibold text-slate-700">
                          {selectedOrder.finalPricing
                            ? 'Final Baiya Earnings'
                            : 'Estimated Baiya Payment'}
                        </span>
                        <span className="text-lg font-bold font-mono tabular-nums text-emerald-700">
                          ₹
                          {selectedOrder.finalPricing?.baiyaPayment ??
                            selectedOrder.estimatedPricing?.baiyaPayment ??
                            40}
                        </span>
                      </div>
                    </div>

                    {/* Section 5.5: Work Order Lifecycle Action Buttons */}
                    {selectedOrder.status === 'new' && (
                      <div className="grid grid-cols-2 gap-3 pt-2">
                        <button
                          onClick={() => onAcceptOrder(selectedOrder)}
                          className="min-h-[48px] px-4 py-3 bg-emerald-600 hover:bg-emerald-700 text-white text-sm font-bold rounded-xl transition-colors flex items-center justify-center gap-2"
                        >
                          <CheckCircle2 className="w-4 h-4" />
                          <span>Accept Work</span>
                        </button>
                        <button
                          onClick={() => {
                            setRejectingOrderId(selectedOrder.id);
                            setRejectionReason('');
                          }}
                          className="min-h-[48px] px-4 py-3 bg-white border border-red-300 hover:bg-red-50 text-red-700 text-sm font-semibold rounded-xl transition-colors flex items-center justify-center gap-2"
                        >
                          <XCircle className="w-4 h-4" />
                          <span>Reject</span>
                        </button>
                      </div>
                    )}

                    {selectedOrder.status === 'accepted' && (
                      <button
                        onClick={() => {
                          startSessionGps();
                          onStartOrder(selectedOrder);
                        }}
                        className="w-full min-h-[48px] px-4 py-3 bg-blue-600 hover:bg-blue-700 text-white text-sm font-bold rounded-xl transition-colors flex items-center justify-center gap-2"
                      >
                        <Play className="w-4 h-4" />
                        <span>Start Work (Auto Timer & Session GPS)</span>
                      </button>
                    )}

                    {selectedOrder.status === 'in_progress' && (
                      <button
                        onClick={() => openCompleteModal(selectedOrder)}
                        className="w-full min-h-[48px] px-4 py-3 bg-emerald-600 hover:bg-emerald-700 text-white text-sm font-bold rounded-xl transition-colors flex items-center justify-center gap-2"
                      >
                        <CheckCircle2 className="w-4 h-4" />
                        <span>Mark Work as Completed</span>
                      </button>
                    )}

                    {/* Reject Reason Form */}
                    {rejectingOrderId === selectedOrder.id && (
                      <div className="p-4 bg-red-50 border border-red-200 rounded-xl space-y-3">
                        <label className="block text-xs font-semibold text-red-900">
                          Reason for rejecting request:
                        </label>
                        <input
                          type="text"
                          value={rejectionReason}
                          onChange={(e) => setRejectionReason(e.target.value)}
                          placeholder="e.g., Currently out on urgent medical delivery"
                          className="w-full px-3 py-2 bg-white border border-red-300 rounded-lg text-sm"
                        />
                        <div className="flex items-center gap-2">
                          <button
                            onClick={async () => {
                              if (!rejectionReason.trim()) return;
                              await onRejectOrder(selectedOrder, rejectionReason.trim());
                              setRejectingOrderId(null);
                            }}
                            className="min-h-[40px] px-4 py-2 bg-red-600 text-white text-xs font-bold rounded-lg"
                          >
                            Confirm Reject
                          </button>
                          <button
                            onClick={() => setRejectingOrderId(null)}
                            className="min-h-[40px] px-4 py-2 bg-white border border-slate-300 text-slate-700 text-xs font-semibold rounded-lg"
                          >
                            Cancel
                          </button>
                        </div>
                      </div>
                    )}

                    {/* Timestamps Log (Section 5.5) */}
                    <div className="pt-3 border-t border-slate-100 text-xs text-slate-500 space-y-1 font-mono tabular-nums">
                      <div>
                        Received: {selectedOrder.receivedAt ? new Date(selectedOrder.receivedAt).toLocaleTimeString() : 'Recorded'}
                      </div>
                      {selectedOrder.acceptedAt && (
                        <div>Accepted: {new Date(selectedOrder.acceptedAt).toLocaleTimeString()}</div>
                      )}
                      {selectedOrder.startedAt && (
                        <div>Work Started: {new Date(selectedOrder.startedAt).toLocaleTimeString()}</div>
                      )}
                      {selectedOrder.completedAt && (
                        <div>Work Completed: {new Date(selectedOrder.completedAt).toLocaleTimeString()}</div>
                      )}
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      )}

      {/* TAB 3: COMPLETED WORK HISTORY & MONTHLY EARNINGS SUMMARY */}
      {activeTab === 'history' && (
        <div className="space-y-6">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
            {settlements
              .filter((s) => s.baiyaId === currentUser.uid || settlements.length > 0)
              .slice(0, 1)
              .map((s) => (
                <React.Fragment key={s.id}>
                  <div className="bg-white border border-slate-200 rounded-2xl p-5">
                    <div className="text-xs text-slate-500 mb-1">
                      Monthly Total Earnings ({s.monthKey})
                    </div>
                    <div className="text-2xl font-bold font-mono tabular-nums text-slate-900">
                      ₹{s.totalEarnings.toLocaleString()}
                    </div>
                    <div className="text-xs text-slate-500 mt-1">
                      Across {s.totalJobsCompleted} completed jobs
                    </div>
                  </div>
                  <div className="bg-white border border-slate-200 rounded-2xl p-5">
                    <div className="text-xs text-slate-500 mb-1">
                      Amount Paid & Advances
                    </div>
                    <div className="text-2xl font-bold font-mono tabular-nums text-slate-900">
                      ₹{(s.amountPaid + s.advances).toLocaleString()}
                    </div>
                    <div className="text-xs text-slate-500 mt-1">
                      Paid: ₹{s.amountPaid} · Advances: ₹{s.advances}
                    </div>
                  </div>
                  <div className="bg-white border border-slate-200 rounded-2xl p-5">
                    <div className="text-xs text-slate-500 mb-1">
                      Net Amount Payable
                    </div>
                    <div className="text-2xl font-bold font-mono tabular-nums text-emerald-700">
                      ₹{s.netPayable.toLocaleString()}
                    </div>
                    <div className="text-xs text-slate-500 mt-1 capitalize">
                      Settlement Status: {s.paymentStatus}
                    </div>
                  </div>
                </React.Fragment>
              ))}
          </div>

          <div className="bg-white border border-slate-200 rounded-2xl p-5">
            <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
              <h3 className="text-base font-bold text-slate-900">
                Completed Work Order History (Work description max 45 chars)
              </h3>
              <button
                onClick={() => {
                  const completedOrders = workOrders.filter(
                    (wo) => wo.status === 'completed'
                  );
                  const totalEarned = completedOrders.reduce(
                    (s, wo) =>
                      s +
                      (wo.finalPricing?.baiyaPayment ??
                        wo.estimatedPricing?.baiyaPayment ??
                        0),
                    0
                  );
                  downloadMonthlyReportPdf({
                    fileNamePrefix: `Baiya_Income_${currentUser.name}`,
                    reportTitle: 'Baiya Monthly Income Report',
                    subtitle: `${currentUser.name} - ${currentApartment?.name || 'Apartment'}`,
                    filterSummary: 'Completed Jobs',
                    summaryItems: [
                      {
                        label: 'Completed Jobs',
                        value: `${completedOrders.length}`,
                      },
                      { label: 'Total Income', value: `Rs.${totalEarned}` },
                    ],
                    rows: completedOrders.map((wo) => {
                      const pay =
                        wo.finalPricing?.baiyaPayment ??
                        wo.estimatedPricing?.baiyaPayment ??
                        0;
                      return {
                        code: wo.requestId,
                        partyOrDoor: `Door [${wo.doorNumber}] (${wo.ownerName || 'Owner'})`,
                        description: limitReportDescription(
                          wo.translatedText || wo.originalText,
                          45
                        ),
                        date: wo.createdAt
                          ? new Date(wo.createdAt).toLocaleDateString()
                          : 'Current',
                        amountText: `+Rs.${pay}`,
                      };
                    }),
                  });
                }}
                className="min-h-[40px] px-4 py-2 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
              >
                <Download className="w-4 h-4" />
                <span>Download PDF</span>
              </button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-sm">
                <thead>
                  <tr className="border-b border-slate-200 text-xs text-slate-500">
                    <th className="py-2.5 pr-4">Request ID</th>
                    <th className="py-2.5 pr-4">House</th>
                    <th className="py-2.5 pr-4">Work Type</th>
                    <th className="py-2.5 pr-4">Work Description (Max 45 Chars)</th>
                    <th className="py-2.5 pr-4 text-right">Baiya Earnings</th>
                    <th className="py-2.5 text-right">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {workOrders
                    .filter((wo) => wo.status === 'completed' || wo.status === 'rejected')
                    .map((wo) => (
                      <tr key={wo.id} className="hover:bg-slate-50">
                        <td className="py-3 pr-4 font-mono text-xs text-slate-600">
                          {wo.requestId}
                        </td>
                        <td className="py-3 pr-4 font-mono font-bold text-slate-900">
                          [{wo.doorNumber}]
                        </td>
                        <td className="py-3 pr-4 text-xs text-slate-700">
                          {wo.aiAssessment?.work_type_label || 'Helper Task'}
                        </td>
                        <td className="py-3 pr-4 text-xs text-slate-600 max-w-xs truncate">
                          {limitReportDescription(
                            wo.translatedText || wo.originalText,
                            45
                          )}
                        </td>
                        <td className="py-3 pr-4 text-right font-mono font-bold tabular-nums text-emerald-700">
                          ₹{wo.finalPricing?.baiyaPayment ?? wo.estimatedPricing?.baiyaPayment ?? 0}
                        </td>
                        <td className="py-3 text-right text-xs font-semibold capitalize text-slate-700">
                          {wo.status}
                        </td>
                      </tr>
                    ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* TAB 4: BAIYA PROFILE & LANGUAGE SETTINGS (Section 5.6) */}
      {activeTab === 'profile' && (
        <div className="max-w-2xl bg-white border border-slate-200 rounded-2xl p-6 space-y-5">
          <h2 className="text-lg font-bold text-slate-900">
            Baiya Profile & Multilingual Voice Settings
          </h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-sm">
            <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
              <div className="text-xs text-slate-500">Full Name</div>
              <div className="font-semibold text-slate-900 mt-0.5">{currentUser.name}</div>
            </div>
            <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
              <div className="text-xs text-slate-500">Contact Phone</div>
              <div className="font-mono font-semibold text-slate-900 mt-0.5">
                {currentUser.phone || '+91 98401 11223'}
              </div>
            </div>
            <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
              <div className="text-xs text-slate-500">Assigned Apartment</div>
              <div className="font-semibold text-slate-900 mt-0.5">
                {currentApartment?.name || 'Green Valley Apartments'}
              </div>
            </div>
            <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200">
              <div className="text-xs text-slate-500">Push Notifications</div>
              <div className="font-semibold text-emerald-700 mt-0.5">
                Enabled (Real-time Grid Alerts)
              </div>
            </div>
          </div>

          <div className="pt-4 border-t border-slate-200">
            <label className="block text-sm font-semibold text-slate-900 mb-2">
              Preferred Voice & Translation Language
            </label>
            <p className="text-xs text-slate-500 mb-3">
              All incoming House Owner requests (spoken in Tamil, English, Telugu, Kannada, Malayalam, or Hindi) will be automatically translated and spoken in your preferred language.
            </p>
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-2.5">
              {LANGUAGES.map((lang) => (
                <button
                  key={lang}
                  onClick={() => onUpdateLanguage(lang)}
                  className={`min-h-[44px] px-4 py-2.5 rounded-xl text-sm font-semibold border transition-colors ${
                    currentUser.preferredLanguage === lang
                      ? 'bg-slate-900 text-white border-slate-900'
                      : 'bg-white text-slate-700 border-slate-200 hover:bg-slate-50'
                  }`}
                >
                  {lang}
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* WORK COMPLETION & AUTOMATED DATA CONFIRMATION MODAL (Section 8.4 & 8.7) */}
      {completingOrder && (
        <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="bg-white border border-slate-200 rounded-2xl max-w-lg w-full p-6 max-h-[90vh] overflow-y-auto">
            <h3 className="text-lg font-bold text-slate-900 mb-1">
              Complete Work Order · House [{completingOrder.doorNumber}]
            </h3>
            <p className="text-xs text-slate-500 mb-4">
              Automated timer and GPS measurements are pre-filled below. Confirm or adjust if needed so the AI Pricing Engine can calculate your final payment.
            </p>

            <form onSubmit={handleConfirmComplete} className="space-y-4">
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Actual Duration (Minutes)
                  </label>
                  <input
                    type="number"
                    min={1}
                    max={480}
                    value={actualDuration}
                    onChange={(e) => setActualDuration(Number(e.target.value))}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Travel Distance (km · GPS/Manual)
                  </label>
                  <input
                    type="number"
                    step="0.1"
                    min={0}
                    max={100}
                    value={actualDistance}
                    onChange={(e) => setActualDistance(Number(e.target.value))}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Confirmed Weight (kg)
                  </label>
                  <input
                    type="number"
                    step="0.5"
                    min={0}
                    max={200}
                    value={actualWeight}
                    onChange={(e) => setActualWeight(Number(e.target.value))}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Physical Effort Level
                  </label>
                  <select
                    value={actualEffort}
                    onChange={(e) => setActualEffort(e.target.value as PhysicalEffortLevel)}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  >
                    <option value="light">Light</option>
                    <option value="medium">Medium</option>
                    <option value="heavy">Heavy</option>
                    <option value="very_heavy">Very Heavy</option>
                  </select>
                </div>
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Completion Remarks
                </label>
                <input
                  type="text"
                  value={completionRemarks}
                  onChange={(e) => setCompletionRemarks(e.target.value)}
                  placeholder="e.g., Delivered items to doorstep"
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                />
              </div>

              <div className="p-3 bg-amber-50 border border-amber-200 rounded-xl">
                <label className="flex items-center gap-2 text-xs font-semibold text-amber-950 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={unexpectedFlag}
                    onChange={(e) => setUnexpectedFlag(e.target.checked)}
                    className="rounded"
                  />
                  <Flag className="w-3.5 h-3.5 text-amber-700" />
                  <span>Flag unexpected work complexity or additional effort</span>
                </label>
                {unexpectedFlag && (
                  <input
                    type="text"
                    value={unexpectedNote}
                    onChange={(e) => setUnexpectedNote(e.target.value)}
                    placeholder="Describe extra effort (e.g., Lift was out of service, carried up 3 floors)"
                    className="w-full mt-2 px-3 py-1.5 bg-white border border-amber-300 rounded-lg text-xs"
                  />
                )}
              </div>

              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setCompletingOrder(null)}
                  className="min-h-[44px] px-4 py-2 bg-slate-100 text-slate-700 text-xs font-semibold rounded-xl"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={submittingCompletion}
                  className="min-h-[44px] px-5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold rounded-xl flex items-center gap-2"
                >
                  {submittingCompletion ? (
                    <>
                      <Loader2 className="w-4 h-4 animate-spin" />
                      <span>Calculating Final Payment...</span>
                    </>
                  ) : (
                    <>
                      <IndianRupee className="w-4 h-4" />
                      <span>Confirm & Calculate Final Payment</span>
                    </>
                  )}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
