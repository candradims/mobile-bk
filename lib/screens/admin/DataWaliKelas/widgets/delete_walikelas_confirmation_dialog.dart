import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class DeleteWaliKelasConfirmationDialog extends StatefulWidget {
  final Map<String, dynamic> waliKelasData;

  const DeleteWaliKelasConfirmationDialog({super.key, required this.waliKelasData});

  @override
  State<DeleteWaliKelasConfirmationDialog> createState() => _DeleteWaliKelasConfirmationDialogState();
}

class _DeleteWaliKelasConfirmationDialogState extends State<DeleteWaliKelasConfirmationDialog> {
  bool _isLoading = false;

  Future<void> _handleDelete() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/wali-kelas/${widget.waliKelasData['id']}'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );
      final result = json.decode(response.body);
      if (response.statusCode == 200 && result['success'] == true) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data wali kelas berhasil dihapus'), backgroundColor: AppColors.success),
          );
        }
      } else {
        throw Exception(result['message'] ?? 'Gagal menghapus data');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 48),
        ),
        const SizedBox(height: 20),
        const Text('Hapus Data Wali Kelas?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary)),
        const SizedBox(height: 12),
        Text(
          'Apakah Anda yakin ingin menghapus data wali kelas "${widget.waliKelasData['nama']}"? Tindakan ini tidak dapat dibatalkan.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey[600], fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), side: BorderSide(color: Colors.grey[300]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text('Batal', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600)),
          )),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton(
            onPressed: _isLoading ? null : _handleDelete,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
            child: _isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Hapus', style: TextStyle(fontWeight: FontWeight.w600)),
          )),
        ]),
      ])),
    );
  }
}
