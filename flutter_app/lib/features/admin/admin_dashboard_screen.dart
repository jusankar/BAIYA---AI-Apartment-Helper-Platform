import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 3 (Section 7): Admin Operational & Financial Control Dashboard
/// Allows Admin (baiya@admin.com / admin123) to create Baiya or House Owner accounts,
/// manage users, configure AI Dynamic Pricing, and monitor 10 KPI metrics.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String _selectedRole = 'baiya'; // 'baiya' | 'house_owner'
  String _selectedLanguage = 'Hindi';
  String _selectedDoor = 'G1';
  bool _creating = false;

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
                doorNumber: _selectedRole == 'house_owner' ? _selectedDoor : null,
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

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'BAIYA Admin Console',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/admin/pricing'),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('AI Pricing'),
          ),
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
        builder: (context, snapshot) {
          final accounts = snapshot.data ?? repo.accounts;
          final baiyaCount =
              accounts.where((a) => a.role == 'baiya').length;
          final ownerCount =
              accounts.where((a) => a.role == 'house_owner').length;

          final kpis = [
            {'title': 'Total Apartments', 'value': '2'},
            {'title': 'Registered Owners', 'value': '$ownerCount'},
            {'title': 'Registered Baiyas', 'value': '$baiyaCount'},
            {'title': "Today's Requests", 'value': '${repo.currentWorkOrders.length}'},
            {'title': 'Pending Requests', 'value': '4'},
            {'title': 'Completed Requests', 'value': '62'},
            {'title': 'Monthly Baiya Earnings', 'value': '₹7,970'},
            {'title': 'Monthly Platform Revenue', 'value': '₹310'},
            {'title': 'Pending Baiya Payments', 'value': '₹2,350'},
            {'title': 'Outstanding Owner Bills', 'value': '₹765'},
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. CREATE BAIYA OR OWNER ACCOUNT CARD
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
                      'Accounts created here can immediately sign in on the Login screen and view their respective role workspace.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 16),

                    // Role Selector Toggle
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
                            ? 'Baiya Full Name (e.g. Suresh Yadav)'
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
                            ? 'Login Email (e.g. suresh@baiya.com)'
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
              const SizedBox(height: 20),

              // 2. REGISTERED ACCOUNTS LIST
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
                    const SizedBox(height: 4),
                    const Text(
                      'Log out from the top-right button to sign in with any of these accounts:',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                                    'Email: ${acc.email}   |   Pass: ${acc.password}   |   ${acc.preferredLanguage}',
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
                                onPressed: () {
                                  repo.deleteAccount(acc.uid);
                                },
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. 10 OPERATIONAL & FINANCIAL SUMMARY CARDS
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
        },
      ),
    );
  }
}
