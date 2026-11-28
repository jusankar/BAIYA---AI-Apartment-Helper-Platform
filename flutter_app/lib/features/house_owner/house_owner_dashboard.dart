import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 2 (Section 6): Elderly-Friendly House Owner Dashboard
/// Zero service category selection, large Record Request, Type Request & My Requests buttons.
class HouseOwnerDashboard extends ConsumerStatefulWidget {
  final String apartmentId;
  final String apartmentName;
  final String houseId;
  final String doorNumber;
  final String ownerId;
  final String ownerName;

  const HouseOwnerDashboard({
    super.key,
    this.apartmentId = 'apt_green_valley',
    this.apartmentName = 'Green Valley Apartments',
    this.houseId = 'house_gv_G2',
    this.doorNumber = 'G2',
    this.ownerId = 'user_owner_g2',
    this.ownerName = 'Lakshmi Narayanan',
  });

  @override
  ConsumerState<HouseOwnerDashboard> createState() =>
      _HouseOwnerDashboardState();
}

class _HouseOwnerDashboardState extends ConsumerState<HouseOwnerDashboard> {
  final _textController = TextEditingController();
  bool _isRecording = false;
  bool _submitting = false;

  Future<void> _submitTextRequest() async {
    if (_textController.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(firestoreRepositoryProvider).submitHouseOwnerRequest(
            apartmentId: widget.apartmentId,
            houseId: widget.houseId,
            doorNumber: widget.doorNumber,
            ownerId: widget.ownerId,
            ownerName: widget.ownerName,
            text: _textController.text.trim(),
          );
      _textController.clear();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.apartmentName} · Door [${widget.doorNumber}]'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome, ${widget.ownerName}',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Simply speak or type what help you need in your own language.',
            style: TextStyle(fontSize: 16, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 24),

          // 1. Large Record Request Button (Section 6.2 & 6.3)
          SizedBox(
            height: 92,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isRecording ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                setState(() => _isRecording = !_isRecording);
              },
              icon: Icon(_isRecording ? Icons.stop_circle : Icons.mic, size: 34),
              label: Text(
                _isRecording ? 'Stop Voice Recording' : 'Record Voice Request',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 2. Type Request Box (Section 6.4)
          TextField(
            controller: _textController,
            maxLines: 3,
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              labelText: 'Or Type Your Request Here',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submitTextRequest,
              icon: const Icon(Icons.send),
              label: Text(
                _submitting ? 'Submitting to Baiya...' : 'Submit Request',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
