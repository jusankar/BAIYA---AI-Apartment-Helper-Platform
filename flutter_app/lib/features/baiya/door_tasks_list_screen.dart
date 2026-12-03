import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/voice_audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Lists ALL tasks/requests for a clicked Door Box (e.g. when a Door has 2 tasks,
/// clicking the Door Box lists both items, and clicking any item opens its
/// Service & Status screen `WorkOrderDetailScreen`).
class DoorTasksListScreen extends ConsumerStatefulWidget {
  final String doorNumber;
  const DoorTasksListScreen({super.key, required this.doorNumber});

  @override
  ConsumerState<DoorTasksListScreen> createState() =>
      _DoorTasksListScreenState();
}

class _DoorTasksListScreenState extends ConsumerState<DoorTasksListScreen> {
  final VoiceAudioService _voiceService = VoiceAudioService();
  final Map<String, String> _translatedCache = {};
  String? _playingKey;

  @override
  void dispose() {
    _voiceService.stop();
    super.dispose();
  }

  Color _orderBadgeColor(WorkOrderModel order) {
    if (order.status == 'in_progress') return BaiyaAppTheme.statusBlue;
    if (order.status == 'paused') return const Color(0xFFD97706);
    if (order.status == 'completed') return BaiyaAppTheme.statusGreen;
    if (order.status == 'cancelled') return BaiyaAppTheme.statusGrey;
    if (order.isUrgent) return BaiyaAppTheme.statusRed;
    return BaiyaAppTheme.statusOrange;
  }

  String _orderBadgeText(WorkOrderModel order) {
    if (order.status == 'in_progress') return 'IN PROGRESS';
    if (order.status == 'paused') return 'PAUSED';
    if (order.status == 'completed') return 'COMPLETED';
    if (order.status == 'cancelled') return 'CANCELLED';
    if (order.isAvailableForOtherBaiya) return 'OPEN FOR OTHER BAIYA';
    if (order.isUrgent) return 'URGENT · NEW';
    return 'NEW REQUEST';
  }

  Future<void> _ensureTranslations(
    BaiyaFirestoreRepository repo,
    List<WorkOrderModel> orders,
    String baiyaLang,
  ) async {
    for (final order in orders) {
      final cacheKey = '${order.id}_$baiyaLang';
      if (_translatedCache.containsKey(cacheKey)) continue;
      final translated = await repo.getTranslatedTextForOrder(order, baiyaLang);
      if (!mounted) return;
      setState(() {
        _translatedCache[cacheKey] = translated;
      });
    }
  }

  Future<void> _speakItem({
    required String key,
    required String text,
    required String language,
  }) async {
    if (_playingKey == key) {
      await _voiceService.stop();
      if (mounted) setState(() => _playingKey = null);
      return;
    }
    setState(() => _playingKey = key);
    await _voiceService.speak(
      text: text,
      language: language,
      onComplete: () {
        if (mounted) setState(() => _playingKey = null);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);
    final currentUser = ref.watch(loggedInUserProvider);
    final baiyaLang = currentUser?.preferredLanguage ?? 'Hindi';
    final aptId = currentUser?.apartmentId;

    return StreamBuilder<List<WorkOrderModel>>(
      stream: repo.watchWorkOrders(),
      initialData: repo.currentWorkOrders,
      builder: (context, snapshot) {
        final house =
            repo.getHouseByDoor(widget.doorNumber, apartmentId: aptId) ??
                HouseUnitModel(
                  id: 'house_${aptId ?? ''}_${widget.doorNumber}',
                  apartmentId: aptId ?? '',
                  apartmentName: currentUser?.apartmentName ?? '',
                  floorName: '',
                  floorOrder: 0,
                  doorNumber: widget.doorNumber,
                  currentStatus: 'grey',
                  pendingRequestsCount: 0,
                );

        final allDoorOrders = repo
            .getOrdersForDoor(widget.doorNumber, apartmentId: aptId)
            .where((o) => o.status != 'cancelled')
            .toList();

        // Sort active tasks ('in_progress', 'paused', 'new') first, then completed
        allDoorOrders.sort((a, b) {
          int rank(String s) {
            if (s == 'in_progress') return 0;
            if (s == 'paused') return 1;
            if (s == 'new') return 2;
            return 3;
          }

          return rank(a.status).compareTo(rank(b.status));
        });

        final activeTasksCount = allDoorOrders
            .where((o) =>
                o.status == 'new' ||
                o.status == 'in_progress' ||
                o.status == 'paused')
            .length;

        // Trigger async translation for all tasks on this door into Baiya's language
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _ensureTranslations(repo, allDoorOrders, baiyaLang);
        });

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Door [${house.doorNumber}] · Tasks (${allDoorOrders.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.5,
                  ),
                ),
                Text(
                  '${house.ownerName ?? 'Resident'} · ${house.floorName} · Tap any task to open Service & Status',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Door Summary Header Banner
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '[${house.doorNumber}]',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${house.ownerName ?? 'House Owner'} (${house.floorName})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$activeTasksCount Active Task(s) · ${allDoorOrders.length} Total Task(s) — Tap a task below to open Service & Status:',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (allDoorOrders.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.inbox_outlined,
                        size: 44,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No service requests for Door [${house.doorNumber}] right now.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),

              // List of all tasks for this Door Box
              ...List.generate(allDoorOrders.length, (index) {
                final order = allDoorOrders[index];
                final badgeColor = _orderBadgeColor(order);
                final cacheKey = '${order.id}_$baiyaLang';
                final translatedText =
                    _translatedCache[cacheKey] ?? order.translatedText;
                final isPlayingTranslated =
                    _playingKey == 'trans_${order.id}';
                final isPlayingOriginal = _playingKey == 'orig_${order.id}';

                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    await _voiceService.stop();
                    if (context.mounted) {
                      context.push('/baiya/order/${order.id}');
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: badgeColor, width: 1.8),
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
                                    color: const Color(0xFF0F172A),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Task #${index + 1} · ${order.requestId}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  order.createdAt,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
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
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _orderBadgeText(order),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Translated text in Baiya's language
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Translated ($baiyaLang):',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF166534),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                translatedText,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Original Owner Voice Text
                        Text(
                          'Owner (${order.originalLanguage}): ${order.originalText}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Quick Hear buttons + Open Service & Status button
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _speakItem(
                                key: 'trans_${order.id}',
                                text: translatedText,
                                language: baiyaLang,
                              ),
                              icon: Icon(
                                isPlayingTranslated
                                    ? Icons.stop_circle_outlined
                                    : Icons.volume_up_rounded,
                                size: 17,
                              ),
                              label: Text(
                                isPlayingTranslated
                                    ? 'Stop'
                                    : 'Hear in $baiyaLang',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _speakItem(
                                key: 'orig_${order.id}',
                                text: order.originalText,
                                language: order.originalLanguage,
                              ),
                              icon: Icon(
                                isPlayingOriginal
                                    ? Icons.stop_circle_outlined
                                    : Icons.record_voice_over_rounded,
                                size: 17,
                              ),
                              label: Text(
                                isPlayingOriginal
                                    ? 'Stop'
                                    : 'Owner (${order.originalLanguage})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () async {
                              await _voiceService.stop();
                              if (context.mounted) {
                                context.push('/baiya/order/${order.id}');
                              }
                            },
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              'Open Task #${index + 1} Service & Status',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
