import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_module_config.dart';
import '../../core/services/pdf_report_service.dart';
import '../../core/services/translation_service.dart';
import '../../core/services/voice_audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/work_order_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firestore_repository.dart';

/// Module 2: House Owner Workspace with Real Tamil (`தமிழ்`) Microphone Speech-to-Text,
/// Original Voice Recording Card & Replay, and 100% Firestore Database Persistence.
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
  bool _isPlayingOriginalVoice = false;
  int _recordingSeconds = 0;
  int _lastClipDurationSeconds = 0;
  String _originalVoiceTranscript = '';
  Timer? _recordTimer;
  String? _speechNotice;
  String _textBeforeCurrentSession = '';
  bool _isUrgent = false;
  bool _submitting = false;

  String? _speakingLanguageOverride;
  String _requestFilter = 'all'; // 'all' | 'not_started' | 'active' | 'completed'
  String _selectedMonthFilter = 'ALL'; // 'ALL' or month abbreviation e.g. 'Dec'

  static const List<String> _ownerLanguages = [
    'Tamil',
    'Hindi',
    'English',
    'Telugu',
    'Kannada',
    'Malayalam',
  ];

  @override
  void dispose() {
    _recordTimer?.cancel();
    _textController.dispose();
    _voiceService.stopListening();
    _voiceService.stop();
    super.dispose();
  }

  /// Real Microphone Speech-to-Text Recording:
  /// When Owner speaks in Tamil (`ta-IN`), captures spoken words in Tamil (`தமிழ்`),
  /// automatically converts any ASCII/Tanglish recognizer output into Tamil script (`தமிழ்`),
  /// populates [_textController], and stores the Owner's Original Voice recording for playback.
  Future<void> _toggleRecording(String activeSpeakLang) async {
    _recordTimer?.cancel();

    if (_isRecording) {
      await _voiceService.stopListening();
      if (!mounted) return;
      final currentText = _textController.text.trim();
      final nativeText = await TranslationService().ensureNativeScript(
        recognizedText: currentText,
        language: activeSpeakLang,
      );
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _lastClipDurationSeconds =
            _recordingSeconds > 0 ? _recordingSeconds : _lastClipDurationSeconds;
        if (nativeText.isNotEmpty) {
          _textController.text = nativeText;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
          _originalVoiceTranscript = nativeText;
          _hasRecordedClip = true;
        }
      });
      return;
    }

    setState(() {
      _speechNotice = null;
      _textBeforeCurrentSession = _textController.text.trim();
    });

    final started = await _voiceService.startListening(
      language: activeSpeakLang,
      onResult: (recognizedWords, isFinal) async {
        if (!mounted) return;
        final cleanSpoken = recognizedWords.trim();
        if (cleanSpoken.isEmpty) return;

        // Convert to native script (e.g. Tamil தமிழ்) when speaking in Tamil/Indian language
        final nativeSpoken = await TranslationService().ensureNativeScript(
          recognizedText: cleanSpoken,
          language: activeSpeakLang,
        );
        if (!mounted) return;

        final combined = _textBeforeCurrentSession.isEmpty
            ? nativeSpoken
            : '$_textBeforeCurrentSession $nativeSpoken';

        setState(() {
          _textController.text = combined;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
          _originalVoiceTranscript = combined;
          _hasRecordedClip = true;
          if (isFinal) {
            _isRecording = false;
            _lastClipDurationSeconds = _recordingSeconds > 0
                ? _recordingSeconds
                : _lastClipDurationSeconds;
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
              'Microphone speech recognition notice ($err). Ensure Microphone permission is allowed for this app.';
        });
      },
      onListeningStopped: () {
        if (!mounted) return;
        _recordTimer?.cancel();
        setState(() {
          _isRecording = false;
          if (_recordingSeconds > 0) {
            _lastClipDurationSeconds = _recordingSeconds;
          }
          _hasRecordedClip = _textController.text.trim().isNotEmpty;
        });
      },
    );

    if (!mounted) return;

    if (!started) {
      setState(() {
        _isRecording = false;
        _speechNotice =
            'Could not access phone microphone Speech-to-Text. Please enable RECORD_AUDIO permission in App Settings.';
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

  Future<void> _playOrStopOriginalVoice(String textToPlay, String language) async {
    if (_isPlayingOriginalVoice) {
      await _voiceService.stop();
      if (mounted) {
        setState(() => _isPlayingOriginalVoice = false);
      }
      return;
    }

    setState(() => _isPlayingOriginalVoice = true);
    await _voiceService.speak(
      text: textToPlay,
      language: language,
      onComplete: () {
        if (mounted) {
          setState(() => _isPlayingOriginalVoice = false);
        }
      },
    );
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

    final rawText = _textController.text.trim();
    if (rawText.isEmpty) {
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
      // Ensure text is in native script (e.g. Tamil script தமிழ்) when language is Tamil
      final nativeText = await TranslationService().ensureNativeScript(
        recognizedText: rawText,
        language: preferredLanguage,
      );

      await ref.read(firestoreRepositoryProvider).submitHouseOwnerRequest(
            apartmentId: apartmentId,
            apartmentName: apartmentName,
            blockName: blockName,
            houseId: houseId,
            doorNumber: doorNumber,
            ownerId: ownerId,
            ownerName: ownerName,
            text: nativeText,
            originalLanguage: preferredLanguage,
            isUrgent: _isUrgent,
            hasVoiceRecording: _hasRecordedClip || nativeText.isNotEmpty,
          );
      _textController.clear();
      setState(() {
        _hasRecordedClip = false;
        _originalVoiceTranscript = '';
        _lastClipDurationSeconds = 0;
        _isRecording = false;
        _recordingSeconds = 0;
        _isUrgent = false;
        _selectedTabIndex = 1; // Switch to "My Requests" tab
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Request & original voice saved to database! Baiya can now hear it in their language or your original voice.',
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
    final activeSpeakLang =
        _speakingLanguageOverride ?? currentUser?.preferredLanguage ?? 'Tamil';

    const moduleColor = BaiyaAppTheme.ownerBrandColor; // Royal Indigo Blue (#1D4ED8)

    return Scaffold(
      backgroundColor: AppModuleConfig.softBackground(AppModuleType.owner),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: moduleColor,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const ModuleBrandIcon(
              module: AppModuleType.owner,
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedTabIndex == 0
                        ? 'Owner · Door [$doorNumber] · New Request'
                        : _selectedTabIndex == 1
                            ? 'Owner · Door [$doorNumber] · My Requests'
                            : 'Owner · Door [$doorNumber] · Expense Report',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '$ownerName · $apartmentName ($blockName · [$doorNumber])',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFDBEAFE),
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
              repo: repo,
              currentUser: currentUser,
              apartmentId: apartmentId,
              apartmentName: apartmentName,
              blockName: blockName,
              doorNumber: doorNumber,
              houseId: houseId,
              ownerId: ownerId,
              ownerName: ownerName,
              activeSpeakLang: activeSpeakLang,
            );
          } else if (_selectedTabIndex == 1) {
            return _buildMyRequestsTab(myOrders, activeSpeakLang);
          } else {
            return _buildMonthlyExpenseReportTab(
              myOrders,
              apartmentName,
              blockName,
              doorNumber,
              ownerName,
              activeSpeakLang,
            );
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
            icon: Icon(Icons.assessment_rounded),
            label: 'Report',
          ),
        ],
      ),
    );
  }

  /// TAB 0: Real Microphone Speech-to-Text (Tamil தமிழ் / Native Script) + Original Recorded Voice Card
  Widget _buildNewRequestTab({
    required BaiyaFirestoreRepository repo,
    required AppUserModel? currentUser,
    required String apartmentId,
    required String apartmentName,
    required String blockName,
    required String doorNumber,
    required String houseId,
    required String ownerId,
    required String ownerName,
    required String activeSpeakLang,
  }) {
    final currentText = _textController.text.trim();
    final hasVoiceOrText = _hasRecordedClip || currentText.isNotEmpty;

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
          '$apartmentName · $blockName · Door [$doorNumber]',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        const SizedBox(height: 14),

        // 0. Speaking Language Selector (Defaults to Owner's preferred language, e.g., Tamil தமிழ்)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.translate_rounded,
                    size: 18,
                    color: Color(0xFF0F172A),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Speaking Language: $activeSpeakLang ${activeSpeakLang == 'Tamil' ? '(தமிழ்)' : ''}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _ownerLanguages.map((lang) {
                    final selected = lang == activeSpeakLang;
                    final label = lang == 'Tamil' ? 'Tamil (தமிழ்)' : lang;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF0F172A),
                        onSelected: (_) async {
                          setState(() => _speakingLanguageOverride = lang);
                          if (currentUser != null) {
                            await repo.updateUserLanguage(currentUser.uid, lang);
                            ref.read(loggedInUserProvider.notifier).state =
                                currentUser.copyWith(preferredLanguage: lang);
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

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
            onPressed: () => _toggleRecording(activeSpeakLang),
            icon: Icon(
              _isRecording ? Icons.stop_circle_rounded : Icons.mic_rounded,
              size: 32,
            ),
            label: Text(
              _isRecording
                  ? 'Listening in $activeSpeakLang (${_recordingSeconds}s)... Tap to Stop'
                  : (_hasRecordedClip
                      ? 'Record Again / Add Voice in $activeSpeakLang'
                      : 'Tap & Speak in $activeSpeakLang ${activeSpeakLang == 'Tamil' ? '(தமிழ்)' : ''}'),
              style: const TextStyle(
                fontSize: 15.5,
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
                    'Microphone active ($activeSpeakLang) — speak in $activeSpeakLang and your words will appear in $activeSpeakLang script below:',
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

        // 2. Original Voice Recording Card (Attached & Replayable in Owner's Original Language)
        if (hasVoiceOrText) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over_rounded,
                          color: Color(0xFF16A34A),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Original Voice Attached ($activeSpeakLang)',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF166534),
                          ),
                        ),
                      ],
                    ),
                    if (_lastClipDurationSeconds > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${_lastClipDurationSeconds}s clip',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _originalVoiceTranscript.isNotEmpty
                      ? _originalVoiceTranscript
                      : currentText,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final msg = _textController.text.trim();
                          if (msg.isNotEmpty) {
                            _playOrStopOriginalVoice(msg, activeSpeakLang);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isPlayingOriginalVoice
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF166534),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: Icon(
                          _isPlayingOriginalVoice
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_fill_rounded,
                        ),
                        label: Text(
                          _isPlayingOriginalVoice
                              ? 'Stop Original Voice'
                              : 'Play Original Voice ($activeSpeakLang)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Clear Recorded Voice & Text',
                      onPressed: () {
                        _voiceService.stop();
                        setState(() {
                          _textController.clear();
                          _originalVoiceTranscript = '';
                          _hasRecordedClip = false;
                          _isPlayingOriginalVoice = false;
                          _lastClipDurationSeconds = 0;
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
            ),
          ),
        ],
        const SizedBox(height: 16),

        // 3. Spoken Words Text Box (Accepts Tamil தமிழ் and any language script)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Request Text Box ($activeSpeakLang ${activeSpeakLang == 'Tamil' ? '· தமிழ்' : ''}):',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            if (activeSpeakLang.toLowerCase() == 'tamil' &&
                currentText.isNotEmpty)
              TextButton.icon(
                onPressed: () async {
                  final converted =
                      await TranslationService().ensureNativeScript(
                    recognizedText: _textController.text.trim(),
                    language: 'Tamil',
                  );
                  if (!mounted) return;
                  setState(() {
                    _textController.text = converted;
                    _originalVoiceTranscript = converted;
                  });
                },
                icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                label: const Text(
                  'Convert to தமிழ்',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _textController,
          maxLines: 4,
          onChanged: (val) {
            setState(() {
              _originalVoiceTranscript = val.trim();
            });
          },
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: activeSpeakLang == 'Tamil'
                ? 'உங்கள் கோரிக்கை (Speak or Type in Tamil தமிழ்)'
                : 'What You Spoke / Service Request ($activeSpeakLang)',
            hintText: activeSpeakLang == 'Tamil'
                ? 'மைக்கை அழுத்தி தமிழில் பேசவும் அல்லது தட்டச்சு செய்யவும்...'
                : 'Tap the button above and speak into your microphone (or type here)...',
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
                      preferredLanguage: activeSpeakLang,
                    ),
            icon: const Icon(Icons.send_rounded),
            label: Text(
              _submitting
                  ? 'Saving Request & Voice to Database...'
                  : 'Submit Request & Original Voice to Baiya',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// TAB 1: Listing of Owner's Requested Services from Database + Replay Original Voice + Cancel Option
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
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Original Voice Language: ${order.originalLanguage}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF16A34A),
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
                                    language: order.originalLanguage,
                                  );
                                },
                                icon: const Icon(
                                  Icons.record_voice_over_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'Original Voice (${order.originalLanguage})',
                                ),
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
                                      'Cancel',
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

  String _extractMonthLabel(WorkOrderModel order) {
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

  /// TAB 2 (Report): Monthly Expense Report for House Owner from Database
  Widget _buildMonthlyExpenseReportTab(
    List<WorkOrderModel> myOrders,
    String apartmentName,
    String blockName,
    String doorNumber,
    String ownerName,
    String preferredLang,
  ) {
    final allCompleted =
        myOrders.where((o) => o.status == 'completed').toList();

    final availableMonths = <String>['ALL'];
    for (final o in allCompleted) {
      final m = _extractMonthLabel(o);
      if (!availableMonths.contains(m)) {
        availableMonths.add(m);
      }
    }
    if (!availableMonths.contains('Dec')) {
      availableMonths.add('Dec');
    }
    final activeMonthFilter = availableMonths.contains(_selectedMonthFilter)
        ? _selectedMonthFilter
        : 'ALL';

    final completed = activeMonthFilter == 'ALL'
        ? allCompleted
        : allCompleted
            .where((o) => _extractMonthLabel(o) == activeMonthFilter)
            .toList();

    final pendingOrActive = myOrders
        .where((o) =>
            o.status == 'new' ||
            o.status == 'in_progress' ||
            o.status == 'paused')
        .toList();

    final baiyaTotal = completed.fold<int>(
      0,
      (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
    );
    final platformTotal = completed.fold<int>(
      0,
      (sum, o) => sum + o.platformFee,
    );
    final grandTotal = baiyaTotal + platformTotal;

    final estimatedPendingTotal = pendingOrActive.fold<int>(
      0,
      (sum, o) => sum + o.estimatedPay + o.platformFee,
    );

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
                      'Owner Monthly Expense Report',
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
                          items: availableMonths.map((month) {
                            return DropdownMenuItem<String>(
                              value: month,
                              child: Text(
                                month == 'ALL'
                                    ? 'Month: All Months'
                                    : 'Month: $month',
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedMonthFilter = val);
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
                        final currentUser = ref.read(loggedInUserProvider);
                        final ownerKey =
                            currentUser?.uid ?? '${apartmentName}_$doorNumber';
                        final billDocId =
                            'bill_${ownerKey}_${activeMonthFilter.toLowerCase()}';
                        await repo.syncMonthlyReportToFirestore(
                          collectionName: 'owner_bills',
                          docId: billDocId,
                          payload: {
                            'id': billDocId,
                            'ownerId': currentUser?.uid ?? '',
                            'ownerName': ownerName,
                            'apartmentName': apartmentName,
                            'blockName': blockName,
                            'doorNumber': doorNumber,
                            'month': activeMonthFilter,
                            'totalJobs': completed.length,
                            'serviceCharges': baiyaTotal,
                            'platformFees': platformTotal,
                            'totalBillAmount': grandTotal,
                            'outstandingAmount': grandTotal,
                            'paymentStatus': 'pending',
                          },
                        );
                        if (!mounted) return;
                        await PdfReportService.generateAndDownloadPdf(
                          context: context,
                          fileNamePrefix:
                              'Owner_Expense_${doorNumber}_$activeMonthFilter',
                          reportTitle: 'Owner Monthly Expense Report',
                          subtitle:
                              '$apartmentName - $blockName - Door [$doorNumber] ($ownerName)',
                          filterSummary: activeMonthFilter == 'ALL'
                              ? 'All Months'
                              : 'Month: $activeMonthFilter',
                          summaryItems: [
                            PdfReportSummaryItem(
                              label: 'Completed Jobs',
                              value: '${completed.length}',
                            ),
                            PdfReportSummaryItem(
                              label: 'Service Cost',
                              value: 'Rs.$baiyaTotal',
                            ),
                            PdfReportSummaryItem(
                              label: 'Platform Fee',
                              value: 'Rs.$platformTotal',
                            ),
                            PdfReportSummaryItem(
                              label: 'Total Expense',
                              value: 'Rs.$grandTotal',
                            ),
                          ],
                          rows: completed.map((o) {
                            final serviceCharge = o.finalPay ?? o.estimatedPay;
                            final totalOrderCost =
                                serviceCharge + o.platformFee;
                            final rawDesc = o.originalText.isNotEmpty
                                ? o.originalText
                                : o.translatedText;
                            return PdfReportRow(
                              code: o.requestId,
                              partyOrDoor: o.assignedBaiyaName ?? 'Baiya Helper',
                              description:
                                  PdfReportService.limitWorkDescription(
                                rawDesc,
                                maxLength: 45,
                              ),
                              date: o.completedAt ?? o.createdAt,
                              amountText: 'Rs.$totalOrderCost',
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

        // Summary Expense Card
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
                'Owner: $ownerName · Completed Jobs: ${completed.length}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Baiya Service Charges:',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '₹$baiyaTotal',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Platform Service Fees:',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '₹$platformTotal',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              if (pendingOrActive.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'In-Progress / Pending (${pendingOrActive.length} jobs est.):',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      '₹$estimatedPendingTotal',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFD97706),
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
                    'Total Monthly Expense:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '₹$grandTotal',
                    style: const TextStyle(
                      fontSize: 22,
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

        // Itemized Expense Statement List (with 45-char description limit)
        const Text(
          'Itemized Expense Statement (Work description max 45 chars)',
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
              'No completed service expenses for the selected period yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
            ),
          )
        else
          ...completed.map((order) {
            final serviceCharge = order.finalPay ?? order.estimatedPay;
            final totalOrderCost = serviceCharge + order.platformFee;
            final limitedDescription = PdfReportService.limitWorkDescription(
              order.originalText,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${order.requestId} · ${order.completedAt ?? order.createdAt}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        '₹$totalOrderCost',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    limitedDescription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Baiya (${order.assignedBaiyaName ?? 'Helper'}): ₹$serviceCharge · Fee: ₹${order.platformFee}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const Text(
                        'COMPLETED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
