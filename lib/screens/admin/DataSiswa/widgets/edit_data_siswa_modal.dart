import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class EditDataSiswaModal extends StatefulWidget {
  final Map<String, dynamic> siswaData;
  final List<String> jurusanOptions;

  const EditDataSiswaModal({
    super.key,
    required this.siswaData,
    required this.jurusanOptions,
  });

  @override
  State<EditDataSiswaModal> createState() => _EditDataSiswaModalState();
}

class _EditDataSiswaModalState extends State<EditDataSiswaModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nisController;
  late TextEditingController _namaController;
  late TextEditingController _tempatLahirController;
  late TextEditingController _alamatController;
  late TextEditingController _teleponController;
  late TextEditingController _hobiController;
  late TextEditingController _citaCitaController;
  late TextEditingController _jurusanController;

  DateTime? _tanggalLahir;
  String _selectedAgama = 'Islam';
  bool _isLoading = false;

  final List<String> _agamaOptions = [
    'Islam',
    'Kristen',
    'Katolik',
    'Hindu',
    'Buddha',
    'Konghucu',
  ];

  @override
  void initState() {
    super.initState();
    _nisController = TextEditingController(text: widget.siswaData['nis'] ?? '');
    _namaController = TextEditingController(
      text: widget.siswaData['namaSiswa'] ?? '',
    );
    _tempatLahirController = TextEditingController(
      text: widget.siswaData['tempatLahir'] ?? '',
    );
    _alamatController = TextEditingController(
      text: widget.siswaData['alamat'] ?? '',
    );
    _teleponController = TextEditingController(
      text: widget.siswaData['telepon'] ?? '',
    );
    _hobiController = TextEditingController(
      text: widget.siswaData['hobi'] ?? '',
    );
    _citaCitaController = TextEditingController(
      text: widget.siswaData['citaCita'] ?? '',
    );

    _selectedAgama = widget.siswaData['agama'] ?? 'Islam';
    _jurusanController = TextEditingController(text: widget.siswaData['jurusan'] ?? '');

    // Parse tanggal lahir
    if (widget.siswaData['originalTanggalLahir'] != null) {
      try {
        _tanggalLahir = DateTime.parse(
          widget.siswaData['originalTanggalLahir'],
        );
      } catch (e) {
        debugPrint('Error parsing date: $e');
      }
    }
  }

  @override
  void dispose() {
    _nisController.dispose();
    _namaController.dispose();
    _tempatLahirController.dispose();
    _alamatController.dispose();
    _teleponController.dispose();
    _jurusanController.dispose();
    _hobiController.dispose();
    _citaCitaController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(2005),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.secondary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _tanggalLahir = picked);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tanggalLahir == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal lahir harus diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/${widget.siswaData['id']}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'nis': _nisController.text,
          'nama_siswa': _namaController.text,
          'tempat_lahir': _tempatLahirController.text,
          'tanggal_lahir': _tanggalLahir!.toIso8601String().split('T')[0],
          'agama': _selectedAgama,
          'alamat': _alamatController.text,
          'telepon': _teleponController.text,
          'jurusan': _jurusanController.text,
          'hobi': _hobiController.text.isEmpty ? null : _hobiController.text,
          'cita_cita':
              _citaCitaController.text.isEmpty
                  ? null
                  : _citaCitaController.text,
        }),
      );

      final result = json.decode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (result['success'] == true) {
          if (mounted) {
            Navigator.pop(context, true);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Data siswa berhasil diperbarui'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        } else {
          throw Exception(result['message'] ?? 'Gagal memperbarui data siswa');
        }
      } else {
        throw Exception(result['message'] ?? 'Gagal memperbarui data siswa');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Edit Data Siswa',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.close,
                          color: Colors.grey[600],
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: Colors.grey[200]),

              // Form
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInputField(
                          label: 'NIS',
                          controller: _nisController,
                          hint: 'Masukkan NIS',
                          icon: Icons.badge,
                          validator:
                              (v) =>
                                  v?.isEmpty == true ? 'NIS harus diisi' : null,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Nama Siswa',
                          controller: _namaController,
                          hint: 'Masukkan nama lengkap',
                          icon: Icons.person,
                          validator:
                              (v) =>
                                  v?.isEmpty == true
                                      ? 'Nama harus diisi'
                                      : null,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Tempat Lahir',
                          controller: _tempatLahirController,
                          hint: 'Masukkan tempat lahir',
                          icon: Icons.location_on,
                          validator:
                              (v) =>
                                  v?.isEmpty == true
                                      ? 'Tempat lahir harus diisi'
                                      : null,
                        ),
                        const SizedBox(height: 16),
                        _buildDateField(),
                        const SizedBox(height: 16),
                        _buildDropdownField(
                          label: 'Agama',
                          value: _selectedAgama,
                          items: _agamaOptions,
                          icon: Icons.menu_book,
                          onChanged: (v) => setState(() => _selectedAgama = v!),
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Alamat',
                          controller: _alamatController,
                          hint: 'Masukkan alamat lengkap',
                          icon: Icons.home,
                          maxLines: 2,
                          validator:
                              (v) =>
                                  v?.isEmpty == true
                                      ? 'Alamat harus diisi'
                                      : null,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Telepon',
                          controller: _teleponController,
                          hint: 'Masukkan nomor telepon',
                          icon: Icons.phone,
                          keyboardType: TextInputType.phone,
                          validator:
                              (v) =>
                                  v?.isEmpty == true
                                      ? 'Telepon harus diisi'
                                      : null,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Jurusan',
                          controller: _jurusanController,
                          hint: 'Masukkan jurusan',
                          icon: Icons.school,
                          validator:
                              (v) =>
                                  v?.isEmpty == true
                                      ? 'Jurusan harus diisi'
                                      : null,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Hobi',
                          controller: _hobiController,
                          hint: 'Masukkan hobi (opsional)',
                          icon: Icons.favorite,
                        ),
                        const SizedBox(height: 16),
                        _buildInputField(
                          label: 'Cita-cita',
                          controller: _citaCitaController,
                          hint: 'Masukkan cita-cita (opsional)',
                          icon: Icons.star,
                        ),
                        const SizedBox(height: 32),

                        // Submit button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleSubmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child:
                                _isLoading
                                    ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                    : const Text(
                                      'Simpan Perubahan',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(icon, color: AppColors.secondary, size: 20),
            filled: true,
            fillColor: const Color(0xFFf8fafc),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFe2e8f0), width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFe2e8f0), width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.secondary,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tanggal Lahir',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _selectDate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFf8fafc),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFe2e8f0), width: 2),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: AppColors.secondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  _tanggalLahir != null
                      ? '${_tanggalLahir!.day.toString().padLeft(2, '0')}-${_tanggalLahir!.month.toString().padLeft(2, '0')}-${_tanggalLahir!.year}'
                      : 'Pilih tanggal lahir',
                  style: TextStyle(
                    color:
                        _tanggalLahir != null
                            ? AppColors.primary
                            : Colors.grey[400],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required IconData icon,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFf8fafc),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFe2e8f0), width: 2),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: value.isEmpty ? null : value,
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.grey[400],
                    ),
                    items:
                        items
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  item,
                                  style: TextStyle(color: Colors.grey[700]),
                                ),
                              ),
                            )
                            .toList(),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
