import 'dart:async';
import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../utils/app_colors.dart';
import '../../../services/chat_polling_service.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> admin;
  final VoidCallback? onMessageSent;

  const ChatScreen({super.key, required this.admin, this.onMessageSent});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploading = false;

  Uint8List? _selectedFileBytes;
  String? _selectedFileName;
  String? _selectedFileType;

  // Emoji picker configuration will be set in widget

  bool _showEmojiPicker = false;
  Timer? _pollTimer;
  final ChatPollingService _pollingService = ChatPollingService();

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    // Tell polling service we're in this chat (suppress notifications for this partner)
    _pollingService.setActiveChatPartner(widget.admin['id']);
    // Poll for new messages every 3 seconds while in chat
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchMessagesSilent();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pollingService.setActiveChatPartner(null);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _fetchMessages() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);
      final currentUserId = userData['id_pengguna'];

      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/web-chat/messages/${widget.admin['id']}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final List<dynamic> messages = data['data'] ?? [];

          setState(() {
            _messages =
                messages.map((msg) {
                  return {
                    'id': msg['id_chat'],
                    'sender':
                        msg['pengirim_id'] == currentUserId ? 'siswa' : 'admin',
                    'text': msg['pesan'] ?? '',
                    'media_type': msg['media_type'],
                    'media_name': msg['media_name'],
                    'media_server_name': msg['media_server_name'],
                    'time': _formatTime(msg['created_at']),
                    'date': _formatDate(msg['created_at']),
                  };
                }).toList();
          });

          // Mark messages as read
          await http.put(
            Uri.parse(
              '${ApiConfig.baseUrl}/api/web-chat/read/${widget.admin['id']}',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          );

          _scrollToBottom();
        }
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Silent fetch for polling (no loading indicator, only scroll if new messages)
  Future<void> _fetchMessagesSilent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);
      final currentUserId = userData['id_pengguna'];

      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/web-chat/messages/${widget.admin['id']}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final List<dynamic> messages = data['data'] ?? [];
          final int previousCount = _messages.length;

          final newMessages =
              messages.map((msg) {
                return {
                  'id': msg['id_chat'],
                  'sender':
                      msg['pengirim_id'] == currentUserId ? 'siswa' : 'admin',
                  'text': msg['pesan'] ?? '',
                  'media_type': msg['media_type'],
                  'media_name': msg['media_name'],
                  'media_server_name': msg['media_server_name'],
                  'time': _formatTime(msg['created_at']),
                  'date': _formatDate(msg['created_at']),
                };
              }).toList();

          if (newMessages.length != previousCount && mounted) {
            setState(() {
              _messages = newMessages;
            });
            // Only scroll to bottom if there are new messages
            if (newMessages.length > previousCount) {
              _scrollToBottom();
            }
          }

          // Mark as read
          await http.put(
            Uri.parse(
              '${ApiConfig.baseUrl}/api/web-chat/read/${widget.admin['id']}',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    } catch (e) {
      debugPrint('Error silent fetch messages: $e');
    }
  }

  String _formatTime(String? dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString).toLocal();
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString).toLocal();
      final now = DateTime.now();
      if (date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        return 'Hari ini';
      }
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/web-chat/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'penerima_id': widget.admin['id'],
          'pesan': _messageController.text,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final newMsg = {
            'id': data['data']['id_chat'],
            'sender': 'siswa',
            'text': _messageController.text,
            'time': _formatTime(DateTime.now().toIso8601String()),
            'date': 'Hari ini',
          };

          setState(() {
            _messages.add(newMsg);
            _messageController.clear();
          });

          _scrollToBottom();
          widget.onMessageSent?.call();
        }
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      _showSnackBar('Gagal mengirim pesan');
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _pickFile(String type) async {
    try {
      FilePickerResult? result;

      if (type == 'image') {
        result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg'],
          withData: true, // Important: get bytes for web support
        );
      } else {
        result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          withData: true, // Important: get bytes for web support
        );
      }

      if (result != null && result.files.single.bytes != null) {
        final bytes = result.files.single.bytes!;
        final fileName = result.files.single.name;
        final extension = fileName.split('.').last.toLowerCase();

        // Check file size (max 5MB)
        if (bytes.length > 5 * 1024 * 1024) {
          _showSnackBar('Ukuran file maksimal 5MB');
          return;
        }

        // Determine mime type from extension
        String mimeType;
        if (extension == 'jpg' || extension == 'jpeg') {
          mimeType = 'image/jpeg';
        } else if (extension == 'pdf') {
          mimeType = 'application/pdf';
        } else {
          mimeType = 'application/octet-stream';
        }

        setState(() {
          _selectedFileBytes = bytes;
          _selectedFileName = fileName;
          _selectedFileType = mimeType;
        });

        debugPrint(
          'File selected: $fileName, type: $mimeType, size: ${bytes.length}',
        );
      } else if (result != null) {
        _showSnackBar('File tidak dapat dimuat');
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
      _showSnackBar('Gagal memilih file');
    }
  }

  Future<void> _uploadMedia() async {
    if (_selectedFileBytes == null || _isUploading) return;

    setState(() => _isUploading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/api/web-chat/upload'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.fields['penerima_id'] = widget.admin['id'].toString();
      request.fields['pesan'] = _messageController.text;

      // Determine content type based on file type
      MediaType? contentType;
      if (_selectedFileType == 'image/jpeg' ||
          _selectedFileType == 'image/jpg') {
        contentType = MediaType('image', 'jpeg');
      } else if (_selectedFileType == 'image/png') {
        contentType = MediaType('image', 'png');
      } else if (_selectedFileType == 'application/pdf') {
        contentType = MediaType('application', 'pdf');
      }

      // Use MultipartFile.fromBytes with proper content type for web compatibility
      request.files.add(
        http.MultipartFile.fromBytes(
          'media',
          _selectedFileBytes!,
          filename: _selectedFileName ?? 'file',
          contentType: contentType,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('Upload response status: ${response.statusCode}');
      debugPrint('Upload response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final newMsg = {
            'id': data['data']['id_chat'],
            'sender': 'siswa',
            'text': _messageController.text,
            'media_type': data['data']['media_type'],
            'media_name': data['data']['media_name'],
            'media_server_name': data['data']['media_server_name'],
            'time': _formatTime(DateTime.now().toIso8601String()),
            'date': 'Hari ini',
          };

          setState(() {
            _messages.add(newMsg);
            _messageController.clear();
            _selectedFileBytes = null;
            _selectedFileName = null;
            _selectedFileType = null;
          });

          _scrollToBottom();
          widget.onMessageSent?.call();
          _showSnackBar('Media berhasil dikirim');
        } else {
          _showSnackBar(data['message'] ?? 'Gagal mengupload media');
        }
      } else {
        final errorData = json.decode(response.body);
        _showSnackBar(errorData['message'] ?? 'Gagal mengupload media');
      }
    } catch (e) {
      debugPrint('Error uploading media: $e');
      _showSnackBar('Gagal mengupload media: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _deleteMessage(int messageId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Hapus Pesan'),
            content: const Text('Apakah Anda yakin ingin menghapus pesan ini?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFef4444),
                ),
                child: const Text(
                  'Hapus',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/web-chat/message/$messageId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _messages.removeWhere((msg) => msg['id'] == messageId);
        });
        _showSnackBar('Pesan berhasil dihapus');
      } else {
        _showSnackBar('Gagal menghapus pesan');
      }
    } catch (e) {
      debugPrint('Error deleting message: $e');
      _showSnackBar('Gagal menghapus pesan');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return '?';
    final names = name.trim().split(RegExp(r'\s+'));
    if (names.length == 1) return names[0][0].toUpperCase();
    return '${names.first[0]}${names.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf8fafc),
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            // Messages area
            Expanded(
              child:
                  _isLoading
                      ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.secondary,
                        ),
                      )
                      : _messages.isEmpty
                      ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 64,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada pesan',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Mulai percakapan!',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                      : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          final showDate = index == 0 || message['date'] != _messages[index - 1]['date'];

                          if (showDate) {
                            return Column(
                              children: [
                                _buildDateSeparator(message['date'] ?? ''),
                                _buildMessageBubble(message),
                              ],
                            );
                          }
                          return _buildMessageBubble(message);
                        },
                      ),
            ),

            // File preview
            if (_selectedFileBytes != null) _buildFilePreview(),

            // Emoji picker
            if (_showEmojiPicker) _buildEmojiPicker(),

            // Input area
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.primary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          _buildHeaderAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.admin['nama'] ?? 'Guru BK',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.admin['email'] ?? '',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderAvatar() {
    final profile = widget.admin['profile'];
    final name = widget.admin['nama'] ?? 'A';

    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            AppColors.secondary,
            AppColors.success,
            AppColors.tertiary,
            AppColors.secondary,
          ],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child:
            profile != null && profile.isNotEmpty
                ? ClipOval(
                  child: Image.network(
                    ApiConfig.fixUrl(profile),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildInitialsAvatar(name),
                  ),
                )
                : _buildInitialsAvatar(name),
      ),
    );
  }

  Widget _buildInitialsAvatar(String name) {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.accent1],
        ),
      ),
      child: Center(
        child: Text(
          _getInitials(name),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildDateSeparator(String date) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Text(
        date,
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isSiswa = message['sender'] == 'siswa';
    final hasMedia =
        message['media_server_name'] != null && message['media_type'] != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isSiswa ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isSiswa) ...[_buildSmallAvatar(), const SizedBox(width: 8)],

          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient:
                    isSiswa
                        ? const LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        )
                        : null,
                color: isSiswa ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isSiswa ? 18 : 4),
                  bottomRight: Radius.circular(isSiswa ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Media content
                  if (hasMedia) ...[
                    _buildMediaContent(message, isSiswa),
                    if (message['text']?.isNotEmpty == true)
                      const SizedBox(height: 8),
                  ],

                  // Text content
                  if (message['text']?.isNotEmpty == true)
                    Text(
                      message['text'],
                      style: TextStyle(
                        color: isSiswa ? Colors.white : const Color(0xFF334155),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),

                  // Time
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      message['time'] ?? '',
                      style: TextStyle(
                        color:
                            isSiswa
                                ? Colors.white.withValues(alpha: 0.7)
                                : Colors.grey[500],
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (isSiswa) ...[
            const SizedBox(width: 8),
            _buildSiswaActions(message),
          ],
        ],
      ),
    );
  }

  Widget _buildSmallAvatar() {
    final profile = widget.admin['profile'];
    final name = widget.admin['nama'] ?? 'A';

    return Container(
      width: 32,
      height: 32,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            AppColors.secondary,
            AppColors.success,
            AppColors.tertiary,
            AppColors.secondary,
          ],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child:
            profile != null && profile.isNotEmpty
                ? ClipOval(
                  child: Image.network(
                    ApiConfig.fixUrl(profile),
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [AppColors.primary, AppColors.accent1],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _getInitials(name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                  ),
                )
                : Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.accent1],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _getInitials(name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
      ),
    );
  }

  Widget _buildSiswaActions(Map<String, dynamic> message) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.secondary, AppColors.tertiary],
            ),
          ),
          child: const Icon(Icons.person, color: Colors.white, size: 14),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () => _deleteMessage(message['id']),
          child: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFef4444),
            ),
            child: const Icon(Icons.delete, color: Colors.white, size: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildMediaContent(Map<String, dynamic> message, bool isSiswa) {
    final mediaType = message['media_type'] as String?;
    final mediaServerName = message['media_server_name'] as String?;
    final mediaName = message['media_name'] as String? ?? 'File';

    if (mediaType?.startsWith('image/') == true) {
      return GestureDetector(
        onTap:
            () => _showFullImage(
              '${ApiConfig.baseUrl}/uploads/chat/$mediaServerName',
            ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            '${ApiConfig.baseUrl}/uploads/chat/$mediaServerName',
            width: 200,
            height: 200,
            fit: BoxFit.cover,
            errorBuilder:
                (_, __, ___) => Container(
                  width: 200,
                  height: 100,
                  color: Colors.grey[300],
                  child: const Icon(
                    Icons.broken_image,
                    size: 40,
                    color: Colors.grey,
                  ),
                ),
          ),
        ),
      );
    } else if (mediaType == 'application/pdf') {
      return GestureDetector(
        onTap:
            () => _openPdf(
              '${ApiConfig.baseUrl}/uploads/chat/$mediaServerName',
              mediaName,
            ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color:
                isSiswa
                    ? Colors.white.withValues(alpha: 0.15)
                    : const Color(0xFFf1f5f9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.picture_as_pdf,
                color: isSiswa ? Colors.white : const Color(0xFFef4444),
                size: 24,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  mediaName,
                  style: TextStyle(
                    color: isSiswa ? Colors.white : const Color(0xFF334155),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.open_in_new,
                color:
                    isSiswa
                        ? Colors.white.withValues(alpha: 0.7)
                        : Colors.grey[500],
                size: 16,
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _openPdf(String pdfUrl, String fileName) async {
    final uri = Uri.parse(pdfUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening PDF: $e');
      _showSnackBar('Tidak dapat membuka dokumen');
    }
  }

  void _showFullImage(String imageUrl) {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: Stack(
              children: [
                InteractiveViewer(child: Image.network(imageUrl)),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildFilePreview() {
    final isImage = _selectedFileType?.startsWith('image/') == true;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          if (isImage && _selectedFileBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                _selectedFileBytes!,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.picture_as_pdf,
                color: Colors.white,
                size: 28,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedFileName ?? 'File',
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (_selectedFileBytes != null)
                  Text(
                    '${(_selectedFileBytes!.length / 1024).toStringAsFixed(1)} KB',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedFileBytes = null;
                _selectedFileName = null;
                _selectedFileType = null;
              });
            },
            icon: const Icon(Icons.close, color: Color(0xFFef4444)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmojiPicker() {
    return Container(
      height: 250,
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: EmojiPicker(
        textEditingController: _messageController,
        config: Config(
          viewOrderConfig: const ViewOrderConfig(
            top: EmojiPickerItem.searchBar,
            middle: EmojiPickerItem.categoryBar,
            bottom: EmojiPickerItem.emojiView,
          ),
          searchViewConfig: const SearchViewConfig(
            backgroundColor: Color(0xFFF8FAFC),
          ),
          emojiViewConfig: const EmojiViewConfig(
            columns: 7,
            emojiSizeMax: 28,
            backgroundColor: Color(0xFFF8FAFC),
          ),
          categoryViewConfig: const CategoryViewConfig(
            indicatorColor: AppColors.primary,
            iconColorSelected: AppColors.primary,
            backspaceColor: AppColors.primary,
          ),
          bottomActionBarConfig: BottomActionBarConfig(
            customBottomActionBar: (config, state, showSearchView) {
              return GestureDetector(
                onTap: showSearchView,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.search, color: Color(0xFF94A3B8), size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Search',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 2)),
      ),
      child: Row(
        children: [
          // Media picker button
          _buildMediaPickerButton(),
          const SizedBox(width: 8),

          // Text input
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFf8fafc),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFe2e8f0), width: 2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Ketik pesan...',
                        hintStyle: TextStyle(color: Color(0xFF94a3b8)),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onTap: () {
                        if (_showEmojiPicker) {
                          setState(() {
                            _showEmojiPicker = false;
                          });
                        }
                      },
                      onSubmitted:
                          (_) =>
                              _selectedFileBytes != null
                                  ? _uploadMedia()
                                  : _sendMessage(),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (!_showEmojiPicker) {
                        FocusScope.of(context).unfocus();
                      }
                      setState(() {
                        _showEmojiPicker = !_showEmojiPicker;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.emoji_emotions_outlined,
                        color:
                            _showEmojiPicker
                                ? AppColors.secondary
                                : const Color(0xFF94a3b8),
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Send button
          GestureDetector(
            onTap: _selectedFileBytes != null ? _uploadMedia : _sendMessage,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient:
                    _isSending || _isUploading
                        ? null
                        : const LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        ),
                color:
                    _isSending || _isUploading ? const Color(0xFFe2e8f0) : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow:
                    !_isSending && !_isUploading
                        ? [
                          BoxShadow(
                            color: AppColors.secondary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                        : null,
              ),
              child:
                  _isSending || _isUploading
                      ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Icon(Icons.send, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPickerButton() {
    return GestureDetector(
      onTap: () {
        _showMediaPickerDialog();
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.attach_file,
          color: Color(0xFF64748b),
          size: 22,
        ),
      ),
    );
  }

  void _showMediaPickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'Pilih Media',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1e293b),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildMediaPickerOption(
                      icon: Icons.image,
                      label: 'Foto',
                      subtitle: 'JPG, JPEG',
                      color: AppColors.secondary,
                      onTap: () {
                        Navigator.pop(context);
                        _pickFile('image');
                      },
                    ),
                    _buildMediaPickerOption(
                      icon: Icons.picture_as_pdf,
                      label: 'Dokumen',
                      subtitle: 'PDF',
                      color: const Color(0xFFef4444),
                      onTap: () {
                        Navigator.pop(context);
                        _pickFile('pdf');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(color: Color(0xFF64748b), fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildMediaPickerOption({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
