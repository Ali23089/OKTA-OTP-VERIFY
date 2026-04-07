import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sms_reader/sms_reader.dart';
import '../models/sms_message.dart';

class SmsService {
  static const _eventChannel = EventChannel(
    'com.example.sms_reader_app/sms_listener',
  );

  Future<bool> checkPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<List<SmsMessage>> getAllMessages() async {
    try {
      final messages = await SmsReader.getInboxSms();
      return messages.map((msg) => SmsMessage.fromDynamic(msg)).toList();
    } catch (e) {
      throw Exception('Error reading SMS: $e');
    }
  }

  Stream<SmsMessage> get incomingSmsStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      final map = Map<String, dynamic>.from(event as Map);
      return SmsMessage(
        address: map['address'] ?? 'Unknown',
        body: map['body'] ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(
          int.tryParse(map['date']?.toString() ?? '0') ?? 0,
        ).toIso8601String(),
      );
    });
  }
}
