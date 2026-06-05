import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class EditDataWaliKelasModal extends StatefulWidget {
  final Map<String, dynamic> waliKelasData;
  const EditDataWaliKelasModal({
    super.key,
    required this.waliKelasData,
  });

  @override
  State<EditDataWaliKelasModal> createState() => _EditDataWaliKelasModalState();
}

class _EditDataWaliKelasModalState extends State<EditDataWaliKelasModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nipController;
  late final TextEditingController _namaController;
  late String _selectedJurusan;
  late List<String> _localJurusanOptions;
  bool _isLoading = false;
  bool _isLoadingJurusan = true;

  @override
  void initState() {
    super.initState();
    _nipController = TextEditingController(text: widget.waliKelasData['nip'] ?? '');
    _namaController = TextEditingController(text: widget.waliKelasData['nama'] ?? '');
    _selectedJurusan = widget.waliKelasData['jurusan'] ?? '';
    _localJurusanOptions = [];
    if (_selectedJurusan.isNotEmpty) {
      _localJurusanOptions.add(_selectedJurusan);
    }
    _fetchJurusan();
  }

  Future<void> _fetchJurusan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/jurusan-list'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          if (mounted) {
            setState(() {
              final List<String> fetched = List<String>.from(result['data']);
              _localJurusanOptions = fetched.toSet().toList();
              if (_selectedJurusan.isNotEmpty && !_localJurusanOptions.contains(_selectedJurusan)) {
                _localJurusanOptions.add(_selectedJurusan);
              }
              _isLoadingJurusan = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingJurusan = false);
      debugPrint('Error fetching jurusan: $e');
    }
  }

  @override
  void dispose() {
    _nipController.dispose();
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedJurusan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jurusan harus dipilih'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/wali-kelas/${widget.waliKelasData['id']}'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: json.encode({
          'nip': _nipController.text.isEmpty ? null : _nipController.text,
          'nama': _namaController.text,
          'jurusan': _selectedJurusan,
        }),
      );
      final result = json.decode(response.body);
      if (response.statusCode == 200 && result['success'] == true) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data wali kelas berhasil diperbarui'), backgroundColor: AppColors.success),
          );
        }
      } else {
        throw Exception(result['message'] ?? 'Gagal memperbarui data');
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
    return DraggableScrollableSheet(
      initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(children: [
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            Padding(padding: const EdgeInsets.all(16), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Edit Data Wali Kelas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
              GestureDetector(onTap: () => Navigator.pop(context), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)), child: Icon(Icons.close, color: Colors.grey[600], size: 20))),
            ])),
            Divider(height: 1, color: Colors.grey[200]),
            Expanded(child: SingleChildScrollView(controller: scrollController, padding: const EdgeInsets.all(16), child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _buildField('NIP', _nipController, 'Masukkan NIP (opsional)', Icons.badge),
              const SizedBox(height: 16),
              _buildField('Nama Wali Kelas', _namaController, 'Masukkan nama wali kelas', Icons.person, validator: (v) => v?.isEmpty == true ? 'Nama harus diisi' : null),
              const SizedBox(height: 16),
              _buildDropdown(),
              const SizedBox(height: 32),
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Simpan Perubahan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              )),
            ])))),
          ]),
        );
      },
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, String hint, IconData icon, {String? Function(String?)? validator}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextFormField(controller: ctrl, validator: validator, decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.secondary, size: 20), filled: true, fillColor: const Color(0xFFf8fafc),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFe2e8f0), width: 2)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFe2e8f0), width: 2)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.secondary, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      )),
    ]);
  }

  Widget _buildDropdown() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Jurusan', style: TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: const Color(0xFFf8fafc), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFe2e8f0), width: 2)),
        child: Row(children: [
          const Icon(Icons.school, color: AppColors.secondary, size: 20), const SizedBox(width: 8),
          Expanded(child: _isLoadingJurusan
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Memuat jurusan...', style: TextStyle(color: Colors.grey, fontSize: 14)),
              )
            : DropdownButtonHideUnderline(child: DropdownButton<String>(
                isExpanded: true, value: _selectedJurusan.isEmpty ? null : _selectedJurusan,
                hint: Text('Pilih Jurusan', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
                items: _localJurusanOptions.map((j) => DropdownMenuItem(value: j, child: Text(j, style: TextStyle(color: Colors.grey[700])))).toList(),
                onChanged: (v) => setState(() => _selectedJurusan = v ?? ''),
              ))
          ),
        ]),
      ),
    ]);
  }
}
