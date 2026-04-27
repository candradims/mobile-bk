import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/api_config.dart';
import 'notification_service.dart';

/// Service that periodically polls for new unread chat messages
/// and shows notifications + updates badge count.
class ChatPollingService extends ChangeNotifier {
  static final ChatPollingService _instance = ChatPollingService._internal();
  factory ChatPollingService() => _instance;
  ChatPollingService._internal();

  Timer? _pollingTimer;
  bool _isPolling = false;
  bool _isActive = false;

  // Track previous unread state to detect new messages
  Map<int, int> _previousUnreadCounts = {}; // senderId -> count
  Map<int, String?> _senderProfiles = {}; // senderId -> profile URL

  int _totalUnreadCount = 0;
  int get totalUnreadCount => _totalUnreadCount;

  // Track previous total to avoid calling _updateBadge every poll cycle
  int _previousTotalUnread = -1;

  // Currently open chat partner ID (skip notification for this partner)
  int? _activeChatPartnerId;

  final NotificationService _notificationService = NotificationService();

  /// Start polling with interval (default 5 seconds)
  void startPolling({Duration interval = const Duration(seconds: 5)}) {
    if (_isActive) return;
    _isActive = true;

    // Fetch immediately on start
    _pollForNewMessages();

    // Set up periodic polling
    _pollingTimer = Timer.periodic(interval, (_) {
      _pollForNewMessages();
    });

    debugPrint(
      'ChatPollingService: Started polling every ${interval.inSeconds}s',
    );
  }

  /// Stop polling
  void stopPolling() {
    _isActive = false;
    _pollingTimer?.cancel();
    _pollingTimer = null;
    debugPrint('ChatPollingService: Stopped polling');
  }

  /// Set the currently active chat partner (to suppress notifications)
  void setActiveChatPartner(int? partnerId) {
    _activeChatPartnerId = partnerId;
  }

  /// Reset unread tracking (e.g., on logout)
  void reset() {
    stopPolling();
    _previousUnreadCounts.clear();
    _senderProfiles.clear();
    _totalUnreadCount = 0;
    _previousTotalUnread = -1;
    _activeChatPartnerId = null;
    _updateBadge(0);
    notifyListeners();
  }

  /// Force refresh (called when entering webchat screen)
  Future<void> forceRefresh() async {
    await _pollForNewMessages();
  }

  Future<void> _pollForNewMessages() async {
    if (_isPolling) return;
    _isPolling = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      if (token.isEmpty) {
        _isPolling = false;
        return;
      }

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Fetch unread messages
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/web-chat/unread'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final unreadData = json.decode(response.body);
        if (unreadData['success'] == true) {
          final List<dynamic> data = unreadData['data'] ?? [];

          // Group unread messages by sender - collect ALL messages per sender
          final Map<int, int> currentUnreadCounts = {};
          final Map<int, String> currentSenderNames = {};
          final Map<int, String?> currentSenderProfiles = {};
          // Store all messages per sender in chronological order (oldest first)
          final Map<int, List<Map<String, dynamic>>> messagesPerSender = {};

          for (var msg in data) {
            final senderId = msg['pengirim_id'] as int;
            final senderName = msg['pengirim']?['nama'] ?? 'Unknown';
            final senderProfile = msg['pengirim']?['profile'] as String?;

            currentUnreadCounts[senderId] =
                (currentUnreadCounts[senderId] ?? 0) + 1;
            currentSenderNames[senderId] = senderName;
            currentSenderProfiles[senderId] = senderProfile;

            messagesPerSender.putIfAbsent(senderId, () => []);
            messagesPerSender[senderId]!.add(msg);
          }

          // API returns newest first, reverse to get oldest first
          for (var entry in messagesPerSender.entries) {
            entry.value.reversed.toList();
          }
          // Actually reverse in place
          for (var key in messagesPerSender.keys) {
            messagesPerSender[key] = messagesPerSender[key]!.reversed.toList();
          }

          // Calculate total unread count
          final int newTotalUnread = currentUnreadCounts.values.fold(
            0,
            (sum, count) => sum + count,
          );

          // Detect NEW messages and show notifications
          for (var entry in currentUnreadCounts.entries) {
            final senderId = entry.key;
            final currentCount = entry.value;
            final previousCount = _previousUnreadCounts[senderId] ?? 0;

            // Skip notification for active chat partner
            if (senderId == _activeChatPartnerId) continue;

            // Show notification if there are new messages from this sender
            if (currentCount > previousCount) {
              final senderName = currentSenderNames[senderId] ?? 'Unknown';
              final senderProfile = currentSenderProfiles[senderId];
              final messages = messagesPerSender[senderId] ?? [];

              // Build sender profile URL
              String? senderProfileUrl;
              if (senderProfile != null && senderProfile.isNotEmpty) {
                senderProfileUrl =
                    senderProfile.startsWith('http')
                        ? ApiConfig.fixUrl(senderProfile)
                        : '${ApiConfig.baseUrl}/uploads/profile/$senderProfile';
              }

              // Notify each NEW message (skip previously notified ones)
              // messages are in chronological order (oldest first)
              // the new messages are at the end: from index [previousCount] onward
              final newMessages = messages.sublist(
                previousCount < messages.length ? previousCount : 0,
              );

              for (var msg in newMessages) {
                final message = msg['pesan'] ?? '';
                final mediaType = msg['media_type'] as String?;
                final mediaNameVal = msg['media_name'] as String?;
                final mediaServerName = msg['media_server_name'] as String?;

                // Build media URL if media exists
                String? mediaUrl;
                if (mediaServerName != null && mediaServerName.isNotEmpty) {
                  mediaUrl =
                      '${ApiConfig.baseUrl}/uploads/chat/$mediaServerName';
                }

                _notificationService.showChatNotification(
                  senderId: senderId,
                  senderName: senderName,
                  message: message,
                  badgeCount: newTotalUnread,
                  mediaType: mediaType,
                  mediaServerName: mediaServerName,
                  mediaName: mediaNameVal,
                  mediaUrl: mediaUrl,
                  senderProfileUrl: senderProfileUrl,
                );
              }
            }
          }

          // Update tracked state
          _previousUnreadCounts = currentUnreadCounts;
          _senderProfiles = currentSenderProfiles;
          _totalUnreadCount = newTotalUnread;

          // Only update badge when the count actually changes
          if (newTotalUnread != _previousTotalUnread) {
            _updateBadge(newTotalUnread);
            _previousTotalUnread = newTotalUnread;
          }

          // Notify listeners (sidebar badge, webchat screens, etc.)
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('ChatPollingService: Error polling - $e');
    } finally {
      _isPolling = false;
    }
  }

  void _updateBadge(int count) {
    if (count == 0) {
      // Clear all notifications and badge when no unread messages
      _notificationService.clearAllNotifications();
      _notificationService.updateAppBadge(0);
    } else {
      // Update the group summary notification (silent, for badge count)
      _notificationService.showBadgeSummary(count);
      // Update native app icon badge via MethodChannel
      _notificationService.updateAppBadge(count);
    }
    debugPrint('ChatPollingService: Unread badge count = $count');
  }
}
