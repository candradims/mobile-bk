// IO platform implementation (Android/iOS)
bool get isWebPlatform => false;

Future<void> requestWebNotificationPermission() async {}

Future<void> showWebNotification({
  required String title,
  required String body,
  String? icon,
  String? tag,
}) async {}
