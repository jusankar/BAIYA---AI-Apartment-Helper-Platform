import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 1 (Section 5.1 & 5.2): Baiya Visual Apartment Door-Number Grid Dashboard
/// Displays Ground Floor [G1..G4], First Floor [F1..F4], Second Floor [S1..S4], Third Floor [T1..T4]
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(firestoreRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Green Valley Apartments · Baiya Grid',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: StreamBuilder<List<HouseUnitModel>>(
        stream: repo.watchApartmentHouses(apartmentId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final houses = snapshot.data!;
          final floors = <String, List<HouseUnitModel>>{};
          for (final h in houses) {
            floors.putIfAbsent(h.floorName, () => []).add(h);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: floors.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.key}:',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.0,
                      ),
                      itemCount: entry.value.length,
                      itemBuilder: (context, idx) {
                        final house = entry.value[idx];
                        final color = _resolveColor(house.currentStatus);
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {},
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: color, width: 2),
                            ),
                            child: Stack(
                              children: [
                                Center(
                                  child: Text(
                                    '[${house.doorNumber}]',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                      color: color,
                                    ),
                                  ),
                                ),
                                if (house.pendingRequestsCount > 0)
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color,
                                        borderRadius: BorderRadius.circular(10),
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
            }).toList(),
          );
        },
      ),
    );
  }
}
