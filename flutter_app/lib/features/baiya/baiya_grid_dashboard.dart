import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_module_config.dart';
import '../../core/services/pdf_report_service.dart';
import '../../core/services/voice_audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 1: Baiya Workspace with Fixed Bottom Menu:
/// Tab 0: Door Grid ([G1..T4] visual apartment grid)
/// Tab 1: Active & Available Jobs (Start, Pause, Continue, Complete, Reject for Other Baiya)
/// Tab 2: Work Done (Paginated completed jobs listing)
/// Tab 3: Profile & Voice Audio Setup
class BaiyaGridDashboard extends ConsumerStatefulWidget {
  const BaiyaGridDashboard({super.key});

  @override
  ConsumerState<BaiyaGridDashboard> createState() => _BaiyaGridDashboardState();
}

class _BaiyaGridDashboardState extends ConsumerState<BaiyaGridDashboard> {
  int _selectedTabIndex = 0;

  // Pagination state for Tab 2 ("Work Done")
  int _currentPage = 1;
  int _pageSize = 5;

  // Month filter for Tab 3 ("Report" - Monthly Income)
  String _selectedReportMonth = 'ALL';

  // Local immediate override for Baiya's preferred voice & translation language
  String? _selectedVoiceLangOverride;

  final VoiceAudioService _voiceService = VoiceAudioService();

  BaiyaFirestoreRepository get repo => ref.read(firestoreRepositoryProvider);

  static const List<String> _supportedLanguages = [
    'Hindi',
    'Tamil',
    'English',
    'Telugu',
    'Kannada',
    'Malayalam',
  ];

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

  bool _matchesOrderApartment({
    required BaiyaFirestoreRepository repo,
    required String itemApartmentId,
    required String itemApartmentName,
    required String userApartmentId,
    required String userApartmentName,
  }) {
    final cleanUserAptId = userApartmentId.trim();
    final cleanUserAptName = userApartmentName.trim().toLowerCase();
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

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);
    final currentUser = ref.watch(loggedInUserProvider);
    final baiyaLang =
        _selectedVoiceLangOverride ?? currentUser?.preferredLanguage ?? 'Hindi';
    final aptId = currentUser?.apartmentId ?? '';
    final aptName = currentUser?.apartmentName.isNotEmpty == true
        ? currentUser!.apartmentName
        : (repo.getApartmentById(aptId)?.name ?? 'Apartment');
    const moduleColor = BaiyaAppTheme.baiyaBrandColor; // Emerald Teal (#047857)

    return Scaffold(
      backgroundColor: AppModuleConfig.softBackground(AppModuleType.baiya),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: moduleColor,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const ModuleBrandIcon(
              module: AppModuleType.baiya,
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedTabIndex == 0
                        ? 'Baiya · $aptName Door Grid'
                        : _selectedTabIndex == 1
                            ? 'Baiya · Active Requests'
                            : _selectedTabIndex == 2
                                ? 'Baiya · Work Done'
                                : _selectedTabIndex == 3
                                    ? 'Baiya · Monthly Income Report'
                                    : 'Baiya · Voice Settings',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '${currentUser?.name ?? 'Baiya'} · $aptName · Voice: $baiyaLang',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFD1FAE5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () async {
              await _voiceService.stop();
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<List<WorkOrderModel>>(
        stream: repo.watchWorkOrders(),
        initialData: repo.currentWorkOrders,
        builder: (context, orderSnap) {
          final allOrders = (orderSnap.data ?? repo.currentWorkOrders)
              .where((o) => _matchesOrderApartment(
                    repo: repo,
                    itemApartmentId: o.apartmentId,
                    itemApartmentName: o.apartmentName,
                    userApartmentId: aptId,
                    userApartmentName: aptName,
                  ))
              .toList();
          if (_selectedTabIndex == 0) {
            return _buildDoorGridTab(repo, aptId, aptName, allOrders);
          } else if (_selectedTabIndex == 1) {
            return _buildActiveJobsTab(repo, allOrders, baiyaLang);
          } else if (_selectedTabIndex == 2) {
            return _buildWorkDonePaginatedTab(repo, allOrders, baiyaLang);
          } else if (_selectedTabIndex == 3) {
            return _buildMonthlyIncomeReportTab(
              allOrders,
              currentUser,
              aptName,
            );
          } else {
            return _buildProfileAndVoiceTab(repo, currentUser, baiyaLang);
          }
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: (index) => setState(() => _selectedTabIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: moduleColor,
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
            icon: Icon(Icons.grid_view_rounded),
            label: 'Door Grid',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pending_actions_rounded),
            label: 'Active Jobs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.fact_check_rounded),
            label: 'Work Done',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assessment_rounded),
            label: 'Report',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.record_voice_over_rounded),
            label: 'Voice',
          ),
        ],
      ),
    );
  }

  /// TAB 0: Visual Block/Floor x Door-Number Grid configured by Admin for this Apartment
  Widget _buildDoorGridTab(
    BaiyaFirestoreRepository repo,
    String aptId,
    String aptName,
    List<WorkOrderModel> allOrders,
  ) {
    return StreamBuilder<List<HouseUnitModel>>(
      stream: repo.watchApartmentHouses(aptId),
      initialData: repo.getHousesForApartment(aptId),
      builder: (context, snapshot) {
        final houses = snapshot.data ?? repo.getHousesForApartment(aptId);
        final floors = <String, List<HouseUnitModel>>{};
        for (final h in houses) {
          floors.putIfAbsent(h.floorName, () => []).add(h);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
                  Text(
                    '$aptName (${floors.length} Blocks · ${houses.length} Doors) — Tap any Door Box to hear active service requests & change status:',
                    style: const TextStyle(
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
                      _legendDot(BaiyaAppTheme.statusBlue, 'In Progress / Paused'),
                      _legendDot(BaiyaAppTheme.statusRed, 'Urgent'),
                      _legendDot(BaiyaAppTheme.statusGrey, 'No Active Request'),
                    ],
                  ),
                ],
              ),
            ),
            if (floors.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  'No Blocks or Doors have been configured in the database for $aptName yet.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ...floors.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.key} (${entry.value.map((d) => d.doorNumber).join(', ')}):',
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
                        final doorActiveOrders = allOrders
                            .where((o) =>
                                o.doorNumber.toUpperCase() ==
                                    house.doorNumber.toUpperCase() &&
                                o.status != 'completed' &&
                                o.status != 'cancelled' &&
                                o.status != 'rejected')
                            .toList();

                        String liveStatus = 'grey';
                        if (doorActiveOrders.any((o) =>
                            o.status == 'in_progress' ||
                            o.status == 'paused')) {
                          liveStatus = 'blue';
                        } else if (doorActiveOrders.any((o) => o.isUrgent)) {
                          liveStatus = 'red';
                        } else if (doorActiveOrders.isNotEmpty) {
                          liveStatus = 'orange';
                        }

                        final color = _resolveColor(liveStatus);
                        final activeCount = doorActiveOrders.length;

                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              context.push('/baiya/door/${house.doorNumber}'),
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
                                        _statusShortLabel(liveStatus),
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
                                if (activeCount > 0)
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
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$activeCount',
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
    );
  }

  /// TAB 1: Active & Available Jobs (never includes completed, cancelled, or rejected works)
  Widget _buildActiveJobsTab(
    BaiyaFirestoreRepository repo,
    List<WorkOrderModel> allOrders,
    String baiyaLang,
  ) {
    final activeOrders = allOrders
        .where((o) =>
            o.status != 'completed' &&
            o.status != 'cancelled' &&
            o.status != 'rejected')
        .toList();

    if (activeOrders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No active or pending requests right now.',
            style: TextStyle(fontSize: 15, color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: activeOrders.length,
      itemBuilder: (context, index) {
        final order = activeOrders[index];
        final isPaused = order.status == 'paused';
        final isInProgress = order.status == 'in_progress';
        final cardColor = isInProgress
            ? BaiyaAppTheme.statusBlue
            : isPaused
                ? BaiyaAppTheme.statusOrange
                : order.isUrgent
                    ? BaiyaAppTheme.statusRed
                    : BaiyaAppTheme.statusOrange;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardColor, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Door [${order.doorNumber}]',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${order.ownerName} · ${order.requestId}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: cardColor.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isInProgress
                          ? 'IN PROGRESS'
                          : isPaused
                              ? 'PAUSED'
                              : order.isAvailableForOtherBaiya
                                  ? 'OPEN FOR OTHER BAIYA'
                                  : 'NEW REQUEST',
                      style: TextStyle(
                        color: cardColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
              if (order.isAvailableForOtherBaiya) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Text(
                    'Released by ${order.rejectedByBaiyaName ?? 'Previous Baiya'} (${order.rejectionReason ?? 'Busy'}) — Available for you to start!',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                order.translatedText,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Owner (${order.originalLanguage}): ${order.originalText}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final translated = await repo.getTranslatedTextForOrder(
                        order,
                        baiyaLang,
                      );
                      await _voiceService.speak(
                        text: translated,
                        language: baiyaLang,
                      );
                    },
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: Text('Hear in $baiyaLang'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          context.push('/baiya/order/${order.id}'),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text(
                        'Service & Status',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// TAB 2 (Requirement 3): Paginated "Work Done" Listing for Baiya
  Widget _buildWorkDonePaginatedTab(
    BaiyaFirestoreRepository repo,
    List<WorkOrderModel> allOrders,
    String baiyaLang,
  ) {
    final completedOrders =
        allOrders.where((o) => o.status == 'completed').toList();

    final totalCount = completedOrders.length;
    final totalEarned = completedOrders.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );

    final totalPages =
        totalCount == 0 ? 1 : ((totalCount - 1) ~/ _pageSize) + 1;
    if (_currentPage > totalPages) {
      _currentPage = totalPages;
    }

    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize).clamp(0, totalCount);
    final pageItems = totalCount == 0
        ? <WorkOrderModel>[]
        : completedOrders.sublist(startIndex, endIndex);

    return Column(
      children: [
        // Summary & Page Size Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Work Done: $totalCount Jobs',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    'Total Earnings: ₹$totalEarned · Showing ${totalCount == 0 ? 0 : startIndex + 1}–$endIndex of $totalCount',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
              DropdownButton<int>(
                value: _pageSize,
                underline: const SizedBox.shrink(),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 / page')),
                  DropdownMenuItem(value: 10, child: Text('10 / page')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _pageSize = v;
                      _currentPage = 1;
                    });
                  }
                },
              ),
            ],
          ),
        ),

        // Paginated List Body
        Expanded(
          child: pageItems.isEmpty
              ? const Center(
                  child: Text('No completed work orders yet.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: pageItems.length,
                  itemBuilder: (context, idx) {
                    final order = pageItems[idx];
                    final itemNumber = startIndex + idx + 1;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF16A34A),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '#$itemNumber · Door [${order.doorNumber}]',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    order.ownerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '₹${order.finalPay ?? order.estimatedPay}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.translatedText,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Original (${order.originalLanguage}): ${order.originalText}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${order.requestId} · Completed: ${order.completedAt ?? order.createdAt}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              InkWell(
                                onTap: () async {
                                  final translated =
                                      await repo.getTranslatedTextForOrder(
                                    order,
                                    baiyaLang,
                                  );
                                  await _voiceService.speak(
                                    text: translated,
                                    language: baiyaLang,
                                  );
                                },
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.volume_up_rounded,
                                      size: 16,
                                      color: Color(0xFF0F172A),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Hear',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Fixed Pagination Controls Bar above BottomNavigationBar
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
                onPressed: _currentPage > 1
                    ? () => setState(() => _currentPage--)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text('Prev'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(totalPages, (idx) {
                  final pageNum = idx + 1;
                  final isCurrent = pageNum == _currentPage;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _currentPage = pageNum),
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$pageNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isCurrent
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              OutlinedButton.icon(
                onPressed: _currentPage < totalPages
                    ? () => setState(() => _currentPage++)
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

  String _extractOrderMonth(WorkOrderModel order) {
    final completedRaw = (order.completedAt ?? '').trim();
    final createdRaw = order.createdAt.trim();
    final raw = completedRaw.isNotEmpty ? completedRaw : createdRaw;
    const validMonths = [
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
    ];
    for (final m in validMonths) {
      if (raw.startsWith(m) || raw.contains('$m ')) {
        return m;
      }
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      return validMonths[parsed.month - 1];
    }
    return 'Dec';
  }

  /// TAB 3 (Report): Baiya Monthly Income Report
  Widget _buildMonthlyIncomeReportTab(
    List<WorkOrderModel> allOrders,
    AppUserModel? currentUser,
    String aptName,
  ) {
    final baiyaId = currentUser?.uid ?? '';
    final baiyaName = currentUser?.name ?? 'Baiya';

    // All completed orders in this Baiya's apartment
    final allCompleted =
        allOrders.where((o) => o.status == 'completed').toList();

    final availableMonths = <String>['ALL'];
    for (final o in allCompleted) {
      final m = _extractOrderMonth(o);
      if (!availableMonths.contains(m)) {
        availableMonths.add(m);
      }
    }
    if (!availableMonths.contains('Dec')) {
      availableMonths.add('Dec');
    }
    final activeMonthFilter = availableMonths.contains(_selectedReportMonth)
        ? _selectedReportMonth
        : 'ALL';

    final completed = activeMonthFilter == 'ALL'
        ? allCompleted
        : allCompleted
            .where((o) => _extractOrderMonth(o) == activeMonthFilter)
            .toList();

    final inProgressOrPending = allOrders
        .where((o) => o.status == 'in_progress' || o.status == 'paused')
        .toList();

    final totalMonthlyIncome = completed.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );
    final avgPerJob = completed.isEmpty
        ? 0
        : (totalMonthlyIncome / completed.length).round();
    final activeEstimatedIncome = inProgressOrPending.fold<int>(
      0,
      (sum, o) => sum + o.estimatedPay,
    );

    // Group income by Door Number for clarity
    final doorBreakdown = <String, int>{};
    final doorJobCount = <String, int>{};
    for (final o in completed) {
      final pay = o.finalPay ?? o.estimatedPay;
      doorBreakdown[o.doorNumber] = (doorBreakdown[o.doorNumber] ?? 0) + pay;
      doorJobCount[o.doorNumber] = (doorJobCount[o.doorNumber] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Simple Filter & PDF Download Header Card
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.assessment_rounded,
                    color: Color(0xFF0F172A),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Baiya Monthly Income Report',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: activeMonthFilter,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          items: availableMonths.map((m) {
                            return DropdownMenuItem<String>(
                              value: m,
                              child: Text(
                                m == 'ALL' ? 'Month: All Months' : 'Month: $m',
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedReportMonth = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(120, 44),
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        final repo = ref.read(firestoreRepositoryProvider);
                        final settlementDocId =
                            'settle_${baiyaId.isNotEmpty ? baiyaId : 'baiya'}_${activeMonthFilter.toLowerCase()}';
                        await repo.syncMonthlyReportToFirestore(
                          collectionName: 'baiya_settlements',
                          docId: settlementDocId,
                          payload: {
                            'id': settlementDocId,
                            'baiyaId': baiyaId,
                            'baiyaName': baiyaName,
                            'apartmentName': aptName,
                            'month': activeMonthFilter,
                            'totalJobsCompleted': completed.length,
                            'totalEarnings': totalMonthlyIncome,
                            'platformFeeDeducted': 0,
                            'netPayable': totalMonthlyIncome,
                            'paymentStatus': 'pending',
                          },
                        );
                        if (!mounted) return;
                        await PdfReportService.generateAndDownloadPdf(
                          context: context,
                          fileNamePrefix:
                              'Baiya_Income_${baiyaName}_$activeMonthFilter',
                          reportTitle: 'Baiya Monthly Income Report',
                          subtitle: '$baiyaName - $aptName',
                          filterSummary: activeMonthFilter == 'ALL'
                              ? 'All Months'
                              : 'Month: $activeMonthFilter',
                          summaryItems: [
                            PdfReportSummaryItem(
                              label: 'Completed Jobs',
                              value: '${completed.length}',
                            ),
                            PdfReportSummaryItem(
                              label: 'Avg / Task',
                              value: 'Rs.$avgPerJob',
                            ),
                            PdfReportSummaryItem(
                              label: 'Total Income',
                              value: 'Rs.$totalMonthlyIncome',
                            ),
                          ],
                          rows: completed.map((o) {
                            final pay = o.finalPay ?? o.estimatedPay;
                            return PdfReportRow(
                              code: o.requestId,
                              partyOrDoor:
                                  'Door [${o.doorNumber}] (${o.ownerName})',
                              description:
                                  PdfReportService.limitWorkDescription(
                                o.translatedText,
                                maxLength: 45,
                              ),
                              date: o.completedAt ?? o.createdAt,
                              amountText: '+Rs.$pay',
                            );
                          }).toList(),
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

        // Monthly Income Summary Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBF7D0), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$baiyaName · $aptName',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Completed Tasks: ${completed.length} · Average per Task: ₹$avgPerJob',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Completed Jobs Count:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  Text(
                    '${completed.length} Jobs',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              if (inProgressOrPending.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'In-Progress Tasks (${inProgressOrPending.length} est.):',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      '₹$activeEstimatedIncome',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Monthly Income:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '₹$totalMonthlyIncome',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Door-wise Income Breakdown
        if (doorBreakdown.isNotEmpty) ...[
          const Text(
            'Income Breakdown by Door',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: doorBreakdown.entries.map((entry) {
                final door = entry.key;
                final amount = entry.value;
                final count = doorJobCount[door] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Door [$door]',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '$count completed task(s)',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '₹$amount',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Itemized Income Ledger (with 45-char description limit)
        const Text(
          'Itemized Monthly Income Ledger (Max 45 chars)',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        if (completed.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'No completed jobs recorded for the selected month yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
            ),
          )
        else
          ...completed.map((order) {
            final pay = order.finalPay ?? order.estimatedPay;
            final limitedDesc = PdfReportService.limitWorkDescription(
              order.translatedText,
              maxLength: 45,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Door [${order.doorNumber}] · ${order.ownerName} (${order.requestId})',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          limitedDesc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Completed: ${order.completedAt ?? order.createdAt}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Text(
                      '+₹$pay',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  /// TAB 4: Profile, Preferred Voice Language & Speaker Test
  Widget _buildProfileAndVoiceTab(
    BaiyaFirestoreRepository repo,
    AppUserModel? currentUser,
    String baiyaLang,
  ) {
    final testPhrase = VoiceAudioService.sampleVoiceTestPhrase(baiyaLang);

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
                'Baiya Preferred Voice & Translation Language',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Owner requests will be read aloud in your selected language using Android Text-To-Speech:',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _supportedLanguages.map((lang) {
                  final selected = lang == baiyaLang;
                  return ChoiceChip(
                    label: Text(lang),
                    selected: selected,
                    onSelected: (_) async {
                      setState(() {
                        _selectedVoiceLangOverride = lang;
                      });
                      if (currentUser != null) {
                        final updatedUser =
                            currentUser.copyWith(preferredLanguage: lang);
                        ref.read(loggedInUserProvider.notifier).state =
                            updatedUser;
                        await repo.updateUserLanguage(currentUser.uid, lang);
                        await AuthRepository.persistUserSession(updatedUser);
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sample Voice Test Phrase ($baiyaLang):',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      testPhrase,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
                    _voiceService.speak(
                      text: testPhrase,
                      language: baiyaLang,
                    );
                  },
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(
                    'Test Phone Speaker Voice ($baiyaLang)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
