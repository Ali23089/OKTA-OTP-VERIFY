import 'dart:developer' as dev;

class OtpExtractor {
  // Matches 4 to 8 digit OTPs commonly found in SMS
  static final _otpRegex = RegExp(r'\b(\d{4,8})\b');

  static String? extract(String smsBody) {
    dev.log('SMS Body: $smsBody', name: 'OTP');
    final match = _otpRegex.firstMatch(smsBody);
    final otp = match?.group(1);

    if (otp != null) {
      dev.log('✅ OTP extracted: $otp', name: 'OTP');
    } else {
      dev.log('⚠️ No OTP found in message', name: 'OTP');
    }

    return otp;
  }
}
