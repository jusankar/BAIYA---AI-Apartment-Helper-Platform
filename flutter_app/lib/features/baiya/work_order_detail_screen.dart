import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/gps_work_tracker.dart';
import '../../data/repositories/firestore_repository.dart';

/// Section 5.3, 5.4 & 5.5: Multilingual Voice Playback, Accept/Reject, Start & Complete Work
class WorkOrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;
  const WorkOrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<WorkOrderDetailScreen> createState() =>
      _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends ConsumerState<WorkOrderDetailScreen> {
  final GpsWorkTrackerService _gpsTracker = GpsWorkTrackerService();
  bool _workInProgress = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Work Order ${widget.orderId}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Multilingual Voice & Translated Instruction',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                await _gpsTracker.startActiveWorkSession();
                setState(() => _workInProgress = true);
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Work (Timer + Session GPS)'),
            ),
            const SizedBox(height: 12),
            if (_workInProgress)
              ElevatedButton.icon(
                onPressed: () async {
                  final session = await _gpsTracker.stopActiveWorkSession();
                  await ref.read(firestoreRepositoryProvider).completeWorkOrder(
                        workOrderId: widget.orderId,
                        durationMinutes: session['durationMinutes'] as int,
                        distanceKm: session['distanceKm'] as double,
                        weightKg: 2.0,
                        physicalEffort: 'medium',
                        unexpectedComplexityFlag: false,
                        completionRemarks: 'Completed via Baiya Mobile App',
                      );
                },
                icon: const Icon(Icons.check_circle),
                label: const Text('Mark Work as Completed'),
              ),
          ],
        ),
      ),
    );
  }
}
