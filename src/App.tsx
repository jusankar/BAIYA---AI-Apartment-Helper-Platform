import React, { useState, useEffect } from 'react';
import { onAuthStateChanged, User as FirebaseUser } from 'firebase/auth';
import {
  collection,
  doc,
  onSnapshot,
  setDoc,
} from 'firebase/firestore';
import {
  auth,
  db,
  handleFirestoreError,
  OperationType,
  signInWithGooglePopup,
  signOutUser,
} from './firebase';
import {
  Apartment,
  AppNotification,
  AppUser,
  BaiyaSettlement,
  GridStatusColor,
  HouseUnit,
  OwnerBill,
  PhysicalEffortLevel,
  PricingRuleConfig,
  SupportedLanguage,
  UserRole,
  WorkOrder,
  WorkOrderHistoryEntry,
} from './types';
import {
  INITIAL_APARTMENTS,
  INITIAL_BAIYA_SETTLEMENTS,
  INITIAL_HISTORY,
  INITIAL_HOUSES,
  INITIAL_NOTIFICATIONS,
  INITIAL_OWNER_BILLS,
  INITIAL_PRICING_RULES,
  INITIAL_USERS,
  INITIAL_WORK_ORDERS,
} from './data/seedData';
import { ErrorBoundary } from './components/ErrorBoundary';
import { BaiyaModule } from './components/BaiyaModule';
import { HouseOwnerModule } from './components/HouseOwnerModule';
import { AdminModule } from './components/AdminModule';
import { ArchitectureDrawer } from './components/ArchitectureDrawer';
import { Bell, Check } from 'lucide-react';

export function BaiyaMainApp() {
  const [firebaseUser, setFirebaseUser] = useState<FirebaseUser | null>(null);
  const [authReady, setAuthReady] = useState<boolean>(false);

  // Single Mobile Application with Login-Dispatched Role Screen
  const [loggedInAppUser, setLoggedInAppUser] = useState<AppUser | null>(null);
  const [loginEmail, setLoginEmail] = useState<string>('');
  const [loginPassword, setLoginPassword] = useState<string>('');
  const [loginError, setLoginError] = useState<string | null>(null);
  const [activeRole, setActiveRole] = useState<UserRole>('baiya');
  const [showNotificationsModal, setShowNotificationsModal] = useState<boolean>(false);
  const [showArchDrawer, setShowArchDrawer] = useState<boolean>(false);

  // Core Application State (backed by Firestore when authenticated + initial sample data)
  const [apartments, setApartments] = useState<Apartment[]>(INITIAL_APARTMENTS);
  const [houses, setHouses] = useState<HouseUnit[]>(INITIAL_HOUSES);
  const [users, setUsers] = useState<AppUser[]>(INITIAL_USERS);
  const [workOrders, setWorkOrders] = useState<WorkOrder[]>(INITIAL_WORK_ORDERS);
  const [history, setHistory] = useState<WorkOrderHistoryEntry[]>(INITIAL_HISTORY);
  const [pricingRules, setPricingRules] = useState<PricingRuleConfig>(
    INITIAL_PRICING_RULES
  );
  const [baiyaSettlements, setBaiyaSettlements] = useState<BaiyaSettlement[]>(
    INITIAL_BAIYA_SETTLEMENTS
  );
  const [ownerBills, setOwnerBills] = useState<OwnerBill[]>(INITIAL_OWNER_BILLS);
  const [notifications, setNotifications] = useState<AppNotification[]>(
    INITIAL_NOTIFICATIONS
  );

  // Selected persona profiles for role simulation & testing
  const [currentBaiya, setCurrentBaiya] = useState<AppUser>(INITIAL_USERS[0]);
  const [currentHouseOwner, setCurrentHouseOwner] = useState<AppUser>(
    INITIAL_USERS[2]
  );

  const handleCredentialLogin = (e: React.FormEvent) => {
    e.preventDefault();
    const cleanEmail = loginEmail.trim().toLowerCase();
    const cleanPass = loginPassword.trim();
    const matched = users.find(
      (u) =>
        (u.email || '').toLowerCase() === cleanEmail &&
        (u.password || '123456') === cleanPass &&
        u.isActive
    );
    if (!matched) {
      setLoginError('Invalid email or password. Please check your credentials.');
      return;
    }
    setLoginError(null);
    setLoggedInAppUser(matched);
    setActiveRole(matched.role);
    if (matched.role === 'baiya') {
      setCurrentBaiya(matched);
    } else if (matched.role === 'house_owner') {
      setCurrentHouseOwner(matched);
    }
  };

  const handleAppLogout = () => {
    setLoggedInAppUser(null);
    setLoginPassword('');
    setLoginError(null);
  };

  // 1. Track Firebase Auth state
  useEffect(() => {
    const unsub = onAuthStateChanged(auth, (user) => {
      setFirebaseUser(user);
      setAuthReady(true);
      if (user?.email === 'jusankar@gmail.com') {
        // Keep current role or allow switching freely
      }
    });
    return () => unsub();
  }, []);

  // 2. Attach Firestore real-time listeners when authenticated
  useEffect(() => {
    if (!authReady || !firebaseUser) return;

    const unsubApartments = onSnapshot(
      collection(db, 'apartments'),
      async (snap) => {
        if (snap.empty) {
          // Seed initial data into Firestore on first authenticated session
          try {
            for (const apt of INITIAL_APARTMENTS) {
              await setDoc(doc(db, 'apartments', apt.id), apt);
            }
            for (const h of INITIAL_HOUSES) {
              await setDoc(doc(db, 'houses', h.id), h);
            }
            for (const u of INITIAL_USERS) {
              await setDoc(doc(db, 'users', u.uid), u);
            }
            for (const wo of INITIAL_WORK_ORDERS) {
              await setDoc(doc(db, 'work_orders', wo.id), wo);
            }
            for (const hist of INITIAL_HISTORY) {
              await setDoc(doc(db, 'work_order_history', hist.id), hist);
            }
            await setDoc(
              doc(db, 'pricing_rules', INITIAL_PRICING_RULES.id),
              INITIAL_PRICING_RULES
            );
            for (const s of INITIAL_BAIYA_SETTLEMENTS) {
              await setDoc(doc(db, 'baiya_settlements', s.id), s);
            }
            for (const b of INITIAL_OWNER_BILLS) {
              await setDoc(doc(db, 'owner_bills', b.id), b);
            }
            for (const n of INITIAL_NOTIFICATIONS) {
              await setDoc(doc(db, 'notifications', n.id), n);
            }
          } catch (err) {
            handleFirestoreError(err, OperationType.WRITE, 'apartments');
          }
        } else {
          setApartments(snap.docs.map((d) => d.data() as Apartment));
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'apartments')
    );

    const unsubHouses = onSnapshot(
      collection(db, 'houses'),
      (snap) => {
        if (!snap.empty) {
          setHouses(snap.docs.map((d) => d.data() as HouseUnit));
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'houses')
    );

    const unsubUsers = onSnapshot(
      collection(db, 'users'),
      (snap) => {
        if (!snap.empty) {
          setUsers(snap.docs.map((d) => d.data() as AppUser));
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'users')
    );

    const unsubOrders = onSnapshot(
      collection(db, 'work_orders'),
      (snap) => {
        if (!snap.empty) {
          const list = snap.docs.map((d) => d.data() as WorkOrder);
          list.sort((a, b) =>
            (b.createdAt || '').localeCompare(a.createdAt || '')
          );
          setWorkOrders(list);
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'work_orders')
    );

    const unsubHistory = onSnapshot(
      collection(db, 'work_order_history'),
      (snap) => {
        if (!snap.empty) {
          const list = snap.docs.map((d) => d.data() as WorkOrderHistoryEntry);
          list.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
          setHistory(list);
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'work_order_history')
    );

    const unsubRules = onSnapshot(
      collection(db, 'pricing_rules'),
      (snap) => {
        if (!snap.empty) {
          const list = snap.docs.map((d) => d.data() as PricingRuleConfig);
          list.sort((a, b) => b.version - a.version);
          if (list[0]) setPricingRules(list[0]);
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'pricing_rules')
    );

    const unsubSettlements = onSnapshot(
      collection(db, 'baiya_settlements'),
      (snap) => {
        if (!snap.empty) {
          setBaiyaSettlements(snap.docs.map((d) => d.data() as BaiyaSettlement));
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'baiya_settlements')
    );

    const unsubBills = onSnapshot(
      collection(db, 'owner_bills'),
      (snap) => {
        if (!snap.empty) {
          setOwnerBills(snap.docs.map((d) => d.data() as OwnerBill));
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'owner_bills')
    );

    const unsubNotifs = onSnapshot(
      collection(db, 'notifications'),
      (snap) => {
        if (!snap.empty) {
          const list = snap.docs.map((d) => d.data() as AppNotification);
          list.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
          setNotifications(list);
        }
      },
      (err) => handleFirestoreError(err, OperationType.GET, 'notifications')
    );

    return () => {
      unsubApartments();
      unsubHouses();
      unsubUsers();
      unsubOrders();
      unsubHistory();
      unsubRules();
      unsubSettlements();
      unsubBills();
      unsubNotifs();
    };
  }, [authReady, firebaseUser]);

  // Helper to persist document to Firestore if signed in AND update local state immediately
  const persistDoc = async <T extends object>(
    collectionName: string,
    docId: string,
    data: T
  ) => {
    if (firebaseUser) {
      try {
        await setDoc(doc(db, collectionName, docId), data);
      } catch (err) {
        handleFirestoreError(err, OperationType.WRITE, `${collectionName}/${docId}`);
      }
    }
  };

  const addNotification = async (
    recipientRole: 'baiya' | 'house_owner' | 'admin' | 'all',
    title: string,
    message: string,
    workOrderId?: string,
    apartmentId?: string
  ) => {
    const newNotif: AppNotification = {
      id: `notif_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
      recipientRole,
      apartmentId: apartmentId || 'apt_green_valley',
      workOrderId: workOrderId || '',
      title: title.slice(0, 160),
      message: message.slice(0, 500),
      isRead: false,
      createdAt: new Date().toISOString(),
    };
    setNotifications((prev) => [newNotif, ...prev]);
    await persistDoc('notifications', newNotif.id, newNotif);
  };

  const addHistoryLog = async (
    workOrderId: string,
    actorId: string,
    actorName: string,
    actorRole: string,
    action: string,
    note: string,
    apartmentId?: string
  ) => {
    const entry: WorkOrderHistoryEntry = {
      id: `hist_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
      workOrderId,
      apartmentId: apartmentId || 'apt_green_valley',
      actorId,
      actorName: actorName.slice(0, 120),
      actorRole: actorRole.slice(0, 40),
      action: action.slice(0, 120),
      note: note.slice(0, 500),
      createdAt: new Date().toISOString(),
    };
    setHistory((prev) => [entry, ...prev]);
    await persistDoc('work_order_history', entry.id, entry);
  };

  const syncHouseGridColor = async (
    houseId: string,
    updatedOrders: WorkOrder[]
  ) => {
    const house = houses.find((h) => h.id === houseId);
    if (!house) return;
    const houseOrders = updatedOrders.filter((o) => o.houseId === houseId);
    const active = houseOrders.filter(
      (o) =>
        o.status === 'new' ||
        o.status === 'accepted' ||
        o.status === 'in_progress'
    );
    let newStatus: GridStatusColor = 'grey';
    if (active.some((o) => o.isUrgent)) newStatus = 'red';
    else if (
      active.some((o) => o.status === 'in_progress' || o.status === 'accepted')
    )
      newStatus = 'blue';
    else if (active.some((o) => o.status === 'new')) newStatus = 'orange';
    else if (houseOrders.some((o) => o.status === 'completed'))
      newStatus = 'green';

    const updatedHouse: HouseUnit = {
      ...house,
      currentStatus: newStatus,
      pendingRequestsCount: active.length,
      updatedAt: new Date().toISOString(),
    };
    setHouses((prev) =>
      prev.map((h) => (h.id === houseId ? updatedHouse : h))
    );
    await persistDoc('houses', updatedHouse.id, updatedHouse);
  };

  // STEP 1-7 OF WORK ORDER LIFECYCLE: House Owner submits voice or text request
  const handleHouseOwnerSubmitRequest = async ({
    text,
    audioBase64,
    audioMimeType,
    house,
    apartment,
  }: {
    text: string;
    audioBase64?: string;
    audioMimeType?: string;
    house: HouseUnit;
    apartment: Apartment;
  }) => {
    const assignedBaiya =
      users.find((u) => u.uid === apartment.assignedBaiyaId) || currentBaiya;

    const response = await fetch('/api/ai/analyze-request', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        text,
        audioBase64,
        audioMimeType,
        targetLanguage: assignedBaiya.preferredLanguage || 'Hindi',
        pricingRules,
      }),
    });

    const data = await response.json();
    if (!response.ok) {
      throw new Error(data.error || 'Failed to analyze request with Gemini AI');
    }

    const nowIso = new Date().toISOString();
    const orderId = `wo_${Date.now()}`;
    const reqNum = 105 + workOrders.length;

    const newOrder: WorkOrder = {
      id: orderId,
      requestId: `REQ-2026-${reqNum}`,
      apartmentId: apartment.id,
      apartmentName: apartment.name,
      houseId: house.id,
      doorNumber: house.doorNumber,
      floorName: house.floorName,
      ownerId: house.ownerId || currentHouseOwner.uid,
      ownerName: house.ownerName || currentHouseOwner.name,
      assignedBaiyaId: assignedBaiya.uid,
      assignedBaiyaName: assignedBaiya.name,
      originalText: (data.transcript || text || 'Voice request').slice(0, 2000),
      originalLanguage: data.detectedLanguage || 'English',
      translatedText: (data.translatedText || text).slice(0, 2000),
      targetLanguage: data.targetLanguage || assignedBaiya.preferredLanguage,
      hasVoiceRecording: Boolean(audioBase64),
      voiceBase64: audioBase64,
      isUrgent: Boolean(data.isUrgent),
      status: 'new',
      aiAssessment: data.aiAssessment,
      estimatedPricing: data.estimatedPricing,
      pricingRuleVersion: pricingRules.version,
      adminVerificationStatus: 'not_required',
      paymentStatus: 'pending',
      receivedAt: nowIso,
      createdAt: nowIso,
      updatedAt: nowIso,
    };

    const nextOrders = [newOrder, ...workOrders];
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', newOrder.id, newOrder);
    await syncHouseGridColor(house.id, nextOrders);

    await addHistoryLog(
      newOrder.id,
      newOrder.ownerId,
      newOrder.ownerName || 'House Owner',
      'house_owner',
      `Request Submitted (${newOrder.originalLanguage})`,
      `AI classified as ${newOrder.aiAssessment?.work_type_label}. Estimated Baiya Payment: ₹${newOrder.estimatedPricing?.baiyaPayment}.`,
      apartment.id
    );

    await addNotification(
      'baiya',
      `${newOrder.isUrgent ? 'URGENT ' : ''}New Request - House [${house.doorNumber}]`,
      `${newOrder.ownerName} (${house.doorNumber}): "${newOrder.translatedText}" (Est: ₹${newOrder.estimatedPricing?.baiyaPayment})`,
      newOrder.id,
      apartment.id
    );
  };

  // STEP 10: Baiya Accepts Request
  const handleBaiyaAcceptOrder = async (order: WorkOrder) => {
    const nowIso = new Date().toISOString();
    const updated: WorkOrder = {
      ...order,
      status: 'accepted',
      acceptedAt: nowIso,
      updatedAt: nowIso,
    };
    const nextOrders = workOrders.map((o) => (o.id === order.id ? updated : o));
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', updated.id, updated);
    await syncHouseGridColor(order.houseId, nextOrders);

    await addHistoryLog(
      order.id,
      currentBaiya.uid,
      currentBaiya.name,
      'baiya',
      'Request Accepted by Baiya',
      `House [${order.doorNumber}] grid status changed to Blue.`,
      order.apartmentId
    );
    await addNotification(
      'house_owner',
      `Baiya Accepted Request · House [${order.doorNumber}]`,
      `${currentBaiya.name} accepted your request (${order.requestId}) and will start shortly.`,
      order.id,
      order.apartmentId
    );
  };

  // STEP 10B: Baiya Rejects Request with Reason
  const handleBaiyaRejectOrder = async (order: WorkOrder, reason: string) => {
    const nowIso = new Date().toISOString();
    const updated: WorkOrder = {
      ...order,
      status: 'rejected',
      rejectionReason: reason.slice(0, 300),
      updatedAt: nowIso,
    };
    const nextOrders = workOrders.map((o) => (o.id === order.id ? updated : o));
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', updated.id, updated);
    await syncHouseGridColor(order.houseId, nextOrders);

    await addHistoryLog(
      order.id,
      currentBaiya.uid,
      currentBaiya.name,
      'baiya',
      'Request Rejected',
      `Reason: ${reason}`,
      order.apartmentId
    );
    await addNotification(
      'house_owner',
      `Request Declined · House [${order.doorNumber}]`,
      `Baiya could not accept ${order.requestId}. Reason: ${reason}`,
      order.id,
      order.apartmentId
    );
  };

  // STEP 11-13: Baiya Starts Work (records start time & session GPS)
  const handleBaiyaStartOrder = async (order: WorkOrder) => {
    const nowIso = new Date().toISOString();
    const updated: WorkOrder = {
      ...order,
      status: 'in_progress',
      acceptedAt: order.acceptedAt || nowIso,
      startedAt: nowIso,
      updatedAt: nowIso,
    };
    const nextOrders = workOrders.map((o) => (o.id === order.id ? updated : o));
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', updated.id, updated);
    await syncHouseGridColor(order.houseId, nextOrders);

    await addHistoryLog(
      order.id,
      currentBaiya.uid,
      currentBaiya.name,
      'baiya',
      'Work Started (Timer & Session GPS Active)',
      `Baiya started work for House [${order.doorNumber}].`,
      order.apartmentId
    );
    await addNotification(
      'house_owner',
      `Work In Progress · House [${order.doorNumber}]`,
      `${currentBaiya.name} has started working on your request (${order.requestId}).`,
      order.id,
      order.apartmentId
    );
  };

  // STEP 14-22: Baiya Completes Work -> Server calculates Final Pricing -> Updates Owner Billing & Baiya Monthly Earnings
  const handleBaiyaCompleteOrder = async (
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
  ) => {
    const res = await fetch('/api/pricing/calculate-final', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        workType: order.aiAssessment?.work_type || 'other_work',
        actualParameters: {
          ...actualParams,
          complexity: order.aiAssessment?.parameters.complexity || 'simple',
          specialConditions:
            order.aiAssessment?.parameters.special_conditions || [],
        },
        pricingRules,
        estimatedBaiyaPayment: order.estimatedPricing?.baiyaPayment ?? 0,
      }),
    });
    const calcData = await res.json();
    const finalPricing = calcData.finalPricing;
    const nowIso = new Date().toISOString();

    const updatedOrder: WorkOrder = {
      ...order,
      status: 'completed',
      completionRemarks: actualParams.completionRemarks,
      unexpectedComplexityFlag: actualParams.unexpectedComplexityFlag,
      unexpectedComplexityNote: actualParams.unexpectedComplexityNote,
      actualParameters: {
        durationMinutes: actualParams.durationMinutes,
        waitingMinutes: actualParams.waitingMinutes,
        distanceKm: actualParams.distanceKm,
        weightKg: actualParams.weightKg,
        numberOfItems: actualParams.numberOfItems,
        physicalEffort: actualParams.physicalEffort,
        complexity: order.aiAssessment?.parameters.complexity || 'simple',
        specialConditions:
          order.aiAssessment?.parameters.special_conditions || [],
        gpsUsed: actualParams.gpsUsed,
        unexpectedComplexityFlag: actualParams.unexpectedComplexityFlag,
      },
      finalPricing,
      adminVerificationStatus: calcData.adminVerificationStatus || 'not_required',
      paymentStatus: 'billed',
      completedAt: nowIso,
      updatedAt: nowIso,
    };

    const nextOrders = workOrders.map((o) =>
      o.id === order.id ? updatedOrder : o
    );
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', updatedOrder.id, updatedOrder);
    await syncHouseGridColor(order.houseId, nextOrders);

    // Update Baiya Monthly Settlement (Section 9.4)
    const targetSettlement = baiyaSettlements.find(
      (s) => s.baiyaId === (order.assignedBaiyaId || currentBaiya.uid)
    );
    if (targetSettlement) {
      const wType = order.aiAssessment?.work_type || 'other_work';
      const updatedSettlement: BaiyaSettlement = {
        ...targetSettlement,
        totalJobsCompleted: targetSettlement.totalJobsCompleted + 1,
        totalEarnings:
          targetSettlement.totalEarnings + (finalPricing?.baiyaPayment ?? 0),
        netPayable:
          targetSettlement.netPayable + (finalPricing?.baiyaPayment ?? 0),
        serviceWiseCounts: {
          ...(targetSettlement.serviceWiseCounts || {}),
          [wType]: ((targetSettlement.serviceWiseCounts || {})[wType] || 0) + 1,
        },
        updatedAt: nowIso,
      };
      setBaiyaSettlements((prev) =>
        prev.map((s) => (s.id === updatedSettlement.id ? updatedSettlement : s))
      );
      await persistDoc(
        'baiya_settlements',
        updatedSettlement.id,
        updatedSettlement
      );
    }

    // Update House Owner Monthly Billing Statement (Section 9.5)
    const existingBill = ownerBills.find(
      (b) =>
        b.doorNumber === order.doorNumber &&
        b.apartmentId === order.apartmentId
    );
    const bPay = finalPricing?.baiyaPayment ?? 0;
    const pFee = finalPricing?.platformFee ?? 5;
    if (existingBill) {
      const updatedBill: OwnerBill = {
        ...existingBill,
        completedJobsCount: existingBill.completedJobsCount + 1,
        baiyaServicePayments: existingBill.baiyaServicePayments + bPay,
        platformFees: existingBill.platformFees + pFee,
        totalPayable: existingBill.totalPayable + bPay + pFee,
        outstandingAmount: existingBill.outstandingAmount + bPay + pFee,
        paymentStatus: 'pending',
        updatedAt: nowIso,
      };
      setOwnerBills((prev) =>
        prev.map((b) => (b.id === updatedBill.id ? updatedBill : b))
      );
      await persistDoc('owner_bills', updatedBill.id, updatedBill);
    } else {
      const newBill: OwnerBill = {
        id: `bill_${order.doorNumber}_2026_11`,
        ownerId: order.ownerId,
        ownerName: order.ownerName || 'House Owner',
        apartmentId: order.apartmentId,
        apartmentName: order.apartmentName || 'Green Valley Apartments',
        houseId: order.houseId,
        doorNumber: order.doorNumber,
        monthKey: '2026-11',
        completedJobsCount: 1,
        baiyaServicePayments: bPay,
        platformFees: pFee,
        totalPayable: bPay + pFee,
        amountPaid: 0,
        outstandingAmount: bPay + pFee,
        paymentStatus: 'pending',
        updatedAt: nowIso,
      };
      setOwnerBills((prev) => [newBill, ...prev]);
      await persistDoc('owner_bills', newBill.id, newBill);
    }

    await addHistoryLog(
      order.id,
      currentBaiya.uid,
      currentBaiya.name,
      'baiya',
      'Work Completed & Final Price Calculated',
      `Baiya Payment: ₹${bPay} + Platform Fee: ₹${pFee} = Total ₹${bPay + pFee}.`,
      order.apartmentId
    );

    await addNotification(
      'house_owner',
      `Work Completed · House [${order.doorNumber}]`,
      `Your request (${order.requestId}) is complete. Final Charge: ₹${bPay} (Baiya) + ₹${pFee} (Platform Fee) = ₹${bPay + pFee}.`,
      order.id,
      order.apartmentId
    );
  };

  // House Owner Cancels Request before work starts (Section 6.5)
  const handleCancelRequest = async (order: WorkOrder) => {
    const nowIso = new Date().toISOString();
    const updated: WorkOrder = {
      ...order,
      status: 'cancelled',
      updatedAt: nowIso,
    };
    const nextOrders = workOrders.map((o) => (o.id === order.id ? updated : o));
    setWorkOrders(nextOrders);
    await persistDoc('work_orders', updated.id, updated);
    await syncHouseGridColor(order.houseId, nextOrders);

    await addHistoryLog(
      order.id,
      order.ownerId,
      order.ownerName || 'House Owner',
      'house_owner',
      'Request Cancelled by House Owner',
      'Cancelled prior to work start.',
      order.apartmentId
    );
  };

  // Baiya updates preferred language & re-translates
  const handleUpdateBaiyaLanguage = async (language: SupportedLanguage) => {
    const updatedBaiya: AppUser = {
      ...currentBaiya,
      preferredLanguage: language,
      updatedAt: new Date().toISOString(),
    };
    setCurrentBaiya(updatedBaiya);
    setUsers((prev) =>
      prev.map((u) => (u.uid === updatedBaiya.uid ? updatedBaiya : u))
    );
    await persistDoc('users', updatedBaiya.uid, updatedBaiya);
  };

  const handleRetranslateOrder = async (
    order: WorkOrder,
    targetLanguage: SupportedLanguage
  ) => {
    const response = await fetch('/api/ai/analyze-request', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        text: order.originalText,
        targetLanguage,
        pricingRules,
      }),
    });
    const data = await response.json();
    if (response.ok && data.translatedText) {
      const updated: WorkOrder = {
        ...order,
        translatedText: data.translatedText,
        targetLanguage,
        updatedAt: new Date().toISOString(),
      };
      setWorkOrders((prev) =>
        prev.map((o) => (o.id === order.id ? updated : o))
      );
      await persistDoc('work_orders', updated.id, updated);
    }
  };

  const unreadNotifsCount = notifications.filter(
    (n) =>
      !n.isRead && (n.recipientRole === activeRole || n.recipientRole === 'all')
  ).length;

  if (!loggedInAppUser) {
    return (
      <div className="min-h-screen bg-slate-50 text-slate-900 flex items-center justify-center p-4">
        <div className="w-full max-w-md bg-white border border-slate-200 rounded-2xl p-7 shadow-sm">
          <div className="text-center mb-6">
            <h1 className="text-3xl font-extrabold tracking-tight text-slate-900">
              BAIYA
            </h1>
            <p className="text-sm text-slate-500 mt-1">
              Sign in to access your role workspace
            </p>
          </div>

          {loginError && (
            <div className="mb-4 p-3 rounded-xl bg-red-50 border border-red-200 text-xs font-semibold text-red-700">
              {loginError}
            </div>
          )}

          <form onSubmit={handleCredentialLogin} className="space-y-4">
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1.5">
                Email Address
              </label>
              <input
                type="email"
                required
                value={loginEmail}
                onChange={(e) => setLoginEmail(e.target.value)}
                placeholder="Enter your email"
                className="w-full px-3.5 py-2.5 border border-slate-300 rounded-xl text-sm focus:outline-none focus:border-slate-900"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1.5">
                Password
              </label>
              <input
                type="password"
                required
                value={loginPassword}
                onChange={(e) => setLoginPassword(e.target.value)}
                placeholder="Enter your password"
                className="w-full px-3.5 py-2.5 border border-slate-300 rounded-xl text-sm focus:outline-none focus:border-slate-900"
              />
            </div>

            <button
              type="submit"
              className="w-full min-h-[48px] bg-slate-900 hover:bg-slate-800 text-white text-sm font-bold rounded-xl transition-colors"
            >
              Sign In
            </button>
          </form>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-50 text-slate-900 flex flex-col">
      {/* STRICT 3-ZONE TOP BAR CONTRACT (No cross-role switch options in Baiya Grid) */}
      <header className="sticky top-0 z-30 bg-white/95 backdrop-blur-md border-b border-slate-200 px-4 sm:px-6 py-3.5 flex items-center justify-between gap-8">
        {/* Zone 1: Single text element wordmark */}
        <span className="text-lg font-bold tracking-tight text-slate-900 whitespace-nowrap shrink-0">
          BAIYA
        </span>

        {/* Zone 2: Current role & notifications */}
        <nav className="flex items-center gap-4 sm:gap-6 text-xs sm:text-sm font-semibold text-slate-600 overflow-x-auto">
          <span className="py-1 text-slate-900 underline underline-offset-8 decoration-2 whitespace-nowrap shrink-0">
            {activeRole === 'baiya'
              ? 'Baiya Grid'
              : activeRole === 'house_owner'
              ? `House Owner (${loggedInAppUser.doorNumber || 'G2'})`
              : 'Admin Console'}
          </span>
          <button
            onClick={() => setShowNotificationsModal(true)}
            className="py-1 hover:text-slate-900 transition-colors whitespace-nowrap shrink-0"
          >
            Alerts ({unreadNotifsCount})
          </button>
          {activeRole === 'admin' && (
            <button
              onClick={() => setShowArchDrawer(true)}
              className="py-1 hover:text-slate-900 transition-colors whitespace-nowrap shrink-0"
            >
              Flutter Code
            </button>
          )}
        </nav>

        {/* Zone 3: 1 primary action button (Logout) */}
        <div className="flex items-center shrink-0">
          <button
            onClick={handleAppLogout}
            className="min-h-[40px] px-4 py-2 text-xs font-semibold text-slate-800 bg-slate-100 hover:bg-slate-200 rounded-xl transition-colors whitespace-nowrap shrink-0"
          >
            Logout ({loggedInAppUser.name})
          </button>
        </div>
      </header>

      {/* Main Role-Dispatched Module Workspace */}
      <main className="flex-1">
        {activeRole === 'baiya' && (
          <BaiyaModule
            currentUser={currentBaiya}
            apartments={apartments}
            houses={houses}
            workOrders={workOrders}
            settlements={baiyaSettlements}
            pricingRules={pricingRules}
            onAcceptOrder={handleBaiyaAcceptOrder}
            onRejectOrder={handleBaiyaRejectOrder}
            onStartOrder={handleBaiyaStartOrder}
            onCompleteOrder={handleBaiyaCompleteOrder}
            onUpdateLanguage={handleUpdateBaiyaLanguage}
            onRetranslateOrder={handleRetranslateOrder}
          />
        )}

        {activeRole === 'house_owner' && (
          <HouseOwnerModule
            currentUser={currentHouseOwner}
            apartments={apartments}
            houses={houses}
            workOrders={workOrders}
            ownerBills={ownerBills}
            onSelectHouseOwnerHouse={(house) => {
              setCurrentHouseOwner({
                ...currentHouseOwner,
                houseId: house.id,
                doorNumber: house.doorNumber,
                floorName: house.floorName,
                name: house.ownerName || currentHouseOwner.name,
              });
            }}
            onSubmitNewRequest={handleHouseOwnerSubmitRequest}
            onCancelRequest={handleCancelRequest}
          />
        )}

        {activeRole === 'admin' && (
          <AdminModule
            apartments={apartments}
            houses={houses}
            users={users}
            workOrders={workOrders}
            history={history}
            pricingRules={pricingRules}
            baiyaSettlements={baiyaSettlements}
            ownerBills={ownerBills}
            onSaveApartment={async (apt) => {
              setApartments((prev) => {
                const exists = prev.some((a) => a.id === apt.id);
                return exists
                  ? prev.map((a) => (a.id === apt.id ? apt : a))
                  : [...prev, apt];
              });
              await persistDoc('apartments', apt.id, apt);
            }}
            onSaveHouse={async (house) => {
              setHouses((prev) => {
                const exists = prev.some((h) => h.id === house.id);
                return exists
                  ? prev.map((h) => (h.id === house.id ? house : h))
                  : [...prev, house];
              });
              await persistDoc('houses', house.id, house);
            }}
            onSaveUser={async (user) => {
              setUsers((prev) => {
                const exists = prev.some((u) => u.uid === user.uid);
                return exists
                  ? prev.map((u) => (u.uid === user.uid ? user : u))
                  : [...prev, user];
              });
              await persistDoc('users', user.uid, user);
            }}
            onSavePricingRules={async (rules) => {
              setPricingRules(rules);
              await persistDoc('pricing_rules', rules.id, rules);
            }}
            onOverrideWorkOrderPrice={async (
              order,
              newBaiyaPayment,
              newPlatformFee,
              reason
            ) => {
              const basePricing = order.finalPricing ||
                order.estimatedPricing || {
                  baseCharge: 15,
                  timeCharge: 0,
                  travelCharge: 0,
                  effortCharge: 0,
                  weightCharge: 0,
                  complexityCharge: 0,
                  specialConditionCharge: 0,
                  estimatedMin: newBaiyaPayment,
                  estimatedMax: newBaiyaPayment,
                  appliedParameters: ['admin_override'],
                  ruleVersion: pricingRules.version,
                };
              const updatedOrder: WorkOrder = {
                ...order,
                finalPricing: {
                  ...basePricing,
                  baiyaPayment: newBaiyaPayment,
                  platformFee: newPlatformFee,
                  totalHouseOwnerPayment: newBaiyaPayment + newPlatformFee,
                },
                adminVerificationStatus: 'overridden',
                adminOverrideReason: reason,
                updatedAt: new Date().toISOString(),
              };
              setWorkOrders((prev) =>
                prev.map((o) => (o.id === order.id ? updatedOrder : o))
              );
              await persistDoc('work_orders', updatedOrder.id, updatedOrder);
              await addHistoryLog(
                order.id,
                'user_admin_1',
                'Admin',
                'admin',
                'Price Verified / Overridden by Admin',
                `Baiya: ₹${newBaiyaPayment}, Platform Fee: ₹${newPlatformFee}. Reason: ${reason}`,
                order.apartmentId
              );
            }}
            onMarkBaiyaSettlementPaid={async (settlement, transactionRef) => {
              const updated: BaiyaSettlement = {
                ...settlement,
                amountPaid: settlement.totalEarnings - settlement.advances,
                netPayable: 0,
                paymentStatus: 'paid',
                paymentDate: new Date().toISOString().slice(0, 10),
                transactionRef,
                updatedAt: new Date().toISOString(),
              };
              setBaiyaSettlements((prev) =>
                prev.map((s) => (s.id === updated.id ? updated : s))
              );
              await persistDoc('baiya_settlements', updated.id, updated);
            }}
            onMarkOwnerBillPaid={async (bill, transactionRef) => {
              const updated: OwnerBill = {
                ...bill,
                amountPaid: bill.totalPayable,
                outstandingAmount: 0,
                paymentStatus: 'paid',
                paymentDate: new Date().toISOString().slice(0, 10),
                transactionRef,
                updatedAt: new Date().toISOString(),
              };
              setOwnerBills((prev) =>
                prev.map((b) => (b.id === updated.id ? updated : b))
              );
              await persistDoc('owner_bills', updated.id, updated);
            }}
          />
        )}
      </main>

      {/* NOTIFICATION CENTER DRAWER (Section 11) */}
      {showNotificationsModal && (
        <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="bg-white border border-slate-200 rounded-2xl max-w-lg w-full p-6 max-h-[82vh] flex flex-col">
            <div className="flex items-center justify-between pb-4 mb-4 border-b border-slate-100">
              <div className="flex items-center gap-2">
                <Bell className="w-5 h-5 text-slate-900" />
                <h3 className="text-lg font-bold text-slate-900">
                  Real-Time Notification Center ({activeRole.replace('_', ' ')})
                </h3>
              </div>
              <button
                onClick={() => setShowNotificationsModal(false)}
                className="text-xs font-bold text-slate-600 hover:text-slate-900"
              >
                Close
              </button>
            </div>

            <div className="space-y-3 overflow-y-auto flex-1">
              {notifications.map((n) => (
                <div
                  key={n.id}
                  className={`p-3.5 rounded-xl border ${
                    n.isRead
                      ? 'bg-slate-50 border-slate-200'
                      : 'bg-amber-50/70 border-amber-300'
                  }`}
                >
                  <div className="flex items-center justify-between gap-2 mb-1">
                    <span className="text-xs font-bold text-slate-900">
                      {n.title}
                    </span>
                    <span className="text-[11px] font-mono text-slate-500">
                      For: {n.recipientRole}
                    </span>
                  </div>
                  <p className="text-xs text-slate-700">{n.message}</p>
                  {!n.isRead && (
                    <button
                      onClick={async () => {
                        const updated = { ...n, isRead: true };
                        setNotifications((prev) =>
                          prev.map((item) => (item.id === n.id ? updated : item))
                        );
                        await persistDoc('notifications', updated.id, updated);
                      }}
                      className="mt-2 text-[11px] font-bold text-emerald-700 inline-flex items-center gap-1"
                    >
                      <Check className="w-3 h-3" />
                      <span>Mark as Read</span>
                    </button>
                  )}
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* ARCHITECTURE & FLUTTER SOURCE CODE DRAWER (Section 16 & 17) */}
      <ArchitectureDrawer
        isOpen={showArchDrawer}
        onClose={() => setShowArchDrawer(false)}
      />
    </div>
  );
}

export default function App() {
  return (
    <ErrorBoundary>
      <BaiyaMainApp />
    </ErrorBoundary>
  );
}
