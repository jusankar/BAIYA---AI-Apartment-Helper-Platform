import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_module_config.dart';
import '../../core/services/pdf_report_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 3: Admin Console with Fixed Bottom Menu (100% Database-Backed):
/// Tab 0: Dashboard (10 Summary KPIs from live Firestore data)
/// Tab 1: Accounts (Add Baiya & Owner against selected Apartment, Block & Door)
/// Tab 2: Apartments & Grid Layout (Add Apartments + Configure Block Name & Door Numbers)
/// Tab 3: Work Orders Monitor
/// Tab 4: AI Pricing & Platform Fees
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedBottomIndex = 0;

  // Account creation form controllers (Tab 1 - against Apartment)
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _selectedRole = 'baiya'; // 'baiya' | 'house_owner'
  String _selectedLanguage = 'Hindi';
  String? _selectedAccountApartmentId;
  String? _selectedAccountBlock;
  String? _selectedAccountDoor;
  bool _creatingAccount = false;

  // Apartment & Door Grid Layout Configurator controllers (Tab 2)
  final _newApartmentNameCtrl = TextEditingController();
  final _newApartmentAddressCtrl = TextEditingController();
  String? _selectedConfigApartmentId;
  final _blockNameCtrl = TextEditingController();
  final _doorNumbersCtrl = TextEditingController();

  // AI Dynamic Pricing controllers
  double _baseCharge = 15;
  double _timeRatePerMin = 1.0;
  double _distanceRatePerKm = 10.0;
  double _weightRatePerKg = 2.0;
  double _platformFeeFixed = 5.0;
  double _minimumPay = 20.0;
  int _ruleVersion = 1;

  // Report generation filters (Admin Report Tab)
  String _adminReportApartmentId = 'ALL';
  String _adminReportMonth = 'ALL';
  String _adminReportType = 'all'; // 'all' | 'baiya' | 'owner' | 'platform'
  String? _lastGeneratedTimestamp;

  // Database Accounts listing filters & pagination (Tab 1)
  String _accountsRoleFilter = 'ALL'; // 'ALL' | 'baiya' | 'house_owner' | 'admin'
  int _accountsPage = 1;
  int _accountsPageSize = 5;

  // Work Orders listing filters & pagination (Tab 3)
  String _ordersAccountTypeFilter = 'ALL'; // 'ALL' | 'baiya' | 'house_owner'
  String _ordersSelectedAccountId = 'ALL'; // 'ALL' or specific user uid
  String _ordersStatusFilter = 'ALL'; // 'ALL' | 'pending' | 'in_progress' | 'completed'
  int _ordersPage = 1;
  int _ordersPageSize = 5;

  static const List<String> _languages = [
    'Hindi',
    'Tamil',
    'English',
    'Telugu',
    'Kannada',
    'Malayalam',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _newApartmentNameCtrl.dispose();
    _newApartmentAddressCtrl.dispose();
    _blockNameCtrl.dispose();
    _doorNumbersCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleAddApartment() async {
    final name = _newApartmentNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an Apartment Name.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final repo = ref.read(firestoreRepositoryProvider);
    final created = await repo.addApartment(
      name: name,
      address: _newApartmentAddressCtrl.text.trim(),
    );

    _newApartmentNameCtrl.clear();
    _newApartmentAddressCtrl.clear();

    setState(() {
      _selectedConfigApartmentId = created.id;
      _selectedAccountApartmentId = created.id;
      _selectedAccountBlock = null;
      _selectedAccountDoor = null;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved Apartment "${created.name}" to database. Now configure its Blocks & Door Numbers below.',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );
  }

  Future<void> _handleAddBlockAndDoors(String apartmentId) async {
    final blockName = _blockNameCtrl.text.trim();
    final rawDoors = _doorNumbersCtrl.text.trim();

    if (apartmentId.isEmpty || blockName.isEmpty || rawDoors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter both Block Name (e.g. A Block) and Door Numbers (e.g. A1, A2, A3).',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final doors = rawDoors
        .split(RegExp(r'[,;\s]+'))
        .map((s) => s.trim().toUpperCase())
        .where((s) => s.isNotEmpty)
        .toList();

    final repo = ref.read(firestoreRepositoryProvider);
    final added = await repo.addBlockDoorsToApartment(
      apartmentId: apartmentId,
      blockName: blockName,
      doorNumbers: doors,
    );

    _blockNameCtrl.clear();
    _doorNumbersCtrl.clear();
    setState(() {});

    if (!mounted) return;
    final apt = repo.getApartmentById(apartmentId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved $added door(s) under "$blockName" in ${apt?.name ?? 'Apartment'} to database!',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );
  }

  Future<void> _handleCreateAccount(String apartmentId) async {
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

    final repo = ref.read(firestoreRepositoryProvider);
    final blocks = repo.getBlocksForApartment(apartmentId);
    final effectiveBlock =
        _selectedAccountBlock ?? (blocks.isNotEmpty ? blocks.first : null);
    final blockDoors = effectiveBlock != null
        ? repo.getDoorsForBlock(apartmentId, effectiveBlock)
        : <HouseUnitModel>[];
    final effectiveDoor = _selectedAccountDoor ??
        (blockDoors.isNotEmpty ? blockDoors.first.doorNumber : null);

    if (_selectedRole == 'house_owner' &&
        (effectiveBlock == null || effectiveDoor == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please configure at least one Block & Door for this Apartment in the Apartments tab first.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() => _creatingAccount = true);
    try {
      final created = await repo.createAccount(
        name: name,
        email: email,
        password: password,
        role: _selectedRole,
        preferredLanguage: _selectedLanguage,
        apartmentId: apartmentId,
        blockName: _selectedRole == 'house_owner' ? effectiveBlock : null,
        doorNumber: _selectedRole == 'house_owner' ? effectiveDoor : null,
      );

      _nameCtrl.clear();
      _emailCtrl.clear();
      _passwordCtrl.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              created.role == 'baiya'
                  ? 'Saved Baiya "${created.name}" for ${created.apartmentName} (${created.email}) to database'
                  : 'Saved Owner "${created.name}" for ${created.apartmentName} · ${created.blockName} · [${created.doorNumber}] to database',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creatingAccount = false);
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
        return 'Admin · Live Summary KPIs';
      case 1:
        return 'Admin · Add Baiya & Owner';
      case 2:
        return 'Admin · Apartments & Door Layout';
      case 3:
        return 'Admin · Work Orders Monitor';
      case 4:
        return 'Admin · AI Pricing & Fees';
      case 5:
        return 'Admin · Monthly Financial Reports';
      default:
        return 'BAIYA Admin Console';
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);
    const moduleColor = BaiyaAppTheme.adminBrandColor; // Deep Royal Purple (#5B21B6)

    return Scaffold(
      backgroundColor: AppModuleConfig.softBackground(AppModuleType.admin),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: moduleColor,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const ModuleBrandIcon(
              module: AppModuleType.admin,
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _sectionTitle(_selectedBottomIndex),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<List<ApartmentModel>>(
        stream: repo.watchApartments(),
        initialData: repo.apartments,
        builder: (context, aptSnap) {
          final apartments = aptSnap.data ?? repo.apartments;

          return StreamBuilder<List<AppUserModel>>(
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
                    return _buildDashboardKpiSection(
                      apartments,
                      accounts,
                      orders,
                    );
                  } else if (_selectedBottomIndex == 1) {
                    return _buildAccountsSection(repo, apartments, accounts);
                  } else if (_selectedBottomIndex == 2) {
                    return _buildApartmentsAndLayoutSection(repo, apartments);
                  } else if (_selectedBottomIndex == 3) {
                    return _buildWorkOrdersMonitorSection(
                      repo,
                      accounts,
                      orders,
                    );
                  } else if (_selectedBottomIndex == 4) {
                    return _buildAiPricingConfigSection();
                  } else {
                    return _buildAdminReportsSection(
                      apartments: apartments,
                      accounts: accounts,
                      orders: orders,
                    );
                  }
                },
              );
            },
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedBottomIndex,
        onTap: (index) => setState(() => _selectedBottomIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: moduleColor,
        unselectedItemColor: const Color(0xFF64748B),
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 10.5,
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
          BottomNavigationBarItem(
            icon: Icon(Icons.assessment_rounded),
            label: 'Report',
          ),
        ],
      ),
    );
  }

  /// BOTTOM MENU ITEM 0: 10 Summary KPI Cards (100% Live Database Counts)
  Widget _buildDashboardKpiSection(
    List<ApartmentModel> apartments,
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
    final totalOwnerPayable = totalBaiyaEarned + totalPlatformFees;

    final kpis = [
      {'title': 'Total Apartments', 'value': '${apartments.length}'},
      {'title': 'Registered Owners', 'value': '$ownerCount'},
      {'title': 'Registered Baiyas', 'value': '$baiyaCount'},
      {'title': 'Total Requests', 'value': '${orders.length}'},
      {'title': 'Active / Pending', 'value': '$pendingCount'},
      {'title': 'Completed Jobs', 'value': '${completedOrders.length}'},
      {'title': 'Baiya Earnings', 'value': '₹$totalBaiyaEarned'},
      {'title': 'Platform Revenue', 'value': '₹$totalPlatformFees'},
      {'title': 'Pending Settlements', 'value': '₹$totalBaiyaEarned'},
      {'title': 'Owner Bills Total', 'value': '₹$totalOwnerPayable'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (apartments.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Database is clean. Tap "Apartments" below to add your first Apartment and configure its Block & Door Grid.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedBottomIndex = 2),
                  child: const Text(
                    'Add Now',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        const Text(
          'Operational & Financial Summary (Live Database)',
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

  /// BOTTOM MENU ITEM 1: Adding Baiya & Owner against the Apartment
  Widget _buildAccountsSection(
    BaiyaFirestoreRepository repo,
    List<ApartmentModel> apartments,
    List<AppUserModel> accounts,
  ) {
    final validAptId = apartments.isEmpty
        ? null
        : (apartments.any((a) => a.id == _selectedAccountApartmentId)
            ? _selectedAccountApartmentId!
            : apartments.first.id);

    final blocks = validAptId != null
        ? repo.getBlocksForApartment(validAptId)
        : <String>[];
    final selectedBlock = (blocks.contains(_selectedAccountBlock))
        ? _selectedAccountBlock
        : (blocks.isNotEmpty ? blocks.first : null);

    final doorsInBlock = (validAptId != null && selectedBlock != null)
        ? repo
            .getDoorsForBlock(validAptId, selectedBlock)
            .map((h) => h.doorNumber)
            .toList()
        : <String>[];
    final selectedDoor = (doorsInBlock.contains(_selectedAccountDoor))
        ? _selectedAccountDoor
        : (doorsInBlock.isNotEmpty ? doorsInBlock.first : null);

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
                'Add Baiya or House Owner Against Apartment',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Select the Apartment first. Baiyas will see that Apartment’s configured Block & Door Grid layout; Owners are linked to their Block & Door Number.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),

              if (apartments.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'No Apartments Created Yet',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Please create an Apartment and configure its Blocks & Doors in the Apartments tab before creating Baiya or Owner accounts.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () =>
                            setState(() => _selectedBottomIndex = 2),
                        icon: const Icon(Icons.apartment_rounded),
                        label: const Text('Go to Apartments Tab'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Role Toggle (Baiya vs House Owner)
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

                // 1. Select Apartment Dropdown
                DropdownButtonFormField<String>(
                  value: validAptId,
                  decoration: InputDecoration(
                    labelText: 'Select Apartment',
                    prefixIcon: const Icon(Icons.apartment_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: apartments
                      .map(
                        (apt) => DropdownMenuItem(
                          value: apt.id,
                          child: Text(apt.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedAccountApartmentId = v;
                        _selectedAccountBlock = null;
                        _selectedAccountDoor = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),

                // 2. If House Owner: Select Block Name & Door Number from that Apartment's layout
                if (_selectedRole == 'house_owner') ...[
                  if (blocks.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Text(
                        'No Blocks or Doors configured for this Apartment yet. Add Blocks & Doors in the Apartments tab first.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedBlock,
                            decoration: InputDecoration(
                              labelText: 'Block / Floor',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: blocks
                                .map(
                                  (blk) => DropdownMenuItem(
                                    value: blk,
                                    child: Text(blk),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              setState(() {
                                _selectedAccountBlock = v;
                                _selectedAccountDoor = null;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedDoor,
                            decoration: InputDecoration(
                              labelText: 'Door Number',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: doorsInBlock
                                .map(
                                  (door) => DropdownMenuItem(
                                    value: door,
                                    child: Text('Door [$door]'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              setState(() => _selectedAccountDoor = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ],

                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: _selectedRole == 'baiya'
                        ? 'Baiya Full Name'
                        : 'House Owner Full Name',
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
                    labelText: 'Login Email Address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _passwordCtrl,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedLanguage,
                        decoration: InputDecoration(
                          labelText: 'Language',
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
                    onPressed: (_creatingAccount || validAptId == null)
                        ? null
                        : () => _handleCreateAccount(validAptId),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(
                      _creatingAccount
                          ? 'Saving Account to Database...'
                          : (_selectedRole == 'baiya'
                              ? 'Create Baiya for Selected Apartment'
                              : 'Create Owner for Selected Apartment & Door'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Registered Accounts List with Account Type Filters & Pagination
        _buildPaginatedDatabaseAccountsCard(repo, accounts),
      ],
    );
  }

  Widget _buildPaginatedDatabaseAccountsCard(
    BaiyaFirestoreRepository repo,
    List<AppUserModel> accounts,
  ) {
    final baiyaCount = accounts.where((a) => a.role == 'baiya').length;
    final ownerCount = accounts.where((a) => a.role == 'house_owner').length;
    final adminCount = accounts.where((a) => a.role == 'admin').length;

    final filteredAccounts = _accountsRoleFilter == 'ALL'
        ? accounts
        : accounts.where((a) => a.role == _accountsRoleFilter).toList();

    final totalCount = filteredAccounts.length;
    final totalPages =
        totalCount == 0 ? 1 : ((totalCount - 1) ~/ _accountsPageSize) + 1;
    if (_accountsPage > totalPages) {
      _accountsPage = totalPages;
    }

    final startIndex = (_accountsPage - 1) * _accountsPageSize;
    final endIndex = (startIndex + _accountsPageSize).clamp(0, totalCount);
    final pageAccounts = totalCount == 0
        ? <AppUserModel>[]
        : filteredAccounts.sublist(startIndex, endIndex);

    final filterOptions = <Map<String, String>>[
      {'key': 'ALL', 'label': 'All (${accounts.length})'},
      {'key': 'baiya', 'label': 'Baiya ($baiyaCount)'},
      {'key': 'house_owner', 'label': 'Owner ($ownerCount)'},
      {'key': 'admin', 'label': 'Admin ($adminCount)'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Database Accounts ($totalCount)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Showing ${totalCount == 0 ? 0 : startIndex + 1}–$endIndex of $totalCount account(s)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              DropdownButton<int>(
                value: _accountsPageSize,
                underline: const SizedBox.shrink(),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 / page')),
                  DropdownMenuItem(value: 10, child: Text('10 / page')),
                  DropdownMenuItem(value: 20, child: Text('20 / page')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _accountsPageSize = v;
                      _accountsPage = 1;
                    });
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Account Type Filter Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: filterOptions.map((opt) {
              final isSelected = _accountsRoleFilter == opt['key'];
              return ChoiceChip(
                label: Text(
                  opt['label']!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF334155),
                  ),
                ),
                selected: isSelected,
                selectedColor: BaiyaAppTheme.adminBrandColor,
                backgroundColor: const Color(0xFFF1F5F9),
                onSelected: (_) {
                  setState(() {
                    _accountsRoleFilter = opt['key']!;
                    _accountsPage = 1;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          if (pageAccounts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'No accounts match the selected account type filter.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            ...pageAccounts.asMap().entries.map((entry) {
              final idx = entry.key;
              final acc = entry.value;
              final itemNum = startIndex + idx + 1;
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
                        '#$itemNum · ${_roleLabel(acc.role)}',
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
                            acc.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            acc.role == 'admin'
                                ? 'Platform Admin'
                                : acc.role == 'baiya'
                                    ? 'Apartment: ${acc.apartmentName}'
                                    : 'Apartment: ${acc.apartmentName} · ${acc.blockName ?? ''} · Door [${acc.doorNumber ?? ''}]',
                            style: TextStyle(
                              fontSize: 12,
                              color: rColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Email: ${acc.email} | Pass: ${acc.password} | ${acc.preferredLanguage}',
                            style: const TextStyle(
                              fontSize: 11.5,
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

          if (totalCount > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  onPressed: _accountsPage > 1
                      ? () => setState(() => _accountsPage--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Prev'),
                ),
                Text(
                  'Page $_accountsPage of $totalPages',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _accountsPage < totalPages
                      ? () => setState(() => _accountsPage++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('Next'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// BOTTOM MENU ITEM 2:
  /// Add Apartments + Configure Door Grid / Layout (Apartment Name, Block Name, Door Number)
  Widget _buildApartmentsAndLayoutSection(
    BaiyaFirestoreRepository repo,
    List<ApartmentModel> apartments,
  ) {
    final validConfigAptId = apartments.isEmpty
        ? null
        : (apartments.any((a) => a.id == _selectedConfigApartmentId)
            ? _selectedConfigApartmentId!
            : apartments.first.id);
    final selectedApt = validConfigAptId != null
        ? repo.getApartmentById(validConfigAptId)
        : null;

    return StreamBuilder<List<HouseUnitModel>>(
      stream: repo.watchAllHouses(),
      initialData: repo.currentHouses,
      builder: (context, snap) {
        final aptHouses = validConfigAptId != null
            ? repo.getHousesForApartment(validConfigAptId)
            : <HouseUnitModel>[];
        final blocksMap = <String, List<HouseUnitModel>>{};
        for (final h in aptHouses) {
          blocksMap.putIfAbsent(h.floorName, () => []).add(h);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. ADD NEW APARTMENT CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '1. Add New Apartment to Database',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create an apartment complex so you can configure its Blocks & Door Numbers:',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _newApartmentNameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Apartment Name',
                      hintText: 'Enter Apartment Name',
                      prefixIcon: const Icon(Icons.apartment_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _newApartmentAddressCtrl,
                    decoration: InputDecoration(
                      labelText: 'Location / Address (Optional)',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _handleAddApartment,
                      icon: const Icon(Icons.add_business_rounded),
                      label: const Text(
                        'Save Apartment to Database',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (apartments.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'No apartments stored in database yet. Add an apartment above to configure its Block Name and Door Numbers.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else ...[
              // 2. CONFIGURE DOOR GRID / LAYOUT BY ADMIN
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '2. Configure Door Grid Layout (Apartment · Block · Doors)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Select Apartment, enter Block Name, and enter comma-separated Door Numbers:',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      value: validConfigAptId,
                      decoration: InputDecoration(
                        labelText: 'Select Apartment to Configure Layout',
                        prefixIcon: const Icon(Icons.domain_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: apartments
                          .map(
                            (apt) => DropdownMenuItem(
                              value: apt.id,
                              child: Text(apt.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedConfigApartmentId = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _blockNameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Block / Wing / Floor Name',
                        hintText: 'e.g. A Block, B Block, Ground Floor',
                        prefixIcon: const Icon(Icons.layers_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _doorNumbersCtrl,
                      decoration: InputDecoration(
                        labelText: 'Door Numbers (comma-separated)',
                        hintText: 'e.g. A1, A2, A3',
                        prefixIcon: const Icon(Icons.sensor_door_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: validConfigAptId == null
                            ? null
                            : () => _handleAddBlockAndDoors(validConfigAptId),
                        icon: const Icon(Icons.grid_view_rounded),
                        label: Text(
                          'Save Block & Doors to ${selectedApt?.name ?? 'Apartment'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. LIVE VISUAL DOOR GRID PREVIEW FOR SELECTED APARTMENT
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${selectedApt?.name ?? ''} · Door Grid (${aptHouses.length} Doors · ${blocksMap.length} Blocks)',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (validConfigAptId != null)
                          IconButton(
                            tooltip: 'Delete Apartment',
                            icon: const Icon(
                              Icons.delete_forever_rounded,
                              color: Color(0xFFDC2626),
                            ),
                            onPressed: () async {
                              await repo.deleteApartment(validConfigAptId);
                              setState(() {
                                _selectedConfigApartmentId = null;
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tap × on any door box to delete it from the database:',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 14),

                    if (blocksMap.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'No blocks or doors added for ${selectedApt?.name ?? 'this apartment'} yet.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      )
                    else
                      ...blocksMap.entries.map((entry) {
                        final blockName = entry.key;
                        final doors = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$blockName (${doors.map((d) => d.doorNumber).join(', ')}):',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                  if (validConfigAptId != null)
                                    TextButton(
                                      onPressed: () {
                                        repo.deleteBlockFromApartment(
                                          validConfigAptId,
                                          blockName,
                                        );
                                      },
                                      child: const Text(
                                        'Remove Block',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFFDC2626),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: doors.map((house) {
                                  final color =
                                      _resolveHouseColor(house.currentStatus);
                                  return Container(
                                    width: 78,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: color, width: 1.8),
                                    ),
                                    child: Stack(
                                      children: [
                                        Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '[${house.doorNumber}]',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14.5,
                                                  color: color,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                house.ownerName ?? 'Unassigned',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 9.5,
                                                  color: Color(0xFF475569),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned(
                                          right: -4,
                                          top: -6,
                                          child: InkWell(
                                            onTap: () =>
                                                repo.deleteDoorUnit(house.id),
                                            child: const Icon(
                                              Icons.close_rounded,
                                              size: 15,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// BOTTOM MENU ITEM 3: Work Orders Monitor with Account Type Filters & Pagination
  Widget _buildWorkOrdersMonitorSection(
    BaiyaFirestoreRepository repo,
    List<AppUserModel> accounts,
    List<WorkOrderModel> orders,
  ) {
    final baiyaAccounts = accounts.where((a) => a.role == 'baiya').toList();
    final ownerAccounts =
        accounts.where((a) => a.role == 'house_owner').toList();

    bool matchesOrderApartment({
      required String itemApartmentId,
      required String itemApartmentName,
      String? userApartmentId,
      String? userApartmentName,
    }) {
      final cleanUserAptId = (userApartmentId ?? '').trim();
      final cleanUserAptName = (userApartmentName ?? '').trim().toLowerCase();
      final cleanItemAptId = itemApartmentId.trim();
      final cleanItemAptName = itemApartmentName.trim().toLowerCase();

      if (cleanUserAptId.isEmpty && cleanUserAptName.isEmpty) return true;
      if (cleanUserAptId.isNotEmpty && cleanItemAptId == cleanUserAptId) {
        return true;
      }
      if (cleanUserAptName.isNotEmpty &&
          cleanItemAptName.isNotEmpty &&
          cleanItemAptName == cleanUserAptName) {
        return true;
      }
      if (repo.apartments.length == 1) return true;
      return false;
    }

    bool matchesBaiyaAccount(WorkOrderModel o, {AppUserModel? specificBaiya}) {
      if (specificBaiya != null) {
        if ((o.assignedBaiyaId ?? '').isNotEmpty) {
          return o.assignedBaiyaId == specificBaiya.uid;
        }
        return o.status != 'cancelled' &&
            matchesOrderApartment(
              itemApartmentId: o.apartmentId,
              itemApartmentName: o.apartmentName,
              userApartmentId: specificBaiya.apartmentId,
              userApartmentName: specificBaiya.apartmentName,
            );
      }
      if ((o.assignedBaiyaId ?? '').isNotEmpty) return true;
      if (o.status == 'cancelled') return false;
      if (baiyaAccounts.isEmpty) return true;
      return baiyaAccounts.any(
        (b) => matchesOrderApartment(
          itemApartmentId: o.apartmentId,
          itemApartmentName: o.apartmentName,
          userApartmentId: b.apartmentId,
          userApartmentName: b.apartmentName,
        ),
      );
    }

    bool matchesOwnerAccount(WorkOrderModel o, {AppUserModel? specificOwner}) {
      if (specificOwner != null) {
        if (o.ownerId.isNotEmpty && o.ownerId == specificOwner.uid) {
          return true;
        }
        final sameDoor = (specificOwner.doorNumber ?? '').trim().toUpperCase() ==
            o.doorNumber.trim().toUpperCase();
        return sameDoor &&
            matchesOrderApartment(
              itemApartmentId: o.apartmentId,
              itemApartmentName: o.apartmentName,
              userApartmentId: specificOwner.apartmentId,
              userApartmentName: specificOwner.apartmentName,
            );
      }
      return o.ownerId.isNotEmpty || o.doorNumber.isNotEmpty;
    }

    // Validate selected specific account when switching account type filter
    final selectableAccounts = _ordersAccountTypeFilter == 'baiya'
        ? baiyaAccounts
        : (_ordersAccountTypeFilter == 'house_owner'
            ? ownerAccounts
            : <AppUserModel>[]);
    if (_ordersSelectedAccountId != 'ALL' &&
        !selectableAccounts.any((a) => a.uid == _ordersSelectedAccountId)) {
      _ordersSelectedAccountId = 'ALL';
    }

    AppUserModel? selectedSpecificAccount;
    if (_ordersSelectedAccountId != 'ALL') {
      for (final acc in selectableAccounts) {
        if (acc.uid == _ordersSelectedAccountId) {
          selectedSpecificAccount = acc;
          break;
        }
      }
    }

    final baiyaOrdersCount =
        orders.where((o) => matchesBaiyaAccount(o)).length;
    final ownerOrdersCount =
        orders.where((o) => matchesOwnerAccount(o)).length;

    final filteredOrders = orders.where((o) {
      // 1. Account Type Filter
      if (_ordersAccountTypeFilter == 'baiya') {
        if (!matchesBaiyaAccount(o, specificBaiya: selectedSpecificAccount)) {
          return false;
        }
      } else if (_ordersAccountTypeFilter == 'house_owner') {
        if (!matchesOwnerAccount(o, specificOwner: selectedSpecificAccount)) {
          return false;
        }
      }

      // 2. Order Status Filter
      if (_ordersStatusFilter == 'pending') {
        return o.status == 'new';
      } else if (_ordersStatusFilter == 'in_progress') {
        return o.status == 'in_progress' || o.status == 'paused';
      } else if (_ordersStatusFilter == 'completed') {
        return o.status == 'completed';
      }
      return true;
    }).toList();

    final totalCount = filteredOrders.length;
    final totalPages =
        totalCount == 0 ? 1 : ((totalCount - 1) ~/ _ordersPageSize) + 1;
    if (_ordersPage > totalPages) {
      _ordersPage = totalPages;
    }

    final startIndex = (_ordersPage - 1) * _ordersPageSize;
    final endIndex = (startIndex + _ordersPageSize).clamp(0, totalCount);
    final pageOrders = totalCount == 0
        ? <WorkOrderModel>[]
        : filteredOrders.sublist(startIndex, endIndex);

    final accountTypeOptions = <Map<String, String>>[
      {'key': 'ALL', 'label': 'All Accounts (${orders.length})'},
      {'key': 'baiya', 'label': 'Baiya ($baiyaOrdersCount)'},
      {'key': 'house_owner', 'label': 'Owner ($ownerOrdersCount)'},
    ];

    final statusOptions = <Map<String, String>>[
      {'key': 'ALL', 'label': 'All Status'},
      {'key': 'pending', 'label': 'Pending'},
      {'key': 'in_progress', 'label': 'In Progress'},
      {'key': 'completed', 'label': 'Completed'},
    ];

    return Column(
      children: [
        // Filter & Page Size Header Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Work Orders ($totalCount)',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Showing ${totalCount == 0 ? 0 : startIndex + 1}–$endIndex of $totalCount order(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DropdownButton<int>(
                    value: _ordersPageSize,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                    items: const [
                      DropdownMenuItem(value: 5, child: Text('5 / page')),
                      DropdownMenuItem(value: 10, child: Text('10 / page')),
                      DropdownMenuItem(value: 20, child: Text('20 / page')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _ordersPageSize = v;
                          _ordersPage = 1;
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 1. Account Type Filter Chips (All Accounts / Baiya / Owner)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: accountTypeOptions.map((opt) {
                  final selected = _ordersAccountTypeFilter == opt['key'];
                  return ChoiceChip(
                    label: Text(
                      opt['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            selected ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                    selected: selected,
                    selectedColor: BaiyaAppTheme.adminBrandColor,
                    backgroundColor: const Color(0xFFF1F5F9),
                    onSelected: (_) {
                      setState(() {
                        _ordersAccountTypeFilter = opt['key']!;
                        _ordersSelectedAccountId = 'ALL';
                        _ordersPage = 1;
                      });
                    },
                  );
                }).toList(),
              ),

              // Optional Specific Account Filter Dropdown when Baiya or Owner is selected
              if (_ordersAccountTypeFilter != 'ALL' &&
                  selectableAccounts.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _ordersSelectedAccountId,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: _ordersAccountTypeFilter == 'baiya'
                        ? 'Filter by Baiya Account'
                        : 'Filter by Owner Account',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'ALL',
                      child: Text(
                        _ordersAccountTypeFilter == 'baiya'
                            ? 'All Baiya Accounts (${baiyaAccounts.length})'
                            : 'All Owner Accounts (${ownerAccounts.length})',
                      ),
                    ),
                    ...selectableAccounts.map(
                      (acc) => DropdownMenuItem(
                        value: acc.uid,
                        child: Text(
                          acc.role == 'baiya'
                              ? '${acc.name} (${acc.apartmentName})'
                              : '${acc.name} · Door [${acc.doorNumber ?? ''}] (${acc.apartmentName})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _ordersSelectedAccountId = v;
                        _ordersPage = 1;
                      });
                    }
                  },
                ),
              ],

              const SizedBox(height: 8),
              // 2. Status Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: statusOptions.map((opt) {
                    final selected = _ordersStatusFilter == opt['key'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          opt['label']!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF0F172A),
                        backgroundColor: const Color(0xFFF8FAFC),
                        onSelected: (_) {
                          setState(() {
                            _ordersStatusFilter = opt['key']!;
                            _ordersPage = 1;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // Paginated Order Cards List
        Expanded(
          child: pageOrders.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No service requests match the selected account type / status filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: pageOrders.length,
                  itemBuilder: (context, idx) {
                    final order = pageOrders[idx];
                    final itemNumber = startIndex + idx + 1;
                    Color badgeColor = BaiyaAppTheme.statusOrange;
                    if (order.status == 'completed') {
                      badgeColor = BaiyaAppTheme.statusGreen;
                    }
                    if (order.status == 'in_progress') {
                      badgeColor = BaiyaAppTheme.statusBlue;
                    }
                    if (order.status == 'cancelled') {
                      badgeColor = BaiyaAppTheme.statusGrey;
                    }

                    final baiyaLabel =
                        (order.assignedBaiyaName ?? '').trim().isNotEmpty
                            ? order.assignedBaiyaName!
                            : 'Unassigned';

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
                              Expanded(
                                child: Text(
                                  '#$itemNumber · ${order.apartmentName} · ${order.blockName} · [${order.doorNumber}]',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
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
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _ordersAccountTypeFilter == 'baiya'
                                ? order.translatedText
                                : order.originalText,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBBF7D0),
                                  ),
                                ),
                                child: Text(
                                  'OWNER: ${order.ownerName}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: Text(
                                  'BAIYA: $baiyaLabel',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${order.requestId} · Baiya Pay: ₹${order.finalPay ?? order.estimatedPay} · Fee: ₹${order.platformFee} · ${order.createdAt}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Pagination Footer Bar
        if (totalCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  onPressed: _ordersPage > 1
                      ? () => setState(() => _ordersPage--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Prev'),
                ),
                Text(
                  'Page $_ordersPage of $totalPages',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _ordersPage < totalPages
                      ? () => setState(() => _ordersPage++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('Next'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _extractAdminOrderMonth(WorkOrderModel order) {
    final completedRaw = (order.completedAt ?? '').trim();
    final createdRaw = order.createdAt.trim();
    final raw = completedRaw.isNotEmpty ? completedRaw : createdRaw;
    if (raw.length >= 3) {
      final prefix = raw.substring(0, 3);
      const validMonths = {
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      };
      if (validMonths.contains(prefix)) return prefix;
    }
    return 'Dec';
  }

  /// BOTTOM MENU ITEM 4 (Report):
  /// Admin Report Generator for:
  /// 1. Baiya Monthly Income Report
  /// 2. Owner Monthly Expense Report
  /// 3. Platform Fee Revenue Report
  Widget _buildAdminReportsSection({
    required List<ApartmentModel> apartments,
    required List<AppUserModel> accounts,
    required List<WorkOrderModel> orders,
  }) {
    final completedAll =
        orders.where((o) => o.status == 'completed').toList();

    final availableMonths = <String>{'ALL', 'Dec'};
    for (final o in completedAll) {
      availableMonths.add(_extractAdminOrderMonth(o));
    }
    if (!availableMonths.contains(_adminReportMonth)) {
      _adminReportMonth = 'ALL';
    }

    if (_adminReportApartmentId != 'ALL' &&
        !apartments.any((a) => a.id == _adminReportApartmentId)) {
      _adminReportApartmentId = 'ALL';
    }

    final filteredCompleted = completedAll.where((o) {
      final aptMatch = _adminReportApartmentId == 'ALL' ||
          o.apartmentId == _adminReportApartmentId;
      final monthMatch = _adminReportMonth == 'ALL' ||
          _extractAdminOrderMonth(o) == _adminReportMonth;
      return aptMatch && monthMatch;
    }).toList();

    final totalBaiyaIncome = filteredCompleted.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );
    final totalPlatformFee = filteredCompleted.fold<int>(
      0,
      (sum, o) => sum + o.platformFee,
    );
    final totalOwnerExpense = totalBaiyaIncome + totalPlatformFee;

    // 1. Build Baiya Monthly Income rows
    final baiyaUsers = accounts.where((a) {
      if (a.role != 'baiya') return false;
      if (_adminReportApartmentId != 'ALL' &&
          a.apartmentId != _adminReportApartmentId) {
        return false;
      }
      return true;
    }).toList();

    final baiyaReportRows = <Map<String, dynamic>>[];
    for (final b in baiyaUsers) {
      final jobs = filteredCompleted.where((o) {
        if (o.assignedBaiyaId != null && o.assignedBaiyaId!.isNotEmpty) {
          return o.assignedBaiyaId == b.uid;
        }
        return o.apartmentId == b.apartmentId;
      }).toList();
      final income = jobs.fold<int>(
        0,
        (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
      );
      final feeGenerated = jobs.fold<int>(
        0,
        (sum, o) => sum + o.platformFee,
      );
      baiyaReportRows.add({
        'name': b.name,
        'apartment': b.apartmentName,
        'jobsCount': jobs.length,
        'income': income,
        'platformFee': feeGenerated,
      });
    }

    // 2. Build Owner Monthly Expense rows
    final ownerUsers = accounts.where((a) {
      if (a.role != 'house_owner') return false;
      if (_adminReportApartmentId != 'ALL' &&
          a.apartmentId != _adminReportApartmentId) {
        return false;
      }
      return true;
    }).toList();

    final ownerReportRows = <Map<String, dynamic>>[];
    for (final owner in ownerUsers) {
      final ownerDoor = (owner.doorNumber ?? '').toUpperCase();
      final jobs = filteredCompleted.where((o) {
        if (o.ownerId == owner.uid) return true;
        return o.apartmentId == owner.apartmentId &&
            o.doorNumber.toUpperCase() == ownerDoor;
      }).toList();
      final serviceCost = jobs.fold<int>(
        0,
        (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
      );
      final feeCost = jobs.fold<int>(
        0,
        (sum, o) => sum + o.platformFee,
      );
      ownerReportRows.add({
        'name': owner.name,
        'apartment': owner.apartmentName,
        'block': owner.blockName ?? '',
        'door': owner.doorNumber ?? '',
        'jobsCount': jobs.length,
        'serviceCost': serviceCost,
        'platformFee': feeCost,
        'totalExpense': serviceCost + feeCost,
      });
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Simple Compact Report Filter & Download PDF Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.assessment_rounded,
                        color: Color(0xFF1E3A8A),
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Admin Financial Report Generator',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  if ((_lastGeneratedTimestamp ?? '').isNotEmpty)
                    Text(
                      'Synced $_lastGeneratedTimestamp',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF059669),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _adminReportApartmentId,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'ALL',
                              child: Text('Apt: All Apartments'),
                            ),
                            ...apartments.map(
                              (apt) => DropdownMenuItem(
                                value: apt.id,
                                child: Text('Apt: ${apt.name}'),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _adminReportApartmentId = v);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _adminReportMonth,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          items: availableMonths.map((m) {
                            return DropdownMenuItem<String>(
                              value: m,
                              child: Text(
                                m == 'ALL' ? 'Month: All' : 'Month: $m',
                              ),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _adminReportMonth = v);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _adminReportType,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'all',
                              child: Text('View: All Reports'),
                            ),
                            DropdownMenuItem(
                              value: 'baiya',
                              child: Text('View: Baiya Income'),
                            ),
                            DropdownMenuItem(
                              value: 'owner',
                              child: Text('View: Owner Expense'),
                            ),
                            DropdownMenuItem(
                              value: 'platform',
                              child: Text('View: Platform Fee'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _adminReportType = v);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(125, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        final now = TimeOfDay.now().format(context);
                        setState(() => _lastGeneratedTimestamp = now);

                        final repo = ref.read(firestoreRepositoryProvider);
                        for (final row in baiyaReportRows) {
                          final docId =
                              'settle_${row['name']}_${_adminReportMonth.toLowerCase()}';
                          await repo.syncMonthlyReportToFirestore(
                            collectionName: 'baiya_settlements',
                            docId: docId,
                            payload: {
                              'id': docId,
                              'baiyaName': row['name'],
                              'apartmentName': row['apartment'],
                              'month': _adminReportMonth,
                              'totalJobsCompleted': row['jobsCount'],
                              'totalEarnings': row['income'],
                              'netPayable': row['income'],
                              'platformFeeGenerated': row['platformFee'],
                              'paymentStatus': 'pending',
                            },
                          );
                        }
                        for (final row in ownerReportRows) {
                          final docId =
                              'bill_${row['name']}_${row['door']}_${_adminReportMonth.toLowerCase()}';
                          await repo.syncMonthlyReportToFirestore(
                            collectionName: 'owner_bills',
                            docId: docId,
                            payload: {
                              'id': docId,
                              'ownerName': row['name'],
                              'apartmentName': row['apartment'],
                              'blockName': row['block'],
                              'doorNumber': row['door'],
                              'month': _adminReportMonth,
                              'totalJobs': row['jobsCount'],
                              'serviceCharges': row['serviceCost'],
                              'platformFees': row['platformFee'],
                              'totalBillAmount': row['totalExpense'],
                              'outstandingAmount': row['totalExpense'],
                              'paymentStatus': 'pending',
                            },
                          );
                        }

                        if (!mounted) return;

                        final pdfRows = <PdfReportRow>[];
                        if (_adminReportType == 'baiya') {
                          for (final r in baiyaReportRows) {
                            pdfRows.add(
                              PdfReportRow(
                                code: 'BAIYA',
                                partyOrDoor: '${r['name']} (${r['apartment']})',
                                description:
                                    PdfReportService.limitWorkDescription(
                                  'Jobs: ${r['jobsCount']} | Fee Gen: Rs.${r['platformFee']}',
                                  maxLength: 45,
                                ),
                                date: _adminReportMonth,
                                amountText: 'Rs.${r['income']}',
                              ),
                            );
                          }
                        } else if (_adminReportType == 'owner') {
                          for (final r in ownerReportRows) {
                            pdfRows.add(
                              PdfReportRow(
                                code: 'Door [${r['door']}]',
                                partyOrDoor: '${r['name']} (${r['apartment']})',
                                description:
                                    PdfReportService.limitWorkDescription(
                                  'Jobs: ${r['jobsCount']} | Service: Rs.${r['serviceCost']} + Fee: Rs.${r['platformFee']}',
                                  maxLength: 45,
                                ),
                                date: _adminReportMonth,
                                amountText: 'Rs.${r['totalExpense']}',
                              ),
                            );
                          }
                        } else {
                          for (final o in filteredCompleted) {
                            final servicePay = o.finalPay ?? o.estimatedPay;
                            pdfRows.add(
                              PdfReportRow(
                                code: o.requestId,
                                partyOrDoor:
                                    'Door [${o.doorNumber}] · ${o.assignedBaiyaName ?? 'Helper'}',
                                description:
                                    PdfReportService.limitWorkDescription(
                                  o.translatedText,
                                  maxLength: 45,
                                ),
                                date: o.completedAt ?? o.createdAt,
                                amountText:
                                    'Rs.$servicePay (+Rs.${o.platformFee} Fee)',
                              ),
                            );
                          }
                        }

                        final matchingApts = apartments
                            .where((a) => a.id == _adminReportApartmentId)
                            .toList();
                        final selectedAptName = _adminReportApartmentId == 'ALL'
                            ? 'All Apartments'
                            : (matchingApts.isNotEmpty
                                ? matchingApts.first.name
                                : 'Apartment');

                        await PdfReportService.generateAndDownloadPdf(
                          context: context,
                          fileNamePrefix:
                              'Admin_Report_${_adminReportType}_$_adminReportMonth',
                          reportTitle:
                              'Admin Consolidated Financial Report (${_adminReportType.toUpperCase()})',
                          subtitle: selectedAptName,
                          filterSummary: _adminReportMonth == 'ALL'
                              ? 'All Months'
                              : 'Month: $_adminReportMonth',
                          summaryItems: [
                            PdfReportSummaryItem(
                              label: 'Baiya Income',
                              value: 'Rs.$totalBaiyaIncome',
                            ),
                            PdfReportSummaryItem(
                              label: 'Platform Fee',
                              value: 'Rs.$totalPlatformFee',
                            ),
                            PdfReportSummaryItem(
                              label: 'Owner Expense',
                              value: 'Rs.$totalOwnerExpense',
                            ),
                          ],
                          rows: pdfRows,
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                      label: const Text(
                        'Download PDF',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Consolidated Financial Summary Cards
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
                'Consolidated Monthly Summary',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Baiya Income',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E40AF),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹$totalBaiyaIncome',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE9D5FF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Platform Fee',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6B21A8),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹$totalPlatformFee',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF7E22CE),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Owner Expense',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF166534),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹$totalOwnerExpense',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 3. BAIYA MONTHLY INCOME REPORT SECTION
        if (_adminReportType == 'all' || _adminReportType == 'baiya') ...[
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '1. Baiya Monthly Income Report',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Total: ₹$totalBaiyaIncome',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (baiyaReportRows.isEmpty)
                  const Text(
                    'No Baiya accounts found for the selected filter.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  )
                else
                  ...baiyaReportRows.map((row) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${row['name']} (${row['apartment']})',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Completed Jobs: ${row['jobsCount']} · Platform Fee Generated: ₹${row['platformFee']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${row['income']}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF2563EB),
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

        // 4. HOUSE OWNER MONTHLY EXPENSE REPORT SECTION
        if (_adminReportType == 'all' || _adminReportType == 'owner') ...[
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBBF7D0), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '2. Owner Monthly Expense Report',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Total: ₹$totalOwnerExpense',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (ownerReportRows.isEmpty)
                  const Text(
                    'No House Owner accounts found for the selected filter.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  )
                else
                  ...ownerReportRows.map((row) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${row['name']} · Door [${row['door']}] (${row['block']})',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${row['apartment']} · Jobs: ${row['jobsCount']} · Service: ₹${row['serviceCost']} + Fee: ₹${row['platformFee']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${row['totalExpense']}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF16A34A),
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

        // 5. PLATFORM FEE REVENUE REPORT SECTION (with 45-char description limit)
        if (_adminReportType == 'all' || _adminReportType == 'platform') ...[
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE9D5FF), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '3. Platform Fee Revenue Statement',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Total Fee: ₹$totalPlatformFee',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF7E22CE),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Completed Orders: ${filteredCompleted.length} · Platform Fee per Order: ₹${_platformFeeFixed.toInt()}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredCompleted.isEmpty)
                  const Text(
                    'No completed orders with platform fee in the selected period.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  )
                else
                  ...filteredCompleted.map((order) {
                    final servicePay = order.finalPay ?? order.estimatedPay;
                    final limitedDesc = PdfReportService.limitWorkDescription(
                      order.translatedText,
                      maxLength: 45,
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${order.requestId} · ${order.apartmentName} · Door [${order.doorNumber}]',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  limitedDesc,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Owner: ${order.ownerName} · Baiya: ${order.assignedBaiyaName ?? 'Helper'} (₹$servicePay)',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF5FF),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFD8B4FE)),
                            ),
                            child: Text(
                              '+₹${order.platformFee} Fee',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF7E22CE),
                              ),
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
      ],
    );
  }

  /// AI Dynamic Pricing & Platform Fee Configurator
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
