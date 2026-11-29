import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/gps_work_tracker.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Section 5.3, 5.4 & 5.5: View & Listen to Service Requested by Owner + Change Status
class WorkOrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId; // Door Number e.g. 'G2', 'F1', 'S3', 'T2'
  const WorkOrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<WorkOrderDetailScreen> createState() =>
      _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends ConsumerState<WorkOrderDetailScreen> {
  final GpsWorkTrackerService _gpsTracker = GpsWorkTrackerService();
  bool _isPlayingVoice = false;
  String _playingMode = 'translated'; // 'translated' | 'original'
  double _playbackProgress = 0.0;
  Timer? _audioTimer;
  bool _gpsSessionActive = false;

  @override
  void dispose() {
    _audioTimer?.cancel();
    super.dispose();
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

  String _statusLabel(String status) {
    switch (status) {
      case 'orange':
        return 'Pending Request (Orange)';
      case 'blue':
        return 'Work In Progress (Blue)';
      case 'green':
        return 'Completed (Green)';
      case 'red':
        return 'Urgent Request (Red)';
      default:
        return 'No Active Request (Grey)';
    }
  }

  void _toggleVoicePlayback(String mode) {
    _audioTimer?.cancel();
    if (_isPlayingVoice && _playingMode == mode) {
      setState(() {
        _isPlayingVoice = false;
        _playbackProgress = 0.0;
      });
      return;
    }

    setState(() {
      _playingMode = mode;
      _isPlayingVoice = true;
      _playbackProgress = 0.05;
    });

    _audioTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _playbackProgress += 0.08;
        if (_playbackProgress >= 1.0) {
          _playbackProgress = 1.0;
          _isPlayingVoice = false;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _handleChangeStatus(
    String newGridColor,
    String statusTitle,
  ) async {
    final repo = ref.read(firestoreRepositoryProvider);

    if (newGridColor == 'blue' && !_gpsSessionActive) {
      try {
        await _gpsTracker.startActiveWorkSession();
      } catch (_) {}
      _gpsSessionActive = true;
    } else if (newGridColor == 'green' && _gpsSessionActive) {
      try {
        await _gpsTracker.stopActiveWorkSession();
      } catch (_) {}
      _gpsSessionActive = false;
    }

    await repo.updateDoorAndOrderStatus(
      doorNumber: widget.orderId,
      newGridColor: newGridColor,
    );

    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Door [${widget.orderId}] status updated to: $statusTitle',
        ),
        backgroundColor: _resolveColor(newGridColor),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(firestoreRepositoryProvider);
    final currentUser = ref.watch(loggedInUserProvider);
    final baiyaLang = currentUser?.preferredLanguage ?? 'Hindi';

    return StreamBuilder<List<HouseUnitModel>>(
      stream: repo.watchApartmentHouses('apt_green_valley'),
      initialData: repo.currentHouses,
      builder: (context, houseSnap) {
        final house = repo.getHouseByDoor(widget.orderId);
        final doorOrders = repo.getOrdersForDoor(widget.orderId);
        final activeOrder = doorOrders.isNotEmpty ? doorOrders.first : null;
        final statusColor = _resolveColor(house.currentStatus);

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(
              'Door [${house.doorNumber}] · Service Details',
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
                            house.ownerName ?? 'Resident (${house.doorNumber})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${house.floorName} · Green Valley Apartments',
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
                              color: statusColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _statusLabel(house.currentStatus),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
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

              // 2. SERVICE REQUESTED BY OWNER (LISTEN & SEE)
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
                      // Translated instruction for Baiya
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
                              activeOrder.translatedText,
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

                      // Original Owner Request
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
                              'Original Owner Request (${activeOrder.originalLanguage} · ${activeOrder.createdAt}):',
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
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Estimated Baiya Payment: ₹${activeOrder.finalPay ?? activeOrder.estimatedPay}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // LISTEN TO VOICE REQUEST CONTROLS
                      const Text(
                        'Listen to Voice Request:',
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
                              onPressed: () =>
                                  _toggleVoicePlayback('translated'),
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
                                    : 'Listen ($baiyaLang)',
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
                              onPressed: () => _toggleVoicePlayback('original'),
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
                                    ? 'Stop Original'
                                    : 'Owner Voice (${activeOrder.originalLanguage})',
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
                                  Text(
                                    _playingMode == 'translated'
                                        ? 'Playing Translated Voice ($baiyaLang)...'
                                        : 'Playing Owner Original Voice (${activeOrder.originalLanguage})...',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1D4ED8),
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
                              const SizedBox(height: 8),
                              Text(
                                _playingMode == 'translated'
                                    ? '"${activeOrder.translatedText}"'
                                    : '"${activeOrder.originalText}"',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF1E3A8A),
                                ),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No pending request from ${house.ownerName ?? 'this owner'} right now.',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'When the house owner submits a voice or text request, it will appear here with voice playback. You can also update the door status below.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. CHANGE STATUS SECTION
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
                      'Change Service & Door Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Select a status below to update this request and the Baiya Grid box color:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 14),

                    _buildStatusActionButton(
                      color: BaiyaAppTheme.statusBlue,
                      icon: Icons.play_circle_fill_rounded,
                      title: 'Accept & Work In Progress (Blue)',
                      subtitle: 'Starts active work timer & GPS session',
                      isSelected: house.currentStatus == 'blue',
                      onTap: () => _handleChangeStatus(
                        'blue',
                        'Work In Progress (Blue)',
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildStatusActionButton(
                      color: BaiyaAppTheme.statusGreen,
                      icon: Icons.check_circle_rounded,
                      title: 'Mark Work Completed (Green)',
                      subtitle: 'Completes service & updates owner bill',
                      isSelected: house.currentStatus == 'green',
                      onTap: () => _handleChangeStatus(
                        'green',
                        'Completed (Green)',
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildStatusActionButton(
                      color: BaiyaAppTheme.statusOrange,
                      icon: Icons.schedule_rounded,
                      title: 'Pending / New Request (Orange)',
                      subtitle: 'Mark request as waiting for Baiya',
                      isSelected: house.currentStatus == 'orange',
                      onTap: () => _handleChangeStatus(
                        'orange',
                        'Pending Request (Orange)',
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildStatusActionButton(
                      color: BaiyaAppTheme.statusRed,
                      icon: Icons.warning_amber_rounded,
                      title: 'Urgent Priority Request (Red)',
                      subtitle: 'Highlight door box as Urgent on grid',
                      isSelected: house.currentStatus == 'red',
                      onTap: () => _handleChangeStatus(
                        'red',
                        'Urgent Request (Red)',
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildStatusActionButton(
                      color: BaiyaAppTheme.statusGrey,
                      icon: Icons.remove_circle_outline_rounded,
                      title: 'No Active Request / Clear (Grey)',
                      subtitle: 'Reset door box to default grey state',
                      isSelected: house.currentStatus == 'grey',
                      onTap: () => _handleChangeStatus(
                        'grey',
                        'No Active Request (Grey)',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusActionButton({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.14) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? color : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'CURRENT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
