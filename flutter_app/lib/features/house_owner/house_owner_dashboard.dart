import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/voice_audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 2: House Owner Workspace with Real Microphone Speech-to-Text Recording
/// and 100% Firestore Database Persistence (Zero Hardcoded Data).
class HouseOwnerDashboard extends ConsumerStatefulWidget {
  const HouseOwnerDashboard({super.key});

  @override
  ConsumerState<HouseOwnerDashboard> createState() =>
      _HouseOwnerDashboardState();
}

class _HouseOwnerDashboardState extends ConsumerState<HouseOwnerDashboard> {
  int _selectedTabIndex = 0;

  final _textController = TextEditingController();
  final VoiceAudioService _voiceService = VoiceAudioService();

  bool _isRecording = false;
  bool _hasRecordedClip = false;
  int _recordingSeconds = 0;
  Timer? _recordTimer;
  String? _speechNotice;
  String _textBeforeCurrentSession = '';
  bool _isUrgent = false;
  bool _submitting = false;

  String _requestFilter = 'all'; // 'all' | 'not_started' | 'active' | 'completed'

  @override
  void dispose() {
    _recordTimer?.cancel();
    _textController.dispose();
    _voiceService.stopListening();
    _voiceService.stop();
    super.dispose();
  }

  /// Real Microphone Speech-to-Text Recording:
  /// Captures what the Owner actually speaks into the phone microphone and writes
  /// the live recognized words directly into [_textController].
  Future<void> _toggleRecording(String preferredLang) async {
    _recordTimer?.cancel();

    if (_isRecording) {
      await _voiceService.stopListening();
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _hasRecordedClip = _textController.text.trim().isNotEmpty;
      });
      return;
    }

    setState(() {
      _speechNotice = null;
      _textBeforeCurrentSession = _textController.text.trim();
    });

    final started = await _voiceService.startListening(
      language: preferredLang,
      onResult: (recognizedWords, isFinal) {
        if (!mounted) return;
        final cleanSpoken = recognizedWords.trim();
        if (cleanSpoken.isEmpty) return;

        final combined = _textBeforeCurrentSession.isEmpty
            ? cleanSpoken
            : '$_textBeforeCurrentSession $cleanSpoken';

        setState(() {
          _textController.text = combined;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
          _hasRecordedClip = true;
          if (isFinal) {
            _isRecording = false;
            _recordTimer?.cancel();
          }
        });
      },
      onError: (err) {
        if (!mounted) return;
        _recordTimer?.cancel();
        setState(() {
          _isRecording = false;
          _speechNotice =
              'Microphone speech recognition notice ($err). Ensure Microphone permission is allowed for this app or tap the mic icon on your keyboard.';
        });
      },
      onListeningStopped: () {
        if (!mounted) return;
        _recordTimer?.cancel();
        setState(() {
          _isRecording = false;
          _hasRecordedClip = _textController.text.trim().isNotEmpty;
        });
      },
    );

    if (!mounted) return;

    if (!started) {
      setState(() {
        _isRecording = false;
        _speechNotice =
            'Could not access phone microphone Speech-to-Text. Please enable RECORD_AUDIO permission in AndroidManifest.xml and App Settings, or use your keyboard microphone.';
      });
      return;
    }

    setState(() {
      _isRecording = true;
      _recordingSeconds = 0;
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _recordingSeconds++);
    });
  }

  Future<void> _submitRequest({
    required String apartmentId,
    required String apartmentName,
    required String blockName,
    required String doorNumber,
    required String houseId,
    required String ownerId,
    required String ownerName,
    required String preferredLanguage,
  }) async {
    if (_isRecording) {
      await _voiceService.stopListening();
      _recordTimer?.cancel();
      setState(() => _isRecording = false);
    }

    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please speak your request into the microphone or type what you need before submitting.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(firestoreRepositoryProvider).submitHouseOwnerRequest(
            apartmentId: apartmentId,
            apartmentName: apartmentName,
            blockName: blockName,
            houseId: houseId,
            doorNumber: doorNumber,
            ownerId: ownerId,
            ownerName: ownerName,
            text: text,
            originalLanguage: preferredLanguage,
            isUrgent: _isUrgent,
            hasVoiceRecording: _hasRecordedClip,
          );
      _textController.clear();
      setState(() {
        _hasRecordedClip = false;
        _isRecording = false;
        _recordingSeconds = 0;
        _isUrgent = false;
        _selectedTabIndex = 1; // Switch to "My Requests" tab
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Request saved to database! Track or cancel it (before work starts) in My Requests.',
            ),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _confirmCancelRequest(WorkOrderModel order) async {
    if (!order.canOwnerCancel) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot cancel: Baiya has already started work on this request.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel This Request?'),
        content: Text(
          'Work has not started on ${order.requestId} yet. Are you sure you want to cancel this request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Request'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Cancel Request'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await ref
        .read(firestoreRepositoryProvider)
        .cancelRequestByOwner(
          orderId: order.id,
          doorNumber: order.doorNumber,
          apartmentId: order.apartmentId,
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Request ${order.requestId} has been cancelled.'
              : 'Could not cancel request — work already started.',
        ),
        backgroundColor:
            success ? const Color(0xFF0F172A) : const Color(0xFFDC2626),
      ),
    );
  }

  Color _orderStatusColor(WorkOrderModel order) {
    if (order.status == 'completed') return BaiyaAppTheme.statusGreen;
    if (order.status == 'in_progress') return BaiyaAppTheme.statusBlue;
    if (order.status == 'paused') return const Color(0xFFD97706);
    if (order.status == 'cancelled') return BaiyaAppTheme.statusGrey;
    if (order.isUrgent) return BaiyaAppTheme.statusRed;
    return BaiyaAppTheme.statusOrange;
  }

  String _orderStatusText(WorkOrderModel order) {
    if (order.status == 'completed') return 'Completed';
    if (order.status == 'in_progress') return 'In Progress (Started)';
    if (order.status == 'paused') return 'Paused by Baiya';
    if (order.status == 'cancelled') return 'Cancelled by Owner';
    if (order.isAvailableForOtherBaiya) return 'Not Started · Reassigning Baiya';
    if (order.isUrgent) return 'Urgent · Not Started';
    return 'Not Started · Pending Baiya';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(loggedInUserProvider);
    final repo = ref.watch(firestoreRepositoryProvider);

    final apartmentId = currentUser?.apartmentId ?? '';
    final apartmentName = currentUser?.apartmentName.isNotEmpty == true
        ? currentUser!.apartmentName
        : (repo.getApartmentById(apartmentId)?.name ?? '');
    final doorNumber = currentUser?.doorNumber ?? '';
    final house = repo.getHouseByDoor(doorNumber, apartmentId: apartmentId);
    final blockName = currentUser?.blockName ?? house?.floorName ?? '';
    final houseId = currentUser?.houseId ??
        house?.id ??
        'house_${apartmentId}_$doorNumber';
    final ownerId = currentUser?.uid ?? '';
    final ownerName = currentUser?.name ?? '';
    final preferredLang = currentUser?.preferredLanguage ?? 'Tamil';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedTabIndex == 0
                  ? '$blockName · Door [$doorNumber] · New Request'
                  : _selectedTabIndex == 1
                      ? '$blockName · Door [$doorNumber] · My Requests'
                      : '$blockName · Door [$doorNumber] · Monthly Bill',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5),
            ),
            Text(
              '$ownerName · $apartmentName ($blockName · [$doorNumber])',
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await _voiceService.stopListening();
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
        builder: (context, snapshot) {
          final myOrders =
              repo.getOrdersForDoor(doorNumber, apartmentId: apartmentId);

          if (_selectedTabIndex == 0) {
            return _buildNewRequestTab(
              apartmentId: apartmentId,
              apartmentName: apartmentName,
              blockName: blockName,
              doorNumber: doorNumber,
              houseId: houseId,
              ownerId: ownerId,
              ownerName: ownerName,
              preferredLang: preferredLang,
            );
          } else if (_selectedTabIndex == 1) {
            return _buildMyRequestsTab(myOrders, preferredLang);
          } else {
            return _buildMonthlyBillsTab(
              myOrders,
              apartmentName,
              blockName,
              doorNumber,
              ownerName,
              preferredLang,
            );
          }
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: (index) => setState(() => _selectedTabIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0F172A),
        unselectedItemColor: const Color(0xFF64748B),
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.mic_rounded),
            label: 'New Request',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_rounded),
            label: 'My Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Monthly Bill',
          ),
        ],
      ),
    );
  }

  /// TAB 0: Real Microphone Speech-to-Text Voice Request + Live Speaker Playback
  Widget _buildNewRequestTab({
    required String apartmentId,
    required String apartmentName,
    required String blockName,
    required String doorNumber,
    required String houseId,
    required String ownerId,
    required String ownerName,
    required String preferredLang,
  }) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Welcome, $ownerName',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$apartmentName · $blockName · Door [$doorNumber] · Voice Language: $preferredLang',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        const SizedBox(height: 18),

        // 1. Real Microphone Voice Recording Button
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
            onPressed: () => _toggleRecording(preferredLang),
            icon: Icon(
              _isRecording ? Icons.stop_circle_rounded : Icons.mic_rounded,
              size: 32,
            ),
            label: Text(
              _isRecording
                  ? 'Listening (${_recordingSeconds}s)... Speak Now (Tap to Stop)'
                  : (_hasRecordedClip
                      ? 'Speak Again / Add More Voice ($preferredLang)'
                      : 'Tap to Speak Voice Request ($preferredLang)'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        if (_isRecording) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.graphic_eq_rounded,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Microphone active ($preferredLang) — speak clearly into your phone. Your spoken words appear live below:',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_speechNotice != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              _speechNotice!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],

        if (_textController.text.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final msg = _textController.text.trim();
                    if (msg.isNotEmpty) {
                      _voiceService.speak(text: msg, language: preferredLang);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(
                    'Hear Your Recorded Voice ($preferredLang)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Clear Recorded Text',
                onPressed: () {
                  setState(() {
                    _textController.clear();
                    _hasRecordedClip = false;
                  });
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),

        // 2. Live Spoken Words Transcript / Manual Text Box
        TextField(
          controller: _textController,
          maxLines: 4,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: 'What You Spoke / Service Request Details',
            hintText:
                'Tap the button above and speak into your microphone (or type here)...',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 10),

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
          height: 56,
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
                      apartmentId: apartmentId,
                      apartmentName: apartmentName,
                      blockName: blockName,
                      doorNumber: doorNumber,
                      houseId: houseId,
                      ownerId: ownerId,
                      ownerName: ownerName,
                      preferredLanguage: preferredLang,
                    ),
            icon: const Icon(Icons.send_rounded),
            label: Text(
              _submitting
                  ? 'Saving Request to Database...'
                  : 'Submit Request to Baiya',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// TAB 1: Listing of Owner's Requested Services from Database + Cancel Option if Not Started
  Widget _buildMyRequestsTab(
    List<WorkOrderModel> myOrders,
    String preferredLang,
  ) {
    final filtered = myOrders.where((o) {
      if (_requestFilter == 'not_started') return o.status == 'new';
      if (_requestFilter == 'active') {
        return o.status == 'in_progress' || o.status == 'paused';
      }
      if (_requestFilter == 'completed') return o.status == 'completed';
      return true;
    }).toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('all', 'All (${myOrders.length})'),
                const SizedBox(width: 8),
                _filterChip(
                  'not_started',
                  'Not Started (${myOrders.where((o) => o.status == 'new').length})',
                ),
                const SizedBox(width: 8),
                _filterChip(
                  'active',
                  'In Progress (${myOrders.where((o) => o.status == 'in_progress' || o.status == 'paused').length})',
                ),
                const SizedBox(width: 8),
                _filterChip(
                  'completed',
                  'Completed (${myOrders.where((o) => o.status == 'completed').length})',
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No service requests submitted yet.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final order = filtered[idx];
                    final color = _orderStatusColor(order);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: color, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${order.requestId} · ${order.createdAt}',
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
                          const SizedBox(height: 10),
                          Text(
                            order.originalText,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Baiya Service Charge: ₹${order.finalPay ?? order.estimatedPay} + Platform Fee: ₹${order.platformFee}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                          if (order.assignedBaiyaName != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Assigned Baiya: ${order.assignedBaiyaName}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  _voiceService.speak(
                                    text: order.originalText,
                                    language: preferredLang,
                                  );
                                },
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  size: 18,
                                ),
                                label: const Text('Hear Request'),
                              ),
                              const SizedBox(width: 10),
                              if (order.canOwnerCancel)
                                Expanded(
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC2626),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () =>
                                        _confirmCancelRequest(order),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Cancel Request',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                )
                              else if (order.status == 'in_progress' ||
                                  order.status == 'paused')
                                const Expanded(
                                  child: Text(
                                    'Work started — cannot cancel',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontStyle: FontStyle.italic,
                                      color: Color(0xFF64748B),
                                    ),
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
      ],
    );
  }

  Widget _filterChip(String key, String label) {
    final selected = _requestFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: selected ? Colors.white : const Color(0xFF334155),
        ),
      ),
      selected: selected,
      selectedColor: const Color(0xFF0F172A),
      onSelected: (_) => setState(() => _requestFilter = key),
    );
  }

  /// TAB 2: Monthly Bill Summary from Database
  Widget _buildMonthlyBillsTab(
    List<WorkOrderModel> myOrders,
    String apartmentName,
    String blockName,
    String doorNumber,
    String ownerName,
    String preferredLang,
  ) {
    final completed = myOrders.where((o) => o.status == 'completed').toList();
    final baiyaTotal = completed.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );
    final platformTotal = completed.length * 5;
    final grandTotal = baiyaTotal + platformTotal;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$apartmentName · $blockName · Door [$doorNumber]',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Resident: $ownerName · Completed Jobs: ${completed.length}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Baiya Service Payments:'),
                  Text(
                    '₹$baiyaTotal',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Platform Service Fees (₹5/job):'),
                  Text(
                    '₹$platformTotal',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Monthly Payable:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '₹$grandTotal',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
