import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tz;

// Conditional import for platform-specific code
import 'notification_service_stub.dart'
    if (dart.library.io) 'notification_service_io.dart'
    if (dart.library.html) 'notification_service_web.dart'
    as platform;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  // Channel IDs
  static const String _chatChannelId = 'webchat_channel';
  static const String _chatChannelName = 'Web Chat';
  static const String _chatChannelDescription =
      'Notifikasi pesan chat dari aplikasi BK';

  // Stored messages for grouping
  final Map<int, List<Message>> _messageGroups = {};

  // Cached logo path for notification large icon
  String? _cachedLogoPath;

  // MethodChannel for native badge support
  static const MethodChannel _badgeChannel = MethodChannel(
    'com.example.mobile_bk/badge',
  );

  // Track last badge count to avoid redundant summary notifications
  int _lastBadgeSummaryCount = -1;

  // Cached sender avatar paths
  final Map<int, String> _cachedAvatarPaths = {};

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Web platform - request web notification permission
    if (kIsWeb) {
      await platform.requestWebNotificationPermission();
      _isInitialized = true;
      debugPrint('NotificationService: Web platform initialized');
      return;
    }

    // Initialize timezone
    tz.initializeTimeZones();

    // Android initialization settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    // Combined initialization settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize the plugin
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create Android notification channel
    await _createNotificationChannel();

    // Request permissions
    await _requestIOSPermissions();
    await _requestAndroidPermissions();

    // Pre-cache the logo
    await _getLogoPath();

    _isInitialized = true;
    debugPrint('NotificationService initialized');
  }

  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _chatChannelId,
      _chatChannelName,
      description: _chatChannelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> _requestIOSPermissions() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> _requestAndroidPermissions() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
  }

  /// Copy logo_bk from assets to temp directory and return the file path.
  /// Ensures the file is fully written and verified before returning.
  Future<String?> _getLogoPath() async {
    if (_cachedLogoPath != null) {
      final file = File(_cachedLogoPath!);
      if (await file.exists()) return _cachedLogoPath;
    }

    try {
      final ByteData data = await rootBundle.load('assets/images/logo_bk.jpeg');
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/logo_bk_notif.jpeg');
      await file.writeAsBytes(
        data.buffer.asUint8List(),
        flush: true,
      );
      // Verify the file was written successfully
      if (await file.exists() && await file.length() > 0) {
        _cachedLogoPath = file.path;
        debugPrint('NotificationService: Logo cached at $_cachedLogoPath');
        return _cachedLogoPath;
      }
      debugPrint('NotificationService: Logo file write verification failed');
      return null;
    } catch (e) {
      debugPrint('NotificationService: Error loading logo - $e');
      return null;
    }
  }

  /// Download sender's profile picture and cache it
  Future<String?> _downloadAvatar(String profileUrl, int senderId) async {
    if (_cachedAvatarPaths.containsKey(senderId)) {
      final file = File(_cachedAvatarPaths[senderId]!);
      if (await file.exists()) return _cachedAvatarPaths[senderId];
    }

    try {
      final response = await http
          .get(Uri.parse(profileUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/avatar_$senderId.png');
        await file.writeAsBytes(response.bodyBytes);
        _cachedAvatarPaths[senderId] = file.path;
        return file.path;
      }
    } catch (e) {
      debugPrint('NotificationService: Error downloading avatar - $e');
    }
    return null;
  }

  /// Generate an initials bitmap icon for users without profile pictures
  Future<BitmapFilePathAndroidIcon?> _generateInitialsIcon(
    String name,
    int senderId,
  ) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/initials_$senderId.png');
      if (await file.exists()) {
        return BitmapFilePathAndroidIcon(file.path);
      }

      final parts = name.trim().split(RegExp(r'\s+'));
      String initials;
      if (parts.length >= 2) {
        initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
        initials = parts[0][0].toUpperCase();
      } else {
        initials = '?';
      }

      const int size = 128;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);

      final bgPaint =
          ui.Paint()
            ..color = const ui.Color(0xFF1a237e)
            ..style = ui.PaintingStyle.fill;
      canvas.drawCircle(const ui.Offset(size / 2, size / 2), size / 2, bgPaint);

      final paragraphBuilder =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(
                textAlign: ui.TextAlign.center,
                fontSize: size * 0.4,
                fontWeight: ui.FontWeight.bold,
              ),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
            ..addText(initials);

      final paragraph = paragraphBuilder.build();
      paragraph.layout(ui.ParagraphConstraints(width: size.toDouble()));

      final textY = (size - paragraph.height) / 2;
      canvas.drawParagraph(paragraph, ui.Offset(0, textY));

      final picture = recorder.endRecording();
      final image = await picture.toImage(size, size);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        await file.writeAsBytes(byteData.buffer.asUint8List());
        return BitmapFilePathAndroidIcon(file.path);
      }
    } catch (e) {
      debugPrint('NotificationService: Error generating initials icon - $e');
    }
    return null;
  }

  /// Show a messaging style notification (grouped chat messages)
  Future<void> showChatNotification({
    required int senderId,
    required String senderName,
    required String message,
    String? senderProfileUrl,
    DateTime? timestamp,
    int badgeCount = 0,
    String? mediaType,
    String? mediaServerName,
    String? mediaName,
    String? mediaUrl,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    // Determine display message based on media type
    String displayMessage = message;
    if (mediaType != null && mediaType.isNotEmpty) {
      if (mediaType.startsWith('image/')) {
        displayMessage = message.isNotEmpty ? '📷 $message' : '📷 Gambar';
      } else if (mediaType.startsWith('application/pdf') ||
          mediaType.startsWith('application/')) {
        displayMessage =
            message.isNotEmpty ? '📎 $message' : '📎 ${mediaName ?? "Dokumen"}';
      } else {
        displayMessage =
            message.isNotEmpty ? '📎 $message' : '📎 ${mediaName ?? "File"}';
      }
    }

    // Use web notifications on web platform
    if (kIsWeb) {
      await platform.showWebNotification(
        title: senderName,
        body: displayMessage,
        tag: 'chat_$senderId',
      );
      return;
    }

    final DateTime messageTime = timestamp ?? DateTime.now();

    // Prepare sender avatar icon for Person
    BitmapFilePathAndroidIcon? personIcon;
    if (senderProfileUrl != null && senderProfileUrl.isNotEmpty) {
      final avatarPath = await _downloadAvatar(senderProfileUrl, senderId);
      if (avatarPath != null) {
        personIcon = BitmapFilePathAndroidIcon(avatarPath);
      }
    }
    // If no profile pic, generate initials icon
    personIcon ??= await _generateInitialsIcon(senderName, senderId);

    final person = Person(
      name: senderName,
      key: senderId.toString(),
      icon: personIcon,
    );

    // Add message to group
    _messageGroups.putIfAbsent(senderId, () => []);
    _messageGroups[senderId]!.add(Message(displayMessage, messageTime, person));
    if (_messageGroups[senderId]!.length > 5) {
      _messageGroups[senderId]!.removeAt(0);
    }

    // Try to download image for BigPictureStyleInformation
    String? bigPicturePath;
    if (mediaType != null &&
        mediaType.startsWith('image/') &&
        mediaUrl != null) {
      bigPicturePath = await _downloadImage(mediaUrl, senderId);
    }

    // Prepare logo as large icon - use pre-cached path for reliability
    // If not yet cached, cache it now and verify before proceeding
    if (_cachedLogoPath == null) {
      await _getLogoPath();
    }
    final String? logoPath = _cachedLogoPath;

    // Choose notification style.
    // IMPORTANT: MessagingStyleInformation overrides largeIcon in heads-up popup
    // (Android uses Person icons instead), so we use InboxStyleInformation which
    // reliably displays largeIcon in BOTH heads-up popup and notification panel.
    final int messageCount = _messageGroups[senderId]?.length ?? 0;
    StyleInformation styleInformation;
    if (bigPicturePath != null && messageCount <= 1) {
      styleInformation = BigPictureStyleInformation(
        FilePathAndroidBitmap(bigPicturePath),
        contentTitle: senderName,
        summaryText: displayMessage,
        hideExpandedLargeIcon: false,
        largeIcon: logoPath != null ? FilePathAndroidBitmap(logoPath) : null,
      );
    } else {
      // Build inbox lines from accumulated messages
      final lines = _messageGroups[senderId]!
          .map((m) => '$senderName: ${m.text}')
          .toList()
          .cast<String>();

      styleInformation = InboxStyleInformation(
        lines,
        contentTitle: senderName,
        summaryText: messageCount > 1 ? '$messageCount pesan baru' : null,
      );
    }

    // Android notification details with logo as large icon
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _chatChannelId,
          _chatChannelName,
          channelDescription: _chatChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: styleInformation,
          category: AndroidNotificationCategory.message,
          groupKey: 'com.example.mobile_bk.CHAT_MESSAGES',
          setAsGroupSummary: false,
          autoCancel: true,
          playSound: true,
          enableVibration: true,
          color: const Color(0xFF1a237e),
          number: badgeCount > 0 ? badgeCount : null,
          largeIcon: logoPath != null ? FilePathAndroidBitmap(logoPath) : null,
        );

    // iOS notification details
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      threadIdentifier: 'webchat',
    );

    // Combined notification details
    final NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Show notification
    await _notifications.show(
      senderId,
      senderName,
      displayMessage,
      notificationDetails,
      payload: 'chat_$senderId',
    );
  }

  /// Download image from URL and save to temp file for notification
  Future<String?> _downloadImage(String imageUrl, int senderId) async {
    try {
      final response = await http
          .get(Uri.parse(imageUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/notif_img_$senderId.jpg');
        await file.writeAsBytes(response.bodyBytes);
        return file.path;
      }
    } catch (e) {
      debugPrint('NotificationService: Error downloading image - $e');
    }
    return null;
  }

  /// Show a simple notification
  Future<void> showSimpleNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (kIsWeb) {
      await platform.showWebNotification(
        title: title,
        body: body,
        tag: payload,
      );
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _chatChannelId,
          _chatChannelName,
          channelDescription: _chatChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          autoCancel: true,
          playSound: true,
          enableVibration: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  /// Show/update group summary notification that controls the app icon badge count.
  /// This is a SILENT summary that only provides the group header and badge number.
  /// It will NOT re-trigger if the count hasn't changed.
  Future<void> showBadgeSummary(int badgeCount) async {
    if (!_isInitialized) {
      await initialize();
    }
    if (kIsWeb || badgeCount <= 0) return;

    // Don't re-show if the badge count hasn't changed
    if (badgeCount == _lastBadgeSummaryCount) return;
    _lastBadgeSummaryCount = badgeCount;

    final String? logoPath = await _getLogoPath();

    final AndroidNotificationDetails summaryDetails =
        AndroidNotificationDetails(
          _chatChannelId,
          _chatChannelName,
          channelDescription: _chatChannelDescription,
          importance: Importance.min,
          priority: Priority.min,
          groupKey: 'com.example.mobile_bk.CHAT_MESSAGES',
          setAsGroupSummary: true,
          autoCancel: true,
          onlyAlertOnce: true,
          playSound: false,
          enableVibration: false,
          number: badgeCount,
          color: const Color(0xFF1a237e),
          largeIcon: logoPath != null ? FilePathAndroidBitmap(logoPath) : null,
          styleInformation: InboxStyleInformation(
            [],
            contentTitle: '$badgeCount pesan belum dibaca',
            summaryText: 'SIBK',
          ),
        );

    await _notifications.show(
      0,
      null,
      null,
      NotificationDetails(android: summaryDetails),
    );
  }

  /// Update the native app icon badge count via MethodChannel
  Future<void> updateAppBadge(int count) async {
    if (kIsWeb) return;
    try {
      if (count > 0) {
        await _badgeChannel.invokeMethod('updateBadge', {'count': count});
      } else {
        await _badgeChannel.invokeMethod('removeBadge');
      }
    } catch (e) {
      debugPrint('NotificationService: Badge update failed - $e');
    }
  }

  /// Clear notifications for a specific chat
  Future<void> clearChatNotifications(int senderId) async {
    _messageGroups.remove(senderId);
    if (kIsWeb) return;
    await _notifications.cancel(senderId);
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    _messageGroups.clear();
    _lastBadgeSummaryCount = -1;
    if (kIsWeb) return;
    await _notifications.cancelAll();
  }

  /// Get pending notifications count
  Future<int> getPendingNotificationsCount() async {
    if (kIsWeb) return 0;
    final List<PendingNotificationRequest> pendingNotifications =
        await _notifications.pendingNotificationRequests();
    return pendingNotifications.length;
  }
}
