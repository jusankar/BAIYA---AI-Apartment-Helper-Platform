import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 3 (Section 7 + Requirements 2 & 7):
/// Admin Operational & Financial Control Center where EACH section is an item
/// of the Fixed Bottom Menu:
/// Tab 0: Dashboard (10 Summary KPI Cards)
/// Tab 1: Accounts (Create & Manage Baiya / House Owner Accounts)
/// Tab 2: Apartments (Floors & Door Numbers [G1..T4] Grid Monitor)
/// Tab 3: Work Orders (Live Monitoring of New / In Progress / Paused / Completed / Cancelled)
/// Tab 4: AI Pricing (Dynamic Pricing Engine & Platform Fee Rules)
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedBottomIndex = 0;

  // Account creation form controllers (Tab 1)
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _selectedRole = 'baiya'; // 'baiya' | 'house_owner'
  String _selectedLanguage = 'Hindi';
  String _selectedDoor = 'G1';
  bool _creating = false;

  // AI Dynamic Pricing controllers (Tab 4)
  double _baseCharge = 15;
  double _timeRatePerMin = 1.0;
  double _distanceRatePerKm = 10.0;
  double _weightRatePerKg = 2.0;
  double _platformFeeFixed = 5.0;
  double _minimumPay = 20.0;
  double _maximumPay = 600.0;
  int _ruleVersion = 1;

  static const List<String> _languages = [
    'Hindi',
    'Tamil',
    'English',
    'Telugu',
    'Kannada',
    'Malayalam',
  ];

  static const List<String> _doors = [
    'G1', 'G2', 'G3', 'G4',
    'F1', 'F2', 'F3', 'F4',
    'S1', 'S2', 'S3', 'S4',
    'T1', 'T2', 'T3', 'T4',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreateAccount() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter Name, Email, and Password.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() => _creating = true);
    try {
      final created =
          await ref.read(firestoreRepositoryProvider).createAccount(
                name: name,
                email: email,
                password: password,
                role: _selectedRole,
                preferredLanguage: _selectedLanguage,
                doorNumber:
                    _selectedRole == 'house_owner' ? _selectedDoor : null,
              );

      _nameCtrl.clear();
      _emailCtrl.clear();
      _passwordCtrl.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Created ${created.role == 'baiya' ? 'Baiya' : 'House Owner'} account: ${created.email} (Password: ${created.password})',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Color _roleColor(String role) {
    if (role == 'admin') return const Color(0xFF0F172A);
    if (role == 'baiya') return const Color(0xFF2563EB);
    return const Color(0xFF16A34A);
  }

  String _roleLabel(String role) {
    if (role == 'admin') return 'ADMIN';
    if (role == 'baiya') return 'BAIYA';
    return 'OWNER';
  }

  Color _resolveHouseColor(String status) {
    switch (status) {
      case 'orange':
        return BaiyaAppTheme.statusOrange;
      case 'blue':
        return BaiyaAppTheme.statusBlue;
      case 'green':
        return BaiyaAppTheme.statusGreen;
      case 'red':
        return BaiyaAppTheme.statusRed;
      default:
        return BaiyaAppTheme.statusGrey;
    }
  }

  String _sectionTitle(int index) {
    switch (index) {
      case 0:
        return 'Admin · 10 Summary KPIs';
      case 1:
        return 'Admin · Create & Manage Accounts';
      case 2:
        return 'Admin · Apartments & Door Grid';
      case 3:
        return 'Admin · Work Orders Monitor';
      case 4:
        return 'Admin · AI Pricing & Fees';
      default:
        return 'BAIYA Admin Console';
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          _sectionTitle(_selectedBottomIndex),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<List<AppUserModel>>(
        stream: repo.watchAccounts(),
        initialData: repo.accounts,
        builder: (context, accSnap) {
          final accounts = accSnap.data ?? repo.accounts;

          return StreamBuilder<List<WorkOrderModel>>(
            stream: repo.watchWorkOrders(),
            initialData: repo.currentWorkOrders,
            builder: (context, orderSnap) {
              final orders = orderSnap.data ?? repo.currentWorkOrders;

              if (_selectedBottomIndex == 0) {
                return _buildDashboardKpiSection(accounts, orders);
              } else if (_selectedBottomIndex == 1) {
                return _buildAccountsSection(repo, accounts);
              } else if (_selectedBottomIndex == 2) {
                return _buildApartmentsGridSection(repo);
              } else if (_selectedBottomIndex == 3) {
                return _buildWorkOrdersMonitorSection(orders);
              } else {
                return _buildAiPricingConfigSection();
              }
            },
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedBottomIndex,
        onTap: (index) => setState(() => _selectedBottomIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0F172A),
        unselectedItemColor: const Color(0xFF64748B),
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.manage_accounts_rounded),
            label: 'Accounts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.apartment_rounded),
            label: 'Apartments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_rounded),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.tune_rounded),
            label: 'AI Pricing',
          ),
        ],
      ),
    );
  }

  /// BOTTOM MENU ITEM 0: 10 Operational & Financial Summary KPI Cards
  Widget _buildDashboardKpiSection(
    List<AppUserModel> accounts,
    List<WorkOrderModel> orders,
  ) {
    final baiyaCount = accounts.where((a) => a.role == 'baiya').length;
    final ownerCount = accounts.where((a) => a.role == 'house_owner').length;
    final pendingCount = orders
        .where((o) =>
            o.status == 'new' ||
            o.status == 'in_progress' ||
            o.status == 'paused')
        .length;
    final completedOrders =
        orders.where((o) => o.status == 'completed').toList();
    final totalBaiyaEarned = completedOrders.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );
    final totalPlatformFees = completedOrders.length * 5;

    final kpis = [
      {'title': 'Total Apartments', 'value': '2'},
      {'title': 'Registered Owners', 'value': '$ownerCount'},
      {'title': 'Registered Baiyas', 'value': '$baiyaCount'},
      {'title': 'Total Requests', 'value': '${orders.length}'},
      {'title': 'Active / Pending', 'value': '$pendingCount'},
      {'title': 'Completed Jobs', 'value': '${completedOrders.length}'},
      {'title': 'Baiya Earnings', 'value': '₹$totalBaiyaEarned'},
      {'title': 'Platform Revenue', 'value': '₹$totalPlatformFees'},
      {'title': 'Pending Settlements', 'value': '₹2,350'},
      {'title': 'Outstanding Bills', 'value': '₹765'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Operational & Financial Summary (10 KPIs)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.65,
          ),
          itemCount: kpis.length,
          itemBuilder: (context, index) {
            final item = kpis[index];
            return Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item['title']!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item['value']!,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// BOTTOM MENU ITEM 1: Create & Manage Baiya or House Owner Accounts
  Widget _buildAccountsSection(
    BaiyaFirestoreRepository repo,
    List<AppUserModel> accounts,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create Baiya or House Owner Account',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Accounts created here can immediately sign in on the Login screen.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _selectedRole = 'baiya';
                          _selectedLanguage = 'Hindi';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _selectedRole == 'baiya'
                              ? const Color(0xFF2563EB)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.badge_outlined,
                              size: 18,
                              color: _selectedRole == 'baiya'
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Baiya Account',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: _selectedRole == 'baiya'
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _selectedRole = 'house_owner';
                          _selectedLanguage = 'Tamil';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _selectedRole == 'house_owner'
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.home_outlined,
                              size: 18,
                              color: _selectedRole == 'house_owner'
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Owner Account',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: _selectedRole == 'house_owner'
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: _selectedRole == 'baiya'
                      ? 'Baiya Full Name (e.g. मोहन / Mohan)'
                      : 'House Owner Name (e.g. Venkatesh Iyer)',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: _selectedRole == 'baiya'
                      ? 'Login Email (e.g. mohan@baiya.com)'
                      : 'Login Email (e.g. s1@owner.com)',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _passwordCtrl,
                decoration: InputDecoration(
                  labelText: 'Login Password (e.g. 123456)',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedLanguage,
                      decoration: InputDecoration(
                        labelText: 'Preferred Language',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _languages
                          .map(
                            (lang) => DropdownMenuItem(
                              value: lang,
                              child: Text(lang),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedLanguage = v);
                        }
                      },
                    ),
                  ),
                  if (_selectedRole == 'house_owner') ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedDoor,
                        decoration: InputDecoration(
                          labelText: 'Door Number',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: _doors
                            .map(
                              (door) => DropdownMenuItem(
                                value: door,
                                child: Text('Door [$door]'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedDoor = v);
                          }
                        },
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedRole == 'baiya'
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _creating ? null : _handleCreateAccount,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(
                    _creating
                        ? 'Creating Account...'
                        : (_selectedRole == 'baiya'
                            ? 'Create Baiya Account'
                            : 'Create House Owner Account'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Registered App Accounts (${accounts.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              ...accounts.map((acc) {
                final rColor = _roleColor(acc.role);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: rColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _roleLabel(acc.role),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${acc.name}${acc.doorNumber != null ? ' · Door [${acc.doorNumber}]' : ''}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Email: ${acc.email} | Pass: ${acc.password} | ${acc.preferredLanguage}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (acc.role != 'admin')
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Color(0xFFDC2626),
                            size: 20,
                          ),
                          onPressed: () => repo.deleteAccount(acc.uid),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  /// BOTTOM MENU ITEM 2: Apartments & Door Grid Monitor
  Widget _buildApartmentsGridSection(BaiyaFirestoreRepository repo) {
    return StreamBuilder<List<HouseUnitModel>>(
      stream: repo.watchApartmentHouses('apt_green_valley'),
      initialData: repo.currentHouses,
      builder: (context, snap) {
        final houses = snap.data ?? repo.currentHouses;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Green Valley Apartments · 16 Door Units',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '4 Floors (Ground, First, Second, Third) · Assigned Baiyas: Ramesh Kumar, Suresh Yadav',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 14),
                  ...houses.map((h) {
                    final color = _resolveHouseColor(h.currentStatus);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color, width: 1.5),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Door [${h.doorNumber}] · ${h.floorName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            h.ownerName ?? 'Resident',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// BOTTOM MENU ITEM 3: Work Orders Monitor across all Doors
  Widget _buildWorkOrdersMonitorSection(List<WorkOrderModel> orders) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, idx) {
        final order = orders[idx];
        Color badgeColor = BaiyaAppTheme.statusOrange;
        if (order.status == 'completed') badgeColor = BaiyaAppTheme.statusGreen;
        if (order.status == 'in_progress') badgeColor = BaiyaAppTheme.statusBlue;
        if (order.status == 'cancelled') badgeColor = BaiyaAppTheme.statusGrey;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Door [${order.doorNumber}] · ${order.requestId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      order.isAvailableForOtherBaiya
                          ? 'REASSIGNING BAIYA'
                          : order.status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                order.originalText,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Owner: ${order.ownerName} · Baiya Pay: ₹${order.finalPay ?? order.estimatedPay} · Fee: ₹${order.platformFee}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// BOTTOM MENU ITEM 4: AI Dynamic Pricing & Platform Fee Configurator
  Widget _buildAiPricingConfigSection() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Dynamic Pricing Rule Engine (v$_ruleVersion)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Configure base charge, time, travel distance, weight, and platform fee parameters:',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),

              _buildSliderRow(
                label: 'Base Charge per Request',
                valueText: '₹${_baseCharge.toStringAsFixed(0)}',
                value: _baseCharge,
                min: 10,
                max: 50,
                onChanged: (v) => setState(() => _baseCharge = v),
              ),
              _buildSliderRow(
                label: 'Time Rate per Minute',
                valueText: '₹${_timeRatePerMin.toStringAsFixed(2)}/min',
                value: _timeRatePerMin,
                min: 0.5,
                max: 5.0,
                onChanged: (v) => setState(() => _timeRatePerMin = v),
              ),
              _buildSliderRow(
                label: 'Travel Distance Rate per KM',
                valueText: '₹${_distanceRatePerKm.toStringAsFixed(0)}/km',
                value: _distanceRatePerKm,
                min: 5,
                max: 30,
                onChanged: (v) => setState(() => _distanceRatePerKm = v),
              ),
              _buildSliderRow(
                label: 'Weight Charge per KG (>5kg)',
                valueText: '₹${_weightRatePerKg.toStringAsFixed(1)}/kg',
                value: _weightRatePerKg,
                min: 1,
                max: 10,
                onChanged: (v) => setState(() => _weightRatePerKg = v),
              ),
              _buildSliderRow(
                label: 'Platform Fee per Completed Order',
                valueText: '₹${_platformFeeFixed.toStringAsFixed(0)}',
                value: _platformFeeFixed,
                min: 0,
                max: 25,
                onChanged: (v) => setState(() => _platformFeeFixed = v),
              ),
              _buildSliderRow(
                label: 'Minimum Baiya Payment',
                valueText: '₹${_minimumPay.toStringAsFixed(0)}',
                value: _minimumPay,
                min: 15,
                max: 100,
                onChanged: (v) => setState(() => _minimumPay = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    setState(() => _ruleVersion++);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Saved AI Pricing Rule v$_ruleVersion (Base: ₹${_baseCharge.toInt()}, Time: ₹${_timeRatePerMin.toStringAsFixed(1)}/m, Fee: ₹${_platformFeeFixed.toInt()})',
                        ),
                        backgroundColor: const Color(0xFF16A34A),
                      ),
                    );
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text(
                    'Save New Pricing Rule Version',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: const Color(0xFF0F172A),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
