class SmsMessage {
  final String address;
  final String body;
  final String date;

  SmsMessage({
    required this.address,
    required this.body,
    required this.date,
  });

  factory SmsMessage.fromDynamic(dynamic message) {
    return SmsMessage(
      address: message.address?.toString() ?? 'Unknown',
      body: message.body?.toString() ?? '',
      date: message.date?.toString() ?? '',
    );
  }
}
