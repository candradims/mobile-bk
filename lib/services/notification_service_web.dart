// Web platform implementation using Browser Notifications API
@JS()
library;

import 'dart:js_interop';
import 'package:flutter/foundation.dart';

bool get isWebPlatform => true;

@JS('Notification.permission')
external String get _notificationPermission;

@JS('Notification.requestPermission')
external JSPromise<JSString> _requestPermission();

@JS('Notification')
extension type JSNotification._(JSObject _) implements JSObject {
  external factory JSNotification(String title, [JSNotificationOptions? options]);
}

extension type JSNotificationOptions._(JSObject _) implements JSObject {
  external factory JSNotificationOptions({
    String? body,
    String? icon,
    String? tag,
  });
}

Future<void> requestWebNotificationPermission() async {
  try {
    final permission = (await _requestPermission().toDart).toDart;
    if (permission == 'granted') {
      debugPrint('Web notification permission granted');
    } else {
      debugPrint('Web notification permission denied');
    }
  } catch (e) {
    debugPrint('Error requesting web notification permission: $e');
  }
}

Future<void> showWebNotification({
  required String title,
  required String body,
  String? icon,
  String? tag,
}) async {
  try {
    // Check permission
    if (_notificationPermission != 'granted') {
      await requestWebNotificationPermission();
      if (_notificationPermission != 'granted') {
        return;
      }
    }

    // Show notification
    final options = JSNotificationOptions(
      body: body,
      icon: icon ?? '/icons/Icon-192.png',
      tag: tag,
    );
    JSNotification(title, options);
  } catch (e) {
    debugPrint('Error showing web notification: $e');
  }
}
