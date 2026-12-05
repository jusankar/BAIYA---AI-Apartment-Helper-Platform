import React, { useState } from 'react';
import {
  Apartment,
  AppUser,
  BaiyaSettlement,
  HouseUnit,
  OwnerBill,
  PricingRuleConfig,
  SupportedLanguage,
  UserRole,
  WorkOrder,
  WorkOrderHistoryEntry,
} from '../types';
import {
  LayoutDashboard,
  Building2,
  Users,
  Sliders,
  ClipboardList,
  Wallet,
  FileSpreadsheet,
  Plus,
  CheckCircle2,
  Download,
  Printer,
  Edit3,
  Power,
} from 'lucide-react';
import {
  downloadMonthlyReportPdf,
  limitReportDescription,
} from '../utils/pdfReportGenerator';

interface AdminModuleProps {
  apartments: Apartment[];
  houses: HouseUnit[];
  users: AppUser[];
  workOrders: WorkOrder[];
  history: WorkOrderHistoryEntry[];
  pricingRules: PricingRuleConfig;
  baiyaSettlements: BaiyaSettlement[];
  ownerBills: OwnerBill[];
  onSaveApartment: (apt: Apartment) => Promise<void>;
  onSaveHouse: (house: HouseUnit) => Promise<void>;
  onSaveUser: (user: AppUser) => Promise<void>;
  onSavePricingRules: (rules: PricingRuleConfig) => Promise<void>;
  onOverrideWorkOrderPrice: (
    order: WorkOrder,
    newBaiyaPayment: number,
    newPlatformFee: number,
    reason: string
  ) => Promise<void>;
  onMarkBaiyaSettlementPaid: (
    settlement: BaiyaSettlement,
    transactionRef: string
  ) => Promise<void>;
  onMarkOwnerBillPaid: (bill: OwnerBill, transactionRef: string) => Promise<void>;
}

type AdminSection =
  | 'dashboard'
  | 'apartments'
  | 'users'
  | 'orders'
  | 'pricing'
  | 'financials'
  | 'reports';

export const AdminModule: React.FC<AdminModuleProps> = ({
  apartments,
  houses,
  users,
  workOrders,
  history,
  pricingRules,
  baiyaSettlements,
  ownerBills,
  onSaveApartment,
  onSaveHouse,
  onSaveUser,
  onSavePricingRules,
  onOverrideWorkOrderPrice,
  onMarkBaiyaSettlementPaid,
  onMarkOwnerBillPaid,
}) => {
  const [section, setSection] = useState<AdminSection>('dashboard');

  // Apartment & House creation state
  const [newAptName, setNewAptName] = useState('');
  const [newAptAddress, setNewAptAddress] = useState('');
  const [newAptFloors, setNewAptFloors] = useState(3);
  const [newAptBaiyaId, setNewAptBaiyaId] = useState(
    users.find((u) => u.role === 'baiya')?.uid || 'user_baiya_1'
  );

  const [selectedAptForHouses, setSelectedAptForHouses] = useState(
    apartments[0]?.id || 'apt_green_valley'
  );
  const [newHouseFloor, setNewHouseFloor] = useState('Ground Floor');
  const [newHouseFloorOrder, setNewHouseFloorOrder] = useState(0);
  const [newHouseDoor, setNewHouseDoor] = useState('');
  const [newHouseOwnerName, setNewHouseOwnerName] = useState('');

  // User registration form state
  const [newUserName, setNewUserName] = useState('');
  const [newUserEmail, setNewUserEmail] = useState('');
  const [newUserPassword, setNewUserPassword] = useState('');
  const [newUserPhone, setNewUserPhone] = useState('');
  const [newUserRole, setNewUserRole] = useState<UserRole>('house_owner');
  const [newUserLang, setNewUserLang] = useState<SupportedLanguage>('Tamil');
  const [newUserAptId, setNewUserAptId] = useState(
    apartments[0]?.id || 'apt_green_valley'
  );
  const [newUserDoor, setNewUserDoor] = useState('G1');

  // Pricing rule editor state
  const [draftRules, setDraftRules] = useState<PricingRuleConfig>(pricingRules);
  const [pricingSavedMsg, setPricingSavedMsg] = useState<string | null>(null);

  // Override modal state
  const [overrideOrder, setOverrideOrder] = useState<WorkOrder | null>(null);
  const [overrideBaiyaPay, setOverrideBaiyaPay] = useState<number>(100);
  const [overridePlatformFee, setOverridePlatformFee] = useState<number>(5);
  const [overrideReason, setOverrideReason] = useState<string>('');

  // Report filters
  const [reportType, setReportType] = useState<string>('daily_work');
  const [reportAptFilter, setReportAptFilter] = useState<string>('all');

  // 7.1 Admin Dashboard 10 Summary Metrics Calculation
  const totalApartments = apartments.length;
  const totalHouseOwners =
    users.filter((u) => u.role === 'house_owner').length +
    houses.filter((h) => h.ownerName).length;
  const totalBaiyas = users.filter((u) => u.role === 'baiya').length;
  const todaysRequests = workOrders.length;
  const pendingRequests = workOrders.filter(
    (o) => o.status === 'new' || o.status === 'accepted' || o.status === 'in_progress'
  ).length;
  const completedRequests = workOrders.filter((o) => o.status === 'completed').length;

  const monthlyBaiyaEarnings = baiyaSettlements.reduce(
    (sum, s) => sum + s.totalEarnings,
    0
  );
  const monthlyPlatformRevenue =
    ownerBills.reduce((sum, b) => sum + b.platformFees, 0) +
    workOrders
      .filter((o) => o.status === 'completed')
      .reduce((sum, o) => sum + (o.finalPricing?.platformFee ?? 5), 0);

  const pendingBaiyaPayments = baiyaSettlements
    .filter((s) => s.paymentStatus === 'pending')
    .reduce((sum, s) => sum + s.netPayable, 0);

  const outstandingOwnerPayments = ownerBills
    .filter((b) => b.paymentStatus === 'pending')
    .reduce((sum, b) => sum + b.outstandingAmount, 0);

  const handleAddApartment = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newAptName.trim()) return;
    const assignedBaiya = users.find((u) => u.uid === newAptBaiyaId);
    const aptId = `apt_${Date.now()}`;
    await onSaveApartment({
      id: aptId,
      name: newAptName.trim(),
      address: newAptAddress.trim() || 'Apartment Complex',
      floorsCount: newAptFloors,
      totalHouses: newAptFloors * 4,
      assignedBaiyaId: assignedBaiya?.uid || 'user_baiya_1',
      assignedBaiyaName: assignedBaiya?.name || 'Raju Kumar',
      isActive: true,
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    });
    setNewAptName('');
    setNewAptAddress('');
  };

  const handleAddHouse = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newHouseDoor.trim()) return;
    const houseId = `house_${selectedAptForHouses}_${newHouseDoor.trim()}`;
    await onSaveHouse({
      id: houseId,
      apartmentId: selectedAptForHouses,
      floorName: newHouseFloor,
      floorOrder: newHouseFloorOrder,
      doorNumber: newHouseDoor.trim().toUpperCase(),
      ownerName: newHouseOwnerName.trim() || 'Resident',
      currentStatus: 'grey',
      pendingRequestsCount: 0,
      updatedAt: new Date().toISOString(),
    });
    setNewHouseDoor('');
    setNewHouseOwnerName('');
  };

  const handleAddUser = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newUserName.trim() || !newUserEmail.trim() || !newUserPassword.trim()) return;
    const apt = apartments.find((a) => a.id === newUserAptId);
    const uid = `user_${Date.now()}`;
    const door = newUserRole === 'house_owner' ? newUserDoor.toUpperCase() : undefined;
    await onSaveUser({
      uid,
      name: newUserName.trim(),
      email: newUserEmail.trim().toLowerCase(),
      password: newUserPassword.trim(),
      phone: newUserPhone.trim() || '+91 98400 00000',
      role: newUserRole,
      preferredLanguage: newUserLang,
      apartmentId: newUserAptId,
      apartmentName: apt?.name || 'Green Valley Apartments',
      houseId: door ? `house_gv_${door}` : undefined,
      doorNumber: door,
      isActive: true,
      notificationEnabled: true,
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    });
    setNewUserName('');
    setNewUserEmail('');
    setNewUserPassword('');
    setNewUserPhone('');
  };

  const handleSaveRules = async (e: React.FormEvent) => {
    e.preventDefault();
    const updated: PricingRuleConfig = {
      ...draftRules,
      version: draftRules.version + 1,
      updatedAt: new Date().toISOString(),
      updatedBy: 'Admin',
    };
    setDraftRules(updated);
    await onSavePricingRules(updated);
    setPricingSavedMsg(
      `Pricing Rule v${updated.version} saved! Future requests will use v${updated.version} while previously completed work orders remain untouched.`
    );
  };

  // Export CSV (Excel compatible) for Section 9.6
  const handleExportCSV = () => {
    const filteredOrders =
      reportAptFilter === 'all'
        ? workOrders
        : workOrders.filter((o) => o.apartmentId === reportAptFilter);

    const headers = [
      'Request ID',
      'Apartment',
      'Door Number',
      'House Owner',
      'Assigned Baiya',
      'Work Type',
      'Original Language',
      'Status',
      'Baiya Payment (INR)',
      'Platform Fee (INR)',
      'Total Owner Charge (INR)',
      'Rule Version',
    ];
    const rows = filteredOrders.map((o) => [
      o.requestId,
      `"${o.apartmentName || o.apartmentId}"`,
      o.doorNumber,
      `"${o.ownerName || o.ownerId}"`,
      `"${o.assignedBaiyaName || 'Raju Kumar'}"`,
      `"${o.aiAssessment?.work_type_label || 'General'}"`,
      o.originalLanguage || 'Auto',
      o.status,
      o.finalPricing?.baiyaPayment ?? o.estimatedPricing?.baiyaPayment ?? 0,
      o.finalPricing?.platformFee ?? o.estimatedPricing?.platformFee ?? 5,
      o.finalPricing?.totalHouseOwnerPayment ??
        o.estimatedPricing?.totalHouseOwnerPayment ??
        0,
      o.pricingRuleVersion || 1,
    ]);

    const csvContent =
      'data:text/csv;charset=utf-8,' +
      [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const encodedUri = encodeURI(csvContent);
    const link = document.createElement('a');
    link.setAttribute('href', encodedUri);
    link.setAttribute('download', `BAIYA_Report_${reportType}_2026.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 py-6 pb-24">
      {/* Admin Module Header & Sub-Navigation */}
      <div className="bg-white border border-slate-200 rounded-2xl p-5 mb-6">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 pb-4 mb-4 border-b border-slate-100">
          <div>
            <div className="text-xs text-slate-500">
              Module 3 · Operational, AI Pricing & Financial Governance
            </div>
            <h1 className="text-xl sm:text-2xl font-bold text-slate-900">
              BAIYA Admin Control Center
            </h1>
          </div>
          <div className="text-xs font-mono text-slate-600 bg-slate-100 px-3 py-2 rounded-xl">
            Active Pricing Rule: v{pricingRules.version} · Platform Fee:{' '}
            {pricingRules.platformFeeModel === 'fixed'
              ? `₹${pricingRules.platformFeeFixed} / job`
              : pricingRules.platformFeeModel === 'percentage'
              ? `${pricingRules.platformFeePercentage}%`
              : `₹${pricingRules.monthlySubscriptionFee}/mo`}
          </div>
        </div>

        <div className="flex items-center gap-1.5 overflow-x-auto pb-1">
          {[
            { id: 'dashboard', label: 'Overview (10 KPIs)', icon: LayoutDashboard },
            { id: 'apartments', label: 'Apartments & Grid', icon: Building2 },
            { id: 'users', label: 'Users & Roles', icon: Users },
            { id: 'orders', label: 'Work Orders & AI Review', icon: ClipboardList },
            { id: 'pricing', label: 'AI Dynamic Pricing', icon: Sliders },
            { id: 'financials', label: 'Settlements & Billing', icon: Wallet },
            { id: 'reports', label: '10 Reports & Exports', icon: FileSpreadsheet },
          ].map((tab) => {
            const Icon = tab.icon;
            return (
              <button
                key={tab.id}
                onClick={() => setSection(tab.id as AdminSection)}
                className={`min-h-[42px] px-3.5 py-2 rounded-xl text-xs font-bold transition-colors whitespace-nowrap flex items-center gap-2 ${
                  section === tab.id
                    ? 'bg-slate-900 text-white'
                    : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
                }`}
              >
                <Icon className="w-4 h-4" />
                <span>{tab.label}</span>
              </button>
            );
          })}
        </div>
      </div>

      {/* SECTION 7.1: ADMIN DASHBOARD (10 SUMMARY CARDS) */}
      {section === 'dashboard' && (
        <div className="space-y-6">
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">1. Total Apartments</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                {totalApartments}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                {houses.length} configured door units
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">2. Total House Owners</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                {totalHouseOwners}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Mapped to door numbers
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">3. Total Baiyas</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                {totalBaiyas}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Active multilingual helpers
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">4. Today&apos;s Requests</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                {todaysRequests}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Voice & text work orders
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">5. Pending Requests</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-amber-600 mt-1">
                {pendingRequests}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                New / Accepted / In Progress
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">6. Completed Requests</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-emerald-700 mt-1">
                {completedRequests}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Verified & priced
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">7. Monthly Baiya Earnings</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                ₹{monthlyBaiyaEarnings.toLocaleString()}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                100% helper service earnings
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">8. Monthly Platform Revenue</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-slate-900 mt-1">
                ₹{monthlyPlatformRevenue.toLocaleString()}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Separated platform fees
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">9. Pending Baiya Payments</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-amber-700 mt-1">
                ₹{pendingBaiyaPayments.toLocaleString()}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Net payable settlement
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-4">
              <div className="text-xs text-slate-500">10. Outstanding Owner Bills</div>
              <div className="text-2xl font-bold font-mono tabular-nums text-red-600 mt-1">
                ₹{outstandingOwnerPayments.toLocaleString()}
              </div>
              <div className="text-xs text-slate-500 mt-1">
                Awaiting resident payment
              </div>
            </div>
          </div>

          {/* Scenario A vs Scenario B Live Comparison Table (Section 8) */}
          <div className="bg-white border border-slate-200 rounded-2xl p-5">
            <h2 className="text-base font-bold text-slate-900 mb-1">
              AI Dynamic Pricing Engine · Live Scenario A vs Scenario B Comparison
            </h2>
            <p className="text-xs text-slate-500 mb-4">
              Demonstrates how BAIYA calculates different payments for the same category (Grocery Shopping) based on actual effort, weight, distance, and duration.
            </p>
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              <div className="p-4 bg-slate-50 border border-slate-200 rounded-xl">
                <div className="text-xs font-bold text-slate-700 mb-1">
                  Scenario A: Small Grocery Purchase (House F1)
                </div>
                <p className="text-xs text-slate-600 mb-3">
                  “Buy 100g sugar and milk from corner shop 500m away (5 mins, Very Light Load)”
                </p>
                <div className="text-xs font-mono space-y-1 text-slate-700">
                  <div>Base Charge: ₹15 · Time (5m): ₹5 · Distance (0.5km): ₹5 · Effort: ₹0</div>
                  <div className="font-bold text-slate-900 pt-1">
                    Baiya Payment: ₹25 + Platform Fee: ₹5 = Total Owner Charge: ₹30
                  </div>
                </div>
              </div>
              <div className="p-4 bg-slate-50 border border-slate-200 rounded-xl">
                <div className="text-xs font-bold text-slate-700 mb-1">
                  Scenario B: Large Grocery Purchase (House G2)
                </div>
                <p className="text-xs text-slate-600 mb-3">
                  “Buy 25kg rice & 12 vegetables from market 2km away (60 mins, Heavy Load)”
                </p>
                <div className="text-xs font-mono space-y-1 text-slate-700">
                  <div>Base: ₹15 · Time (60m): ₹60 · Travel (2km): ₹20 · Heavy Effort: ₹30 · Weight (25kg): ₹46</div>
                  <div className="font-bold text-emerald-800 pt-1">
                    Baiya Payment: ₹170 + Platform Fee: ₹5 = Total Owner Charge: ₹175
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* SECTION 7.2: APARTMENT, FLOOR & DOOR-NUMBER MANAGEMENT */}
      {section === 'apartments' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-5 space-y-6">
            <div className="bg-white border border-slate-200 rounded-2xl p-5">
              <h2 className="text-base font-bold text-slate-900 mb-3">
                Add New Apartment Complex
              </h2>
              <form onSubmit={handleAddApartment} className="space-y-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Apartment Name
                  </label>
                  <input
                    type="text"
                    required
                    value={newAptName}
                    onChange={(e) => setNewAptName(e.target.value)}
                    placeholder="e.g., Palm Grove Apartments"
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Address
                  </label>
                  <input
                    type="text"
                    value={newAptAddress}
                    onChange={(e) => setNewAptAddress(e.target.value)}
                    placeholder="Street, City"
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  />
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-semibold text-slate-700 mb-1">
                      Number of Floors
                    </label>
                    <input
                      type="number"
                      min={1}
                      max={30}
                      value={newAptFloors}
                      onChange={(e) => setNewAptFloors(Number(e.target.value))}
                      className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                    />
                  </div>
                  <div>
                    <label className="block text-xs font-semibold text-slate-700 mb-1">
                      Assign Baiya
                    </label>
                    <select
                      value={newAptBaiyaId}
                      onChange={(e) => setNewAptBaiyaId(e.target.value)}
                      className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                    >
                      {users
                        .filter((u) => u.role === 'baiya')
                        .map((b) => (
                          <option key={b.uid} value={b.uid}>
                            {b.name}
                          </option>
                        ))}
                    </select>
                  </div>
                </div>
                <button
                  type="submit"
                  className="w-full min-h-[44px] px-4 py-2.5 bg-slate-900 text-white text-xs font-bold rounded-xl flex items-center justify-center gap-2"
                >
                  <Plus className="w-4 h-4" />
                  <span>Add Apartment</span>
                </button>
              </form>
            </div>

            <div className="bg-white border border-slate-200 rounded-2xl p-5">
              <h2 className="text-base font-bold text-slate-900 mb-3">
                Add Floor & Door Number to Grid
              </h2>
              <form onSubmit={handleAddHouse} className="space-y-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Select Apartment
                  </label>
                  <select
                    value={selectedAptForHouses}
                    onChange={(e) => setSelectedAptForHouses(e.target.value)}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  >
                    {apartments.map((a) => (
                      <option key={a.id} value={a.id}>
                        {a.name}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-semibold text-slate-700 mb-1">
                      Floor Name
                    </label>
                    <select
                      value={newHouseFloor}
                      onChange={(e) => {
                        setNewHouseFloor(e.target.value);
                        const idx = [
                          'Ground Floor',
                          'First Floor',
                          'Second Floor',
                          'Third Floor',
                          'Fourth Floor',
                        ].indexOf(e.target.value);
                        setNewHouseFloorOrder(idx >= 0 ? idx : 0);
                      }}
                      className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                    >
                      <option value="Ground Floor">Ground Floor</option>
                      <option value="First Floor">First Floor</option>
                      <option value="Second Floor">Second Floor</option>
                      <option value="Third Floor">Third Floor</option>
                      <option value="Fourth Floor">Fourth Floor</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-xs font-semibold text-slate-700 mb-1">
                      Door Number (e.g., G5, F5)
                    </label>
                    <input
                      type="text"
                      required
                      value={newHouseDoor}
                      onChange={(e) => setNewHouseDoor(e.target.value)}
                      placeholder="G5"
                      className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                    />
                  </div>
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Mapped House Owner Name
                  </label>
                  <input
                    type="text"
                    value={newHouseOwnerName}
                    onChange={(e) => setNewHouseOwnerName(e.target.value)}
                    placeholder="e.g., Sundar Rajan"
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  />
                </div>
                <button
                  type="submit"
                  className="w-full min-h-[44px] px-4 py-2.5 bg-slate-900 text-white text-xs font-bold rounded-xl flex items-center justify-center gap-2"
                >
                  <Plus className="w-4 h-4" />
                  <span>Add Door Unit to Grid</span>
                </button>
              </form>
            </div>
          </div>

          <div className="lg:col-span-7 bg-white border border-slate-200 rounded-2xl p-5 space-y-5">
            <h2 className="text-base font-bold text-slate-900">
              Configured Apartments & Door Units
            </h2>
            {apartments.map((apt) => {
              const aptHouses = houses.filter((h) => h.apartmentId === apt.id);
              return (
                <div
                  key={apt.id}
                  className="p-4 bg-slate-50 border border-slate-200 rounded-xl space-y-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <div className="text-base font-bold text-slate-900">
                        {apt.name}
                      </div>
                      <div className="text-xs text-slate-500">
                        {apt.address} · Assigned Baiya: {apt.assignedBaiyaName || 'Raju Kumar'}
                      </div>
                    </div>
                    <button
                      onClick={() =>
                        onSaveApartment({ ...apt, isActive: !apt.isActive })
                      }
                      className="px-3 py-1.5 bg-white border border-slate-300 rounded-lg text-xs font-semibold flex items-center gap-1.5"
                    >
                      <Power className="w-3.5 h-3.5" />
                      <span>{apt.isActive ? 'Active' : 'Deactivated'}</span>
                    </button>
                  </div>
                  <div className="flex flex-wrap gap-2">
                    {aptHouses.map((h) => (
                      <div
                        key={h.id}
                        className="px-2.5 py-1.5 bg-white border border-slate-200 rounded-lg text-xs font-mono"
                      >
                        <span className="font-bold">[{h.doorNumber}]</span>{' '}
                        <span className="text-slate-600">{h.ownerName}</span>
                      </div>
                    ))}
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* SECTION 7.3: USER MANAGEMENT */}
      {section === 'users' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-4 bg-white border border-slate-200 rounded-2xl p-5">
            <h2 className="text-base font-bold text-slate-900 mb-3">
              Register Baiya or House Owner
            </h2>
            <form onSubmit={handleAddUser} className="space-y-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Full Name
                </label>
                <input
                  type="text"
                  required
                  value={newUserName}
                  onChange={(e) => setNewUserName(e.target.value)}
                  placeholder="Full Name"
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                />
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Role
                  </label>
                  <select
                    value={newUserRole}
                    onChange={(e) => setNewUserRole(e.target.value as UserRole)}
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  >
                    <option value="house_owner">House Owner</option>
                    <option value="baiya">Baiya</option>
                    <option value="admin">Admin</option>
                  </select>
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Preferred Language
                  </label>
                  <select
                    value={newUserLang}
                    onChange={(e) =>
                      setNewUserLang(e.target.value as SupportedLanguage)
                    }
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                  >
                    <option value="Tamil">Tamil</option>
                    <option value="Hindi">Hindi</option>
                    <option value="English">English</option>
                    <option value="Telugu">Telugu</option>
                    <option value="Kannada">Kannada</option>
                    <option value="Malayalam">Malayalam</option>
                  </select>
                </div>
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Apartment Assignment
                </label>
                <select
                  value={newUserAptId}
                  onChange={(e) => setNewUserAptId(e.target.value)}
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                >
                  {apartments.map((a) => (
                    <option key={a.id} value={a.id}>
                      {a.name}
                    </option>
                  ))}
                </select>
              </div>
              {newUserRole === 'house_owner' && (
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Door Number
                  </label>
                  <input
                    type="text"
                    value={newUserDoor}
                    onChange={(e) => setNewUserDoor(e.target.value)}
                    placeholder="e.g., G3"
                    className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
              )}
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Login Email
                </label>
                <input
                  type="email"
                  required
                  value={newUserEmail}
                  onChange={(e) => setNewUserEmail(e.target.value)}
                  placeholder="e.g. ramesh@baiya.com or g3@owner.com"
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Login Password
                </label>
                <input
                  type="text"
                  required
                  value={newUserPassword}
                  onChange={(e) => setNewUserPassword(e.target.value)}
                  placeholder="e.g. 123456"
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Phone Number (Optional)
                </label>
                <input
                  type="text"
                  value={newUserPhone}
                  onChange={(e) => setNewUserPhone(e.target.value)}
                  placeholder="+91 98400 12345"
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <button
                type="submit"
                className="w-full min-h-[44px] px-4 py-2.5 bg-slate-900 text-white text-xs font-bold rounded-xl"
              >
                Create Account
              </button>
            </form>
          </div>

          <div className="lg:col-span-8 bg-white border border-slate-200 rounded-2xl p-5">
            <h2 className="text-base font-bold text-slate-900 mb-4">
              Registered Platform Accounts ({users.length})
            </h2>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-sm">
                <thead>
                  <tr className="border-b border-slate-200 text-xs text-slate-500">
                    <th className="py-2.5 pr-3">Name & Credentials</th>
                    <th className="py-2.5 pr-3">Role</th>
                    <th className="py-2.5 pr-3">Language</th>
                    <th className="py-2.5 pr-3">Apartment / Door</th>
                    <th className="py-2.5 text-right">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {users.map((u) => (
                    <tr key={u.uid} className="hover:bg-slate-50">
                      <td className="py-3 pr-3 font-semibold text-slate-900">
                        {u.name}
                        <div className="text-xs text-slate-500 font-mono">
                          Email: {u.email} | Pass: {u.password || '123456'}
                        </div>
                      </td>
                      <td className="py-3 pr-3 text-xs font-semibold uppercase text-slate-700">
                        {u.role.replace('_', ' ')}
                      </td>
                      <td className="py-3 pr-3 text-xs text-slate-700">
                        {u.preferredLanguage}
                      </td>
                      <td className="py-3 pr-3 text-xs text-slate-700">
                        {u.apartmentName || 'Green Valley'}
                        {u.doorNumber ? ` · [${u.doorNumber}]` : ''}
                      </td>
                      <td className="py-3 text-right">
                        <button
                          onClick={() => onSaveUser({ ...u, isActive: !u.isActive })}
                          className="text-xs font-semibold underline text-slate-700 hover:text-slate-900"
                        >
                          {u.isActive ? 'Active' : 'Deactivated'}
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* WORK-ORDER MONITORING, AI ASSESSMENT REVIEW & OVERRIDE */}
      {section === 'orders' && (
        <div className="bg-white border border-slate-200 rounded-2xl p-5 space-y-5">
          <div>
            <h2 className="text-base font-bold text-slate-900">
              Work-Order Monitoring, AI Structured Assessment Review & Price Override
            </h2>
            <p className="text-xs text-slate-500">
              Inspect Gemini AI structured JSON parameters, confidence scores, and override calculated charges with a mandatory audit reason.
            </p>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse text-sm">
              <thead>
                <tr className="border-b border-slate-200 text-xs text-slate-500">
                  <th className="py-2.5 pr-3">Request / Door</th>
                  <th className="py-2.5 pr-3">Original & Translated</th>
                  <th className="py-2.5 pr-3">AI Assessment & Confidence</th>
                  <th className="py-2.5 pr-3 text-right">Baiya Pay</th>
                  <th className="py-2.5 pr-3 text-right">Platform Fee</th>
                  <th className="py-2.5 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {workOrders.map((wo) => {
                  const bPay =
                    wo.finalPricing?.baiyaPayment ??
                    wo.estimatedPricing?.baiyaPayment ??
                    0;
                  const pFee =
                    wo.finalPricing?.platformFee ??
                    wo.estimatedPricing?.platformFee ??
                    5;
                  return (
                    <tr key={wo.id} className="hover:bg-slate-50">
                      <td className="py-3 pr-3 align-top">
                        <div className="font-mono font-bold text-slate-900">
                          [{wo.doorNumber}] · {wo.requestId}
                        </div>
                        <div className="text-xs text-slate-500 capitalize">
                          Status: {wo.status.replace('_', ' ')}
                        </div>
                      </td>
                      <td className="py-3 pr-3 align-top max-w-xs">
                        <div className="text-xs text-slate-900 font-medium">
                          {wo.originalText}
                        </div>
                        <div className="text-xs text-slate-500 mt-0.5">
                          → {wo.translatedText}
                        </div>
                      </td>
                      <td className="py-3 pr-3 align-top text-xs">
                        <div className="font-semibold text-slate-900">
                          {wo.aiAssessment?.work_type_label || 'General'} (Conf:{' '}
                          {Math.round((wo.aiAssessment?.confidence ?? 0.9) * 100)}%)
                        </div>
                        <div className="text-slate-500 font-mono">
                          {wo.aiAssessment?.parameters.estimated_duration_minutes}m ·{' '}
                          {wo.aiAssessment?.parameters.estimated_distance_km}km ·{' '}
                          {wo.aiAssessment?.parameters.estimated_weight_kg}kg ·{' '}
                          {wo.aiAssessment?.parameters.physical_effort}
                        </div>
                        {wo.adminOverrideReason && (
                          <div className="text-amber-700 font-medium mt-0.5">
                            Override: {wo.adminOverrideReason}
                          </div>
                        )}
                      </td>
                      <td className="py-3 pr-3 align-top text-right font-mono font-bold tabular-nums text-emerald-700">
                        ₹{bPay}
                      </td>
                      <td className="py-3 pr-3 align-top text-right font-mono tabular-nums text-slate-700">
                        ₹{pFee}
                      </td>
                      <td className="py-3 align-top text-right">
                        <button
                          onClick={() => {
                            setOverrideOrder(wo);
                            setOverrideBaiyaPay(bPay);
                            setOverridePlatformFee(pFee);
                            setOverrideReason(wo.adminOverrideReason || '');
                          }}
                          className="px-3 py-1.5 bg-slate-100 hover:bg-slate-200 text-slate-800 rounded-lg text-xs font-semibold inline-flex items-center gap-1"
                        >
                          <Edit3 className="w-3.5 h-3.5" />
                          <span>Verify / Override</span>
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          {/* Audit History Log */}
          <div className="pt-4 border-t border-slate-200">
            <h3 className="text-sm font-bold text-slate-900 mb-2">
              Work-Order Audit Trail ({history.length} events)
            </h3>
            <div className="space-y-1.5 max-h-48 overflow-y-auto text-xs font-mono text-slate-600">
              {history.map((h) => (
                <div key={h.id} className="py-1 border-b border-slate-100">
                  [{new Date(h.createdAt).toLocaleTimeString()}] {h.actorName} ({h.actorRole}):{' '}
                  <span className="text-slate-900 font-semibold">{h.action}</span> — {h.note}
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* SECTION 8.8 & 9.2: ADMIN DYNAMIC PRICING & PLATFORM FEE CONFIGURATION */}
      {section === 'pricing' && (
        <div className="bg-white border border-slate-200 rounded-2xl p-6 space-y-6">
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2 border-b border-slate-100 pb-4">
            <div>
              <h2 className="text-lg font-bold text-slate-900">
                Dynamic Pricing Engine & Platform Fee Configuration (Rule v{draftRules.version})
              </h2>
              <p className="text-xs text-slate-500">
                Configure deterministic rates for Base, Time, Distance, Weight, Physical Effort, Complexity, and Platform Fees. Changes version the rules without altering historical completed orders.
              </p>
            </div>
          </div>

          {pricingSavedMsg && (
            <div className="p-4 bg-emerald-50 border border-emerald-300 text-emerald-950 rounded-xl text-sm font-medium">
              {pricingSavedMsg}
            </div>
          )}

          <form onSubmit={handleSaveRules} className="space-y-6">
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Base Charge (₹)
                </label>
                <input
                  type="number"
                  min={0}
                  value={draftRules.baseCharge}
                  onChange={(e) =>
                    setDraftRules({ ...draftRules, baseCharge: Number(e.target.value) })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Time Rate (₹ / minute)
                </label>
                <input
                  type="number"
                  step="0.25"
                  min={0}
                  value={draftRules.timeRatePerMinute}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      timeRatePerMinute: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Travel Distance Rate (₹ / km)
                </label>
                <input
                  type="number"
                  min={0}
                  value={draftRules.travelRatePerKm}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      travelRatePerKm: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Weight Rate (₹ / kg above 2kg)
                </label>
                <input
                  type="number"
                  step="0.5"
                  min={0}
                  value={draftRules.weightRatePerKg}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      weightRatePerKg: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
            </div>

            {/* Physical Effort Charges */}
            <div>
              <h3 className="text-xs font-bold text-slate-800 mb-2">
                Physical Effort Charges (₹)
              </h3>
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
                {(['light', 'medium', 'heavy', 'very_heavy'] as const).map((level) => (
                  <div key={level}>
                    <label className="block text-xs text-slate-600 capitalize mb-1">
                      {level.replace('_', ' ')} Effort
                    </label>
                    <input
                      type="number"
                      min={0}
                      value={draftRules.effortMultipliers[level]}
                      onChange={(e) =>
                        setDraftRules({
                          ...draftRules,
                          effortMultipliers: {
                            ...draftRules.effortMultipliers,
                            [level]: Number(e.target.value),
                          },
                        })
                      }
                      className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                    />
                  </div>
                ))}
              </div>
            </div>

            {/* Limits & Thresholds */}
            <div className="grid grid-cols-1 sm:grid-cols-4 gap-4">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Minimum Baiya Payment (₹)
                </label>
                <input
                  type="number"
                  min={0}
                  value={draftRules.minimumPayment}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      minimumPayment: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Maximum Baiya Payment (₹)
                </label>
                <input
                  type="number"
                  min={10}
                  value={draftRules.maximumPayment}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      maximumPayment: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Deviation Flag Threshold (%)
                </label>
                <input
                  type="number"
                  min={5}
                  max={100}
                  value={draftRules.deviationThresholdPercent}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      deviationThresholdPercent: Number(e.target.value),
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Rounding Rule
                </label>
                <select
                  value={draftRules.roundingRule}
                  onChange={(e) =>
                    setDraftRules({
                      ...draftRules,
                      roundingRule: e.target.value as
                        | 'nearest_1'
                        | 'nearest_5'
                        | 'nearest_10',
                    })
                  }
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
                >
                  <option value="nearest_1">Nearest ₹1</option>
                  <option value="nearest_5">Nearest ₹5</option>
                  <option value="nearest_10">Nearest ₹10</option>
                </select>
              </div>
            </div>

            {/* Section 9.2: Platform Fee Configuration */}
            <div className="p-4 bg-slate-50 border border-slate-200 rounded-2xl space-y-4">
              <h3 className="text-sm font-bold text-slate-900">
                Platform Fee Model Configuration (Covers Cloud, AI/Voice & Maintenance)
              </h3>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Active Platform Fee Model
                  </label>
                  <select
                    value={draftRules.platformFeeModel}
                    onChange={(e) =>
                      setDraftRules({
                        ...draftRules,
                        platformFeeModel: e.target.value as
                          | 'fixed'
                          | 'percentage'
                          | 'subscription',
                      })
                    }
                    className="w-full px-3 py-2 bg-white border border-slate-300 rounded-xl text-sm"
                  >
                    <option value="fixed">1. Fixed Fee per Completed Work Order</option>
                    <option value="percentage">2. Percentage-Based Fee (%)</option>
                    <option value="subscription">3. Monthly Apartment Subscription</option>
                  </select>
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Fixed Fee per Work Order (₹)
                  </label>
                  <input
                    type="number"
                    min={0}
                    value={draftRules.platformFeeFixed}
                    onChange={(e) =>
                      setDraftRules({
                        ...draftRules,
                        platformFeeFixed: Number(e.target.value),
                      })
                    }
                    className="w-full px-3 py-2 bg-white border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Percentage Fee (%) / Monthly Sub (₹)
                  </label>
                  <input
                    type="number"
                    min={0}
                    value={
                      draftRules.platformFeeModel === 'subscription'
                        ? draftRules.monthlySubscriptionFee
                        : draftRules.platformFeePercentage
                    }
                    onChange={(e) =>
                      draftRules.platformFeeModel === 'subscription'
                        ? setDraftRules({
                            ...draftRules,
                            monthlySubscriptionFee: Number(e.target.value),
                          })
                        : setDraftRules({
                            ...draftRules,
                            platformFeePercentage: Number(e.target.value),
                          })
                    }
                    className="w-full px-3 py-2 bg-white border border-slate-300 rounded-xl text-sm font-mono"
                  />
                </div>
              </div>
            </div>

            <button
              type="submit"
              className="min-h-[48px] px-6 py-3 bg-slate-900 hover:bg-slate-800 text-white text-sm font-bold rounded-xl"
            >
              Publish New Pricing Rule Version (v{draftRules.version + 1})
            </button>
          </form>
        </div>
      )}

      {/* SECTION 9.4 & 9.5: BAIYA MONTHLY SETTLEMENTS & HOUSE OWNER BILLING */}
      {section === 'financials' && (
        <div className="space-y-6">
          {/* Baiya Monthly Payment Statements */}
          <div className="bg-white border border-slate-200 rounded-2xl p-5">
            <h2 className="text-base font-bold text-slate-900 mb-1">
              Baiya Monthly Payment Settlements (Section 9.4)
            </h2>
            <p className="text-xs text-slate-500 mb-4">
              Separate ledger for Baiya service earnings. Mark monthly payouts as Paid with UPI/Bank transaction references.
            </p>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-sm">
                <thead>
                  <tr className="border-b border-slate-200 text-xs text-slate-500">
                    <th className="py-2.5 pr-3">Baiya & Apartment</th>
                    <th className="py-2.5 pr-3">Month</th>
                    <th className="py-2.5 pr-3 text-right">Jobs</th>
                    <th className="py-2.5 pr-3 text-right">Total Earnings</th>
                    <th className="py-2.5 pr-3 text-right">Advances / Paid</th>
                    <th className="py-2.5 pr-3 text-right">Net Payable</th>
                    <th className="py-2.5 text-right">Settlement Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {baiyaSettlements.map((s) => (
                    <tr key={s.id} className="hover:bg-slate-50">
                      <td className="py-3 pr-3">
                        <div className="font-bold text-slate-900">{s.baiyaName}</div>
                        <div className="text-xs text-slate-500">{s.apartmentName}</div>
                      </td>
                      <td className="py-3 pr-3 font-mono text-xs">{s.monthKey}</td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums">
                        {s.totalJobsCompleted}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums font-semibold">
                        ₹{s.totalEarnings}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums text-slate-600">
                        ₹{s.advances + s.amountPaid}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums font-bold text-emerald-700">
                        ₹{s.netPayable}
                      </td>
                      <td className="py-3 text-right">
                        {s.paymentStatus === 'paid' ? (
                          <span className="text-xs font-mono text-emerald-700 font-bold">
                            PAID ({s.transactionRef || 'TXN'})
                          </span>
                        ) : (
                          <button
                            onClick={() =>
                              onMarkBaiyaSettlementPaid(
                                s,
                                `UPI-BAIYA-${Math.floor(100000 + Math.random() * 900000)}`
                              )
                            }
                            className="px-3 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold rounded-lg inline-flex items-center gap-1"
                          >
                            <CheckCircle2 className="w-3.5 h-3.5" />
                            <span>Mark Paid</span>
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          {/* House Owner Billing Statements */}
          <div className="bg-white border border-slate-200 rounded-2xl p-5">
            <h2 className="text-base font-bold text-slate-900 mb-1">
              House Owner Monthly Service Statements (Section 9.5)
            </h2>
            <p className="text-xs text-slate-500 mb-4">
              House Owner Total = Baiya Service Payments + Platform Fees (Excludes actual out-of-pocket store expenses).
            </p>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-sm">
                <thead>
                  <tr className="border-b border-slate-200 text-xs text-slate-500">
                    <th className="py-2.5 pr-3">Resident & Door</th>
                    <th className="py-2.5 pr-3">Month</th>
                    <th className="py-2.5 pr-3 text-right">Jobs</th>
                    <th className="py-2.5 pr-3 text-right">Baiya Service</th>
                    <th className="py-2.5 pr-3 text-right">Platform Fees</th>
                    <th className="py-2.5 pr-3 text-right">Total Payable</th>
                    <th className="py-2.5 pr-3 text-right">Outstanding</th>
                    <th className="py-2.5 text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {ownerBills.map((b) => (
                    <tr key={b.id} className="hover:bg-slate-50">
                      <td className="py-3 pr-3">
                        <div className="font-bold text-slate-900">
                          [{b.doorNumber}] {b.ownerName}
                        </div>
                        <div className="text-xs text-slate-500">{b.apartmentName}</div>
                      </td>
                      <td className="py-3 pr-3 font-mono text-xs">{b.monthKey}</td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums">
                        {b.completedJobsCount}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums">
                        ₹{b.baiyaServicePayments}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums">
                        ₹{b.platformFees}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums font-bold">
                        ₹{b.totalPayable}
                      </td>
                      <td className="py-3 pr-3 text-right font-mono tabular-nums font-bold text-red-600">
                        ₹{b.outstandingAmount}
                      </td>
                      <td className="py-3 text-right">
                        {b.paymentStatus === 'paid' ? (
                          <span className="text-xs font-mono text-emerald-700 font-bold">
                            PAID ({b.transactionRef || 'RECEIPT'})
                          </span>
                        ) : (
                          <button
                            onClick={() =>
                              onMarkOwnerBillPaid(
                                b,
                                `UPI-OWN-${Math.floor(100000 + Math.random() * 900000)}`
                              )
                            }
                            className="px-3 py-1.5 bg-slate-900 hover:bg-slate-800 text-white text-xs font-bold rounded-lg"
                          >
                            Record Payment
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* SECTION 9.6: 10 REPORTS WITH FILTERING, PDF & EXCEL/CSV EXPORT */}
      {section === 'reports' && (
        <div className="bg-white border border-slate-200 rounded-2xl p-6 space-y-5">
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 border-b border-slate-100 pb-4">
            <div>
              <h2 className="text-lg font-bold text-slate-900">
                Operational & Financial Reports (PDF & Excel/CSV Export)
              </h2>
              <p className="text-xs text-slate-500">
                Generate all 10 required BAIYA reports filtered by apartment and role.
              </p>
            </div>
            <div className="flex items-center gap-2">
              <button
                onClick={handleExportCSV}
                className="min-h-[42px] px-4 py-2 bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
              >
                <Download className="w-4 h-4" />
                <span>Export Excel (CSV)</span>
              </button>
              <button
                onClick={() => {
                  const filteredOrders = workOrders.filter(
                    (o) =>
                      reportAptFilter === 'all' || o.apartmentId === reportAptFilter
                  );
                  const totalBaiya = filteredOrders.reduce(
                    (s, o) =>
                      s +
                      (o.finalPricing?.baiyaPayment ??
                        o.estimatedPricing?.baiyaPayment ??
                        0),
                    0
                  );
                  const totalFee = filteredOrders.reduce(
                    (s, o) =>
                      s +
                      (o.finalPricing?.platformFee ??
                        o.estimatedPricing?.platformFee ??
                        5),
                    0
                  );
                  downloadMonthlyReportPdf({
                    fileNamePrefix: `Admin_Report_${reportType}`,
                    reportTitle: `Admin Financial Report (${reportType.replace('_', ' ').toUpperCase()})`,
                    subtitle:
                      reportAptFilter === 'all'
                        ? 'All Apartments'
                        : apartments.find((a) => a.id === reportAptFilter)?.name ||
                          'Apartment',
                    filterSummary: `Type: ${reportType}`,
                    summaryItems: [
                      { label: 'Orders', value: `${filteredOrders.length}` },
                      { label: 'Baiya Income', value: `Rs.${totalBaiya}` },
                      { label: 'Platform Fee', value: `Rs.${totalFee}` },
                      {
                        label: 'Owner Total',
                        value: `Rs.${totalBaiya + totalFee}`,
                      },
                    ],
                    rows: filteredOrders.map((o) => {
                      const pay =
                        o.finalPricing?.baiyaPayment ??
                        o.estimatedPricing?.baiyaPayment ??
                        0;
                      const fee =
                        o.finalPricing?.platformFee ??
                        o.estimatedPricing?.platformFee ??
                        5;
                      return {
                        code: o.requestId,
                        partyOrDoor: `${o.apartmentName} [${o.doorNumber}]`,
                        description: limitReportDescription(
                          o.translatedText || o.originalText,
                          45
                        ),
                        date: o.createdAt
                          ? new Date(o.createdAt).toLocaleDateString()
                          : 'Current',
                        amountText: `Rs.${pay} (+Rs.${fee})`,
                      };
                    }),
                  });
                }}
                className="min-h-[42px] px-4 py-2 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-xl flex items-center gap-1.5"
              >
                <Download className="w-4 h-4" />
                <span>Download PDF Report</span>
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Report Type
              </label>
              <select
                value={reportType}
                onChange={(e) => setReportType(e.target.value)}
                className="w-full px-3 py-2.5 border border-slate-300 rounded-xl text-sm font-semibold"
              >
                <option value="monthly_work">Monthly Consolidated Report</option>
                <option value="baiya_earnings">Baiya Monthly Income Report</option>
                <option value="owner_billing">Owner Monthly Expense Report</option>
                <option value="platform_revenue">Platform Fee Revenue Report</option>
              </select>
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Apartment Filter
              </label>
              <select
                value={reportAptFilter}
                onChange={(e) => setReportAptFilter(e.target.value)}
                className="w-full px-3 py-2.5 border border-slate-300 rounded-xl text-sm"
              >
                <option value="all">All Apartments</option>
                {apartments.map((a) => (
                  <option key={a.id} value={a.id}>
                    {a.name}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="p-4 bg-slate-50 border border-slate-200 rounded-xl">
            <div className="text-xs font-bold text-slate-800 mb-3 uppercase">
              Active Report Preview (Work Description Limited to 45 Chars)
            </div>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-slate-200 text-slate-500">
                    <th className="py-2 pr-3">Request ID</th>
                    <th className="py-2 pr-3">Apartment / Door</th>
                    <th className="py-2 pr-3">Work Description (Max 45 Chars)</th>
                    <th className="py-2 pr-3 text-right">Final Baiya Pay</th>
                    <th className="py-2 text-right">Platform Fee</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-200/60">
                  {workOrders
                    .filter(
                      (o) =>
                        reportAptFilter === 'all' || o.apartmentId === reportAptFilter
                    )
                    .map((o) => (
                      <tr key={o.id}>
                        <td className="py-2.5 pr-3 font-mono">{o.requestId}</td>
                        <td className="py-2.5 pr-3 font-semibold">
                          {o.apartmentName} · [{o.doorNumber}]
                        </td>
                        <td className="py-2.5 pr-3 text-slate-700 font-medium">
                          {limitReportDescription(
                            o.translatedText || o.originalText,
                            45
                          )}
                        </td>
                        <td className="py-2.5 pr-3 text-right font-mono tabular-nums font-bold text-emerald-700">
                          ₹{o.finalPricing?.baiyaPayment ?? o.estimatedPricing?.baiyaPayment ?? 0}
                        </td>
                        <td className="py-2.5 text-right font-mono tabular-nums">
                          ₹{o.finalPricing?.platformFee ?? o.estimatedPricing?.platformFee ?? 5}
                        </td>
                      </tr>
                    ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* ADMIN PRICE OVERRIDE MODAL (Section 8.8) */}
      {overrideOrder && (
        <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-4">
            <h3 className="text-lg font-bold text-slate-900">
              Verify / Override Charge · {overrideOrder.requestId}
            </h3>
            <p className="text-xs text-slate-500">
              House [{overrideOrder.doorNumber}] · {overrideOrder.originalText}
            </p>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Baiya Payment (₹)
                </label>
                <input
                  type="number"
                  min={0}
                  value={overrideBaiyaPay}
                  onChange={(e) => setOverrideBaiyaPay(Number(e.target.value))}
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Platform Fee (₹)
                </label>
                <input
                  type="number"
                  min={0}
                  value={overridePlatformFee}
                  onChange={(e) => setOverridePlatformFee(Number(e.target.value))}
                  className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm font-mono"
                />
              </div>
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Mandatory Audit Reason for Verification / Override
              </label>
              <input
                type="text"
                required
                value={overrideReason}
                onChange={(e) => setOverrideReason(e.target.value)}
                placeholder="e.g., Approved additional staircase carry effort"
                className="w-full px-3 py-2 border border-slate-300 rounded-xl text-sm"
              />
            </div>
            <div className="flex items-center justify-end gap-2 pt-2">
              <button
                onClick={() => setOverrideOrder(null)}
                className="min-h-[40px] px-4 py-2 bg-slate-100 text-slate-700 text-xs font-semibold rounded-xl"
              >
                Cancel
              </button>
              <button
                onClick={async () => {
                  if (!overrideReason.trim()) return;
                  await onOverrideWorkOrderPrice(
                    overrideOrder,
                    overrideBaiyaPay,
                    overridePlatformFee,
                    overrideReason.trim()
                  );
                  setOverrideOrder(null);
                }}
                className="min-h-[40px] px-4 py-2 bg-slate-900 text-white text-xs font-bold rounded-xl"
              >
                Save Verified Charge
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
