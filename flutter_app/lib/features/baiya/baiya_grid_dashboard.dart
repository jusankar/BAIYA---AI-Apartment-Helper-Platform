import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 1 (Section 5.1 & 5.2): Baiya Visual Apartment Door-Number Grid Dashboard
/// Displays Ground Floor [G1..G4], First Floor [F1..F4], Second Floor [S1..S4], Third Floor [T1..T4]
/// Strictly no switch to Owner or Admin here; only Baiya grid and Logout.
class BaiyaGridDashboard extends ConsumerWidget {
  final String apartmentId;
  const BaiyaGridDashboard({super.key, this.apartmentId = 'apt_green_valley'});

  Color _resolveColor(String status) {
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

  String _statusShortLabel(String status) {
    switch (status) {
      case 'orange':
        return 'New Request';
      case 'blue':
        return 'In Progress';
      case 'green':
        return 'Completed';
      case 'red':
        return 'Urgent';
      default:
        return 'No Request';
    }
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(firestoreRepositoryProvider);
    final currentUser = ref.watch(loggedInUserProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Green Valley · Baiya Grid',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            Text(
              '${currentUser?.name ?? 'Baiya'} · Lang: ${currentUser?.preferredLanguage ?? 'Hindi'}',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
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
      body: StreamBuilder<List<HouseUnitModel>>(
        stream: repo.watchApartmentHouses(apartmentId),
        initialData: repo.currentHouses,
        builder: (context, snapshot) {
          final houses = snapshot.data ?? repo.currentHouses;
          final floors = <String, List<HouseUnitModel>>{};
          for (final h in houses) {
            floors.putIfAbsent(h.floorName, () => []).add(h);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 5-Color Status Legend & Instruction Banner
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tap any Door Box to listen/view owner service request & change status:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _legendDot(BaiyaAppTheme.statusOrange, 'Pending'),
                        _legendDot(BaiyaAppTheme.statusBlue, 'In Progress'),
                        _legendDot(BaiyaAppTheme.statusRed, 'Urgent'),
                        _legendDot(BaiyaAppTheme.statusGreen, 'Completed'),
                        _legendDot(BaiyaAppTheme.statusGrey, 'No Request'),
                      ],
                    ),
                  ],
                ),
              ),
              ...floors.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.key}:',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.92,
                        ),
                        itemCount: entry.value.length,
                        itemBuilder: (context, idx) {
                          final house = entry.value[idx];
                          final color = _resolveColor(house.currentStatus);
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                context.push('/baiya/order/${house.doorNumber}'),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: color, width: 2),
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
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                            color: color,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _statusShortLabel(house.currentStatus),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (house.pendingRequestsCount > 0)
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: color,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${house.pendingRequestsCount}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
