import 'package:flutter/services.dart';

class PlatformService {
  final MethodChannel channel;

  /// Called when the Android side detects a captcha.
  VoidCallback? onCaptchaDetected;

  PlatformService({required this.channel}) {
    channel.setMethodCallHandler(_handleMethodCall);
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onCaptchaDetected') {
      onCaptchaDetected?.call();
    }
    return null;
  }

  /// Start screen capture. Returns true on success.
  Future<bool> startCapture() async {
    final result = await channel.invokeMethod<bool>('startCapture');
    return result ?? false;
  }

  /// Stop screen capture.
  Future<void> stopCapture() async {
    await channel.invokeMethod<void>('stopCapture');
  }

  /// Set alarm mode: "sound", "vibrate", or "both".
  Future<void> setAlarmMode(String mode) async {
    await channel.invokeMethod<void>('setAlarmMode', {'mode': mode});
  }
}
