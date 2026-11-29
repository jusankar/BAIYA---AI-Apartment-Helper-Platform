import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 2 (Section 6): Elderly-Friendly House Owner Dashboard
/// Zero service category selection, large Record Request, Type Request & My Requests list.
class HouseOwnerDashboard extends ConsumerStatefulWidget {
  final String apartmentId;
  final String apartmentName;

  const HouseOwnerDashboard({
    super.key,
    this.apartmentId = 'apt_green_valley',
    this.apartmentName = 'Green Valley Apartments',
  });

  @override
  ConsumerState<HouseOwnerDashboard> createState() =>
      _HouseOwnerDashboardState();
}

class _HouseOwnerDashboardState extends ConsumerState<HouseOwnerDashboard> {
  final _textController = TextEditingController();
  bool _isRecording = false;
  bool _hasRecordedClip = false;
  bool _isUrgent = false;
  bool _submitting = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest({
    required String doorNumber,
    required String houseId,
    required String ownerId,
    required String ownerName,
    required String preferredLanguage,
  }) async {
    final text = _textController.text.trim();
    if (text.isEmpty && !_hasRecordedClip) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please record a voice request or type what you need.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final finalMessage = text.isNotEmpty
          ? text
          : 'Voice Request from Door [$doorNumber] ($ownerName) — Please bring groceries & daily items.';
      await ref.read(firestoreRepositoryProvider).submitHouseOwnerRequest(
            apartmentId: widget.apartmentId,
            houseId: houseId,
            doorNumber: doorNumber,
            ownerId: ownerId,
            ownerName: ownerName,
            text: finalMessage,
            originalLanguage: preferredLanguage,
            isUrgent: _isUrgent,
            hasVoiceRecording: _hasRecordedClip,
          );
      _textController.clear();
      setState(() {
        _hasRecordedClip = false;
        _isRecording = false;
        _isUrgent = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Request sent to Baiya! Door [$doorNumber] is now highlighted on Baiya Grid.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Color _orderStatusColor(WorkOrderModel order) {
    if (order.status == 'completed') return BaiyaAppTheme.statusGreen;
    if (order.status == 'in_progress' || order.status == 'accepted') {
      return BaiyaAppTheme.statusBlue;
    }
    if (order.isUrgent) return BaiyaAppTheme.statusRed;
    if (order.status == 'new') return BaiyaAppTheme.statusOrange;
    return BaiyaAppTheme.statusGrey;
  }

  String _orderStatusText(WorkOrderModel order) {
    if (order.status == 'completed') return 'Completed';
    if (order.status == 'in_progress' || order.status == 'accepted') {
      return 'In Progress';
    }
    if (order.isUrgent) return 'Urgent · Pending';
    if (order.status == 'new') return 'Pending Baiya';
    return 'Closed';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(loggedInUserProvider);
    final repo = ref.watch(firestoreRepositoryProvider);

    final doorNumber = currentUser?.doorNumber ?? 'G2';
    final houseId = currentUser?.houseId ?? 'house_gv_$doorNumber';
    final ownerId = currentUser?.uid ?? 'user_owner_$doorNumber';
    final ownerName = currentUser?.name ?? 'Lakshmi Narayanan';
    final preferredLang = currentUser?.preferredLanguage ?? 'Tamil';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          '${widget.apartmentName} · Door [$doorNumber]',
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
      body: StreamBuilder<List<WorkOrderModel>>(
        stream: repo.watchWorkOrders(),
        initialData: repo.currentWorkOrders,
        builder: (context, snapshot) {
          final myOrders = repo.getOrdersForDoor(doorNumber);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Welcome, $ownerName',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Door [$doorNumber] · Language: $preferredLang · Speak or type what help you need.',
                style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 20),

              // 1. Large Record Voice Request Button (Section 6.2 & 6.3)
              SizedBox(
                height: 84,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRecording
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      if (_isRecording) {
                        _isRecording = false;
                        _hasRecordedClip = true;
                        if (_textController.text.trim().isEmpty) {
                          _textController.text =
                              'Voice message ($preferredLang): Please bring 2 packets of milk and vegetables to Door [$doorNumber].';
                        }
                      } else {
                        _isRecording = true;
                      }
                    });
                  },
                  icon: Icon(
                    _isRecording ? Icons.stop_circle : Icons.mic,
                    size: 32,
                  ),
                  label: Text(
                    _isRecording
                        ? 'Tap to Stop Voice Recording'
                        : (_hasRecordedClip
                            ? 'Voice Recorded ✓ (Tap to Re-record)'
                            : 'Record Voice Request'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Type Request Box (Section 6.4)
              TextField(
                controller: _textController,
                maxLines: 3,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Or Type Your Service Request Here',
                  hintText:
                      'e.g. Please bring 2 packets of milk and 25L water can to Door [$doorNumber]',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Urgent priority checkbox
              CheckboxListTile(
                value: _isUrgent,
                onChanged: (v) => setState(() => _isUrgent = v ?? false),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Mark as Urgent Request (Highlights Red on Baiya Grid)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 8),

              SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : () => _submitRequest(
                            doorNumber: doorNumber,
                            houseId: houseId,
                            ownerId: ownerId,
                            ownerName: ownerName,
                            preferredLanguage: preferredLang,
                          ),
                  icon: const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting
                        ? 'Submitting to Baiya...'
                        : 'Submit Request to Baiya',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // 3. My Requests & Live Status List
              Text(
                'My Requests for Door [$doorNumber] (${myOrders.length})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              if (myOrders.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Text(
                    'No service requests submitted yet for your door.',
                    style: TextStyle(color: Color(0xFF64748B)),
                  ),
                )
              else
                ...myOrders.map((order) {
                  final color = _orderStatusColor(order);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              order.requestId,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _orderStatusText(order),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          order.originalText,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Estimated Baiya Charge: ₹${order.finalPay ?? order.estimatedPay} · ${order.createdAt}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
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
