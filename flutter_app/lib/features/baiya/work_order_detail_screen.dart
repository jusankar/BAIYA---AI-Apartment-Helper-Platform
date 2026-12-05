import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/gps_work_tracker.dart';
import '../../core/services/voice_audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Section 5.3, 5.4 & 5.5 + Requirement 1 & 6:
/// - Real Voice Audio Output via FlutterTts (VoiceAudioService)
/// - Start Work, Pause, Continue (In Progress), Complete, or Reject (so it is available for other Baiya)
class WorkOrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId; // Door Number e.g. 'G2', 'F1', 'S3', 'T2'
  const WorkOrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<WorkOrderDetailScreen> createState() =>
      _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends ConsumerState<WorkOrderDetailScreen> {
  final GpsWorkTrackerService _gpsTracker = GpsWorkTrackerService();
  final VoiceAudioService _voiceService = VoiceAudioService();

  bool _isPlayingVoice = false;
  String _playingMode = 'translated'; // 'translated' | 'original'
  double _playbackProgress = 0.0;
  Timer? _audioProgressTimer;

  Timer? _workDurationTimer;
  int _liveElapsedSeconds = 0;
  bool _timerInitialized = false;

  @override
  void dispose() {
    _audioProgressTimer?.cancel();
    _workDurationTimer?.cancel();
    _voiceService.stop();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _syncLiveTimerWithOrder(WorkOrderModel? order) {
    if (order == null) return;
    if (!_timerInitialized) {
      _liveElapsedSeconds = order.elapsedSeconds;
      _timerInitialized = true;
    }
    if (order.status == 'in_progress' &&
        (_workDurationTimer == null || !_workDurationTimer!.isActive)) {
      _workDurationTimer =
          Timer.periodic(const Duration(seconds: 1), (Timer t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _liveElapsedSeconds++;
        });
      });
    } else if (order.status != 'in_progress') {
      _workDurationTimer?.cancel();
    }
  }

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

  String _orderStatusBadgeText(WorkOrderModel? order, String houseColor) {
    if (order != null) {
      if (order.status == 'in_progress') return 'IN PROGRESS (Timer Active)';
      if (order.status == 'paused') return 'PAUSED (Ready to Continue)';
      if (order.status == 'completed') return 'COMPLETED';
      if (order.status == 'cancelled') return 'CANCELLED BY OWNER';
      if (order.isAvailableForOtherBaiya) {
        return 'OPEN FOR OTHER BAIYA';
      }
      if (order.isUrgent) return 'URGENT · NEW REQUEST';
      return 'NEW REQUEST (Waiting to Start)';
    }
    switch (houseColor) {
      case 'orange':
        return 'Pending Request';
      case 'blue':
        return 'Work In Progress';
      case 'green':
        return 'Completed';
      case 'red':
        return 'Urgent Request';
      default:
        return 'No Active Request';
    }
  }

  Future<void> _toggleVoicePlayback({
    required String mode,
    required String textToSpeak,
    required String language,
  }) async {
    _audioProgressTimer?.cancel();
    if (_isPlayingVoice && _playingMode == mode) {
      await _voiceService.stop();
      if (mounted) {
        setState(() {
          _isPlayingVoice = false;
          _playbackProgress = 0.0;
        });
      }
      return;
    }

    setState(() {
      _playingMode = mode;
      _isPlayingVoice = true;
      _playbackProgress = 0.08;
    });

    _audioProgressTimer =
        Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_playbackProgress < 0.92) {
          _playbackProgress += 0.05;
        }
      });
    });

    await _voiceService.speak(
      text: textToSpeak,
      language: language,
      onComplete: () {
        _audioProgressTimer?.cancel();
        if (mounted) {
          setState(() {
            _playbackProgress = 1.0;
            _isPlayingVoice = false;
          });
        }
      },
    );
  }

  Future<void> _handleStartWork(WorkOrderModel order) async {
    final repo = ref.read(firestoreRepositoryProvider);
    final currentUser = ref.read(loggedInUserProvider);
    try {
      await _gpsTracker.startActiveWorkSession();
    } catch (_) {}

    await repo.startWorkOrder(
      orderId: order.id,
      doorNumber: order.doorNumber,
      baiyaId: currentUser?.uid ?? '',
      baiyaName: currentUser?.name ?? 'Baiya',
      apartmentId: order.apartmentId,
    );

    _workDurationTimer?.cancel();
    _workDurationTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _liveElapsedSeconds++);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Work Started for Door [${order.doorNumber}]! Timer & GPS active.',
        ),
        backgroundColor: BaiyaAppTheme.statusBlue,
      ),
    );
  }

  Future<void> _handlePauseWork(WorkOrderModel order) async {
    _workDurationTimer?.cancel();
    final repo = ref.read(firestoreRepositoryProvider);
    await repo.pauseWorkOrder(
      orderId: order.id,
      doorNumber: order.doorNumber,
      elapsedSeconds: _liveElapsedSeconds,
      apartmentId: order.apartmentId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Work Paused at ${_formatDuration(_liveElapsedSeconds)}. Tap Continue when ready.',
        ),
        backgroundColor: BaiyaAppTheme.statusOrange,
      ),
    );
  }

  Future<void> _handleContinueWork(WorkOrderModel order) async {
    final repo = ref.read(firestoreRepositoryProvider);
    final currentUser = ref.read(loggedInUserProvider);
    await repo.continueWorkOrder(
      orderId: order.id,
      doorNumber: order.doorNumber,
      baiyaId: currentUser?.uid ?? '',
      baiyaName: currentUser?.name ?? 'Baiya',
      apartmentId: order.apartmentId,
    );

    _workDurationTimer?.cancel();
    _workDurationTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _liveElapsedSeconds++);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Continued Work for Door [${order.doorNumber}] (In Progress).',
        ),
        backgroundColor: BaiyaAppTheme.statusBlue,
      ),
    );
  }

  Future<void> _handleCompleteWork(WorkOrderModel order) async {
    _workDurationTimer?.cancel();
    try {
      await _gpsTracker.stopActiveWorkSession();
    } catch (_) {}

    final repo = ref.read(firestoreRepositoryProvider);
    final currentUser = ref.read(loggedInUserProvider);
    await repo.completeWorkOrderById(
      orderId: order.id,
      doorNumber: order.doorNumber,
      elapsedSeconds: _liveElapsedSeconds,
      baiyaId: currentUser?.uid ?? '',
      baiyaName: currentUser?.name ?? 'Baiya',
      remarks: 'Completed in ${_formatDuration(_liveElapsedSeconds)}',
      apartmentId: order.apartmentId,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Work Completed for Door [${order.doorNumber}]! Moved to Work Done list.',
        ),
        backgroundColor: BaiyaAppTheme.statusGreen,
      ),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showRejectForOtherBaiyaDialog(WorkOrderModel order) async {
    final reasonCtrl = TextEditingController(
      text: 'Busy with another house — releasing for another Baiya',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject & Release for Other Baiya?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'If you cannot do this work right now, rejecting it keeps the request open so another Baiya can accept and complete it.',
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Reason for Release',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reject & Make Available'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    _workDurationTimer?.cancel();
    final repo = ref.read(firestoreRepositoryProvider);
    final currentUser = ref.read(loggedInUserProvider);
    await repo.rejectWorkOrderForOtherBaiya(
      orderId: order.id,
      doorNumber: order.doorNumber,
      baiyaId: currentUser?.uid ?? '',
      baiyaName: currentUser?.name ?? 'Baiya',
      reason: reasonCtrl.text.trim(),
      apartmentId: order.apartmentId,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Request [${order.requestId}] released and is now available for other Baiyas!',
        ),
        backgroundColor: const Color(0xFFD97706),
      ),
    );
  }

  String? _resolvedTranslatedText;
  String? _lastTranslatedKey;

  Future<void> _ensureTranslatedForBaiya(
    BaiyaFirestoreRepository repo,
    WorkOrderModel order,
    String baiyaLang,
  ) async {
    final key = '${order.id}_${baiyaLang}_${order.originalText}';
    if (_lastTranslatedKey == key && _resolvedTranslatedText != null) {
      return;
    }
    _lastTranslatedKey = key;
    final translated = await repo.getTranslatedTextForOrder(order, baiyaLang);
    if (!mounted) return;
    setState(() {
      _resolvedTranslatedText = translated;
    });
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
      builder: (context, orderSnap) {
        // Look up the specific clicked task by its unique orderId (or fallback to doorNumber)
        final activeOrder =
            repo.getOrderById(widget.orderId, apartmentId: aptId);
        final resolvedDoorNumber =
            activeOrder?.doorNumber ?? widget.orderId;

        final house =
            repo.getHouseByDoor(resolvedDoorNumber, apartmentId: aptId) ??
                HouseUnitModel(
                  id: 'house_${aptId ?? ''}_$resolvedDoorNumber',
                  apartmentId: aptId ?? '',
                  apartmentName: currentUser?.apartmentName ?? '',
                  floorName: activeOrder?.blockName ?? '',
                  floorOrder: 0,
                  doorNumber: resolvedDoorNumber,
                  ownerName: activeOrder?.ownerName,
                  currentStatus: 'grey',
                  pendingRequestsCount: 0,
                );

        if (activeOrder != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _ensureTranslatedForBaiya(repo, activeOrder, baiyaLang);
          });
        }

        final displayTranslatedText = _resolvedTranslatedText ??
            activeOrder?.translatedText ??
            '';

        _syncLiveTimerWithOrder(activeOrder);
        final statusColor = _resolveColor(house.currentStatus);

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(
              activeOrder != null
                  ? 'Door [${house.doorNumber}] · ${activeOrder.requestId}'
                  : 'Door [${house.doorNumber}] · Service & Status',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. DOOR & HOUSE OWNER HEADER CARD
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: statusColor, width: 2),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '[${house.doorNumber}]',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeOrder?.ownerName ??
                                house.ownerName ??
                                'Resident (${house.doorNumber})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${house.floorName} · ${house.apartmentName}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: activeOrder?.status == 'paused'
                                  ? const Color(0xFFD97706)
                                  : statusColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _orderStatusBadgeText(
                                activeOrder,
                                house.currentStatus,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. RELEASED BY ANOTHER BAIYA NOTICE (IF AVAILABLE FOR OTHER BAIYA)
              if (activeOrder != null &&
                  activeOrder.isAvailableForOtherBaiya) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: Color(0xFFD97706),
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Available for Other Baiya to Pick Up!',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Released by ${activeOrder.rejectedByBaiyaName ?? 'Previous Baiya'} · Reason: "${activeOrder.rejectionReason ?? 'Busy'}"',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFFB45309),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 3. SERVICE REQUESTED BY OWNER (SEE & HEAR REAL AUDIO)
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
                        const Text(
                          'Service Requested by Owner',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        if (activeOrder != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              activeOrder.requestId,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (activeOrder != null) ...[
                      // Translated instruction for Baiya in Baiya's language
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Translated for Baiya ($baiyaLang):',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF166534),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              displayTranslatedText,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Original Owner Request (Original Voice Transcript)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Owner Original Voice (${activeOrder.originalLanguage} · ${activeOrder.createdAt}):',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              activeOrder.originalText,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Baiya Payment: ₹${activeOrder.finalPay ?? activeOrder.estimatedPay}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                if (activeOrder.assignedBaiyaName != null)
                                  Text(
                                    'Assigned: ${activeOrder.assignedBaiyaName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // REAL ANDROID TTS VOICE PLAYBACK BUTTONS:
                      // 1) "Hear in <baiyaLang>" -> speaks ONLY the translated text in Baiya's language
                      // 2) "Owner (<originalLanguage>)" -> speaks ONLY the Owner's original spoken words in Owner's original language
                      const Text(
                        'Hear Voice Request (Plays through Phone Speaker):',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final translated =
                                    await repo.getTranslatedTextForOrder(
                                  activeOrder,
                                  baiyaLang,
                                );
                                if (!mounted) return;
                                setState(() {
                                  _resolvedTranslatedText = translated;
                                });
                                await _toggleVoicePlayback(
                                  mode: 'translated',
                                  textToSpeak: translated,
                                  language: baiyaLang,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: (_isPlayingVoice &&
                                        _playingMode == 'translated')
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF0F172A),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                (_isPlayingVoice &&
                                        _playingMode == 'translated')
                                    ? Icons.stop_circle_outlined
                                    : Icons.volume_up_rounded,
                              ),
                              label: Text(
                                (_isPlayingVoice &&
                                        _playingMode == 'translated')
                                    ? 'Stop Audio'
                                    : 'Hear in $baiyaLang',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _toggleVoicePlayback(
                                mode: 'original',
                                textToSpeak: activeOrder.originalText,
                                language: activeOrder.originalLanguage,
                              ),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                (_isPlayingVoice && _playingMode == 'original')
                                    ? Icons.stop_circle_outlined
                                    : Icons.record_voice_over_rounded,
                              ),
                              label: Text(
                                (_isPlayingVoice && _playingMode == 'original')
                                    ? 'Stop Voice'
                                    : 'Owner (${activeOrder.originalLanguage})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_isPlayingVoice) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.graphic_eq_rounded,
                                    color: Color(0xFF2563EB),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _playingMode == 'translated'
                                          ? 'Speaking translated request in $baiyaLang...'
                                          : 'Playing Owner Original Voice (${activeOrder.originalLanguage})...',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1D4ED8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: _playbackProgress,
                                backgroundColor: const Color(0xFFDBEAFE),
                                color: const Color(0xFF2563EB),
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'No pending request from ${house.ownerName ?? 'this owner'} right now.',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. REQUIREMENT 6: BAIYA WORK EXECUTION CONTROLS
              // (Start Work, Pause, Continue [In Progress], Complete, or Reject for Other Baiya)
              if (activeOrder != null)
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Baiya Work Action Controls',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: activeOrder.status == 'in_progress'
                                  ? const Color(0xFFDBEAFE)
                                  : activeOrder.status == 'paused'
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 15,
                                  color: activeOrder.status == 'in_progress'
                                      ? const Color(0xFF1D4ED8)
                                      : const Color(0xFF475569),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _formatDuration(_liveElapsedSeconds),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: activeOrder.status == 'in_progress'
                                        ? const Color(0xFF1D4ED8)
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Start, Pause, Continue (In Progress), Complete, or Reject (so another Baiya can take this job):',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 1. START WORK (when status == 'new')
                      if (activeOrder.status == 'new') ...[
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _handleStartWork(activeOrder),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BaiyaAppTheme.statusBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 24),
                            label: const Text(
                              'Start Work (In Progress)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // 2. PAUSE WORK (when status == 'in_progress')
                      if (activeOrder.status == 'in_progress') ...[
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _handlePauseWork(activeOrder),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD97706),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.pause_circle_filled_rounded,
                              size: 22,
                            ),
                            label: const Text(
                              'Pause Work',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // 3. CONTINUE WORK (when status == 'paused')
                      if (activeOrder.status == 'paused') ...[
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _handleContinueWork(activeOrder),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BaiyaAppTheme.statusBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.play_circle_fill_rounded,
                              size: 22,
                            ),
                            label: const Text(
                              'Continue Work (In Progress)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // 4. COMPLETE WORK (when not already completed/cancelled)
                      if (activeOrder.status != 'completed' &&
                          activeOrder.status != 'cancelled') ...[
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _handleCompleteWork(activeOrder),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BaiyaAppTheme.statusGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.check_circle_rounded,
                              size: 22,
                            ),
                            label: const Text(
                              'Complete Work',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // 5. REJECT WORK (Make Available for Other Baiya)
                        SizedBox(
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _showRejectForOtherBaiyaDialog(activeOrder),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(
                                color: Color(0xFFDC2626),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.person_remove_outlined),
                            label: const Text(
                              'Reject (Make Available for Other Baiya)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (activeOrder.status == 'completed') ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Completed by ${activeOrder.assignedBaiyaName ?? 'Baiya'} · Final Pay: ₹${activeOrder.finalPay ?? activeOrder.estimatedPay}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
