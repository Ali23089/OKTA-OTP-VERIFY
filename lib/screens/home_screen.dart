import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/sms_message.dart';
import '../services/sms_service.dart';
import '../services/api_service.dart';
import '../widgets/message_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/typing_indicator.dart';
import '../utils/date_formatter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SmsService _smsService = SmsService();
  final ApiService _apiService = ApiService();

  SmsMessage? _latestMessage;
  bool _isLoading = false;
  bool _hasPermission = false;
  bool _isListening = false;
  bool _isTyping = false;
  StreamSubscription<SmsMessage>? _smsSubscription;
  Timer? _periodicTimer;

  // Real-time se aaya hua latest message track karo
  SmsMessage? _lastRealTimeMessage;
  DateTime? _lastRealTimeReceivedAt;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _smsSubscription?.cancel();
    _periodicTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    final hasPermission = await _smsService.checkPermission();
    setState(() => _hasPermission = hasPermission);

    if (!_hasPermission) {
      _requestPermissions();
    } else {
      await _loadLatestMessage();
      _startListening();
      _startPeriodicTimer();
    }
  }

  Future<void> _requestPermissions() async {
    final granted = await _smsService.requestPermission();
    setState(() => _hasPermission = granted);

    if (_hasPermission) {
      await _loadLatestMessage();
      _startListening();
      _startPeriodicTimer();
    } else {
      _showSnackBar('SMS permission is required', Colors.red);
    }
  }

  /// sms_reader ka date field milliseconds-since-epoch string hota hai
  /// DateTime.parse() se parse nahi hoga — int.tryParse use karo
  int _parseDateMillis(String date) {
    return int.tryParse(date) ?? 0;
  }

  SmsMessage _getLatestFromList(List<SmsMessage> messages) {
    messages.sort((a, b) => _parseDateMillis(b.date).compareTo(_parseDateMillis(a.date)));
    return messages.first;
  }

  Future<void> _loadLatestMessage() async {
    setState(() => _isLoading = true);
    try {
      final messages = await _smsService.getAllMessages();
      if (messages.isNotEmpty) {
        final latest = _getLatestFromList(messages);
        if (kDebugMode) print('[LOAD] Latest msg from: ${latest.address} | date: ${latest.date}');
        setState(() => _latestMessage = latest);
      }
    } catch (e) {
      _showSnackBar('Error reading SMS: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Har 1 minute mein latest message fetch karke API hit karo
  void _startPeriodicTimer() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(minutes: 1), (_) async {
      if (!mounted) return;
      if (kDebugMode) print('[TIMER] 1 min tick - fetching latest & sending to API');

      try {
        final messages = await _smsService.getAllMessages();
        if (messages.isEmpty) return;

        final inboxLatest = _getLatestFromList(messages);
        final inboxMillis = _parseDateMillis(inboxLatest.date);

        // Agar real-time wala message inbox ke latest se newer hai, woh bhejo
        SmsMessage toSend;
        if (_lastRealTimeMessage != null && _lastRealTimeReceivedAt != null) {
          final inboxTime = DateTime.fromMillisecondsSinceEpoch(inboxMillis);
          if (_lastRealTimeReceivedAt!.isAfter(inboxTime)) {
            toSend = _lastRealTimeMessage!;
            if (kDebugMode) print('[TIMER] Using real-time msg (newer): ${toSend.address} | ${toSend.body}');
          } else {
            toSend = inboxLatest;
            if (kDebugMode) print('[TIMER] Using inbox latest: ${toSend.address} | ${toSend.body}');
          }
        } else {
          toSend = inboxLatest;
          if (kDebugMode) print('[TIMER] Using inbox latest: ${toSend.address} | date: ${toSend.date} | body: ${toSend.body}');
        }

        // Update UI with latest message
        if (mounted) setState(() => _latestMessage = toSend);

        // Send to API
        await _sendToApi(toSend.body);
      } catch (e) {
        if (kDebugMode) print('[TIMER] Error: $e');
      }
    });
  }

  void _startListening() {
    if (_isListening) return;

    _smsSubscription = _smsService.incomingSmsStream.listen(
      (SmsMessage newMsg) async {
        // Real-time message aaya — track karo exact time ke saath
        _lastRealTimeMessage = newMsg;
        _lastRealTimeReceivedAt = DateTime.now();

        if (kDebugMode) print('[LIVE] New SMS from: ${newMsg.address} | body: ${newMsg.body}');

        // New SMS aaya - show typing indicator
        setState(() => _isTyping = true);

        // Turant API hit karo
        await _sendToApi(newMsg.body);

        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;

        setState(() {
          _isTyping = false;
          _latestMessage = newMsg;
        });
      },
      onError: (_) {},
    );

    setState(() => _isListening = true);
  }

  /// API ko wyndham aur choice dono ke liye hit karo
  Future<void> _sendToApi(String body) async {
    try {
      final wyndhamResult = await _apiService.insertOtp(body, 'wyndham');
      final choiceResult = await _apiService.insertOtp(body, 'choice');
      if (kDebugMode) {
        print('[API] W:${wyndhamResult.statusCode}(${wyndhamResult.success}) '
            'C:${choiceResult.statusCode}(${choiceResult.success})');
      }
    } catch (e) {
      if (kDebugMode) print('[API] Error: $e');
    }
  }

  void _showMessageDetails(SmsMessage message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Expanded(child: Text('Message Details')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('From', message.address, Icons.person),
              const SizedBox(height: 12),
              _buildDetailRow(
                'Date',
                DateFormatter.formatFullDate(message.date),
                Icons.calendar_today,
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'Message:',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(message.body, style: const TextStyle(fontSize: 15, height: 1.5)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            label: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('SMS Reader'),
        actions: [
          if (_isListening)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Live',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_hasPermission) {
      return EmptyState(
        icon: Icons.sms_failed,
        title: 'SMS Permission Required',
        message: 'Please grant SMS permission to read your messages',
        action: ElevatedButton.icon(
          onPressed: _requestPermissions,
          icon: const Icon(Icons.lock_open),
          label: const Text('Grant Permission'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      );
    }

    if (_latestMessage == null && !_isTyping) {
      return const EmptyState(
        icon: Icons.inbox,
        title: 'No Messages Yet',
        message: 'Waiting for incoming SMS messages...',
      );
    }

    return SingleChildScrollView(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          ),
        ),
        child: _isTyping
            ? const TypingIndicator(key: ValueKey('typing'))
            : MessageCard(
                key: ValueKey(_latestMessage!.date),
                message: _latestMessage!,
                onTap: () => _showMessageDetails(_latestMessage!),
              ),
      ),
    );
  }
}
