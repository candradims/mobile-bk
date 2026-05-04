import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';
import '../../../../utils/api_config.dart';

class EditDataPelanggaranModal extends StatefulWidget {
  final Map<String, dynamic> pelanggaranData;

  const EditDataPelanggaranModal({super.key, required this.pelanggaranData});

  @override
  State<EditDataPelanggaranModal> createState() =>
      _EditDataPelanggaranModalState();
}

class _EditDataPelanggaranModalState extends State<EditDataPelanggaranModal> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form Controllers
  late TextEditingController _kodePelanggaranController;
  late TextEditingController _jenisPelanggaranController;
  late TextEditingController _pointController;
  late String _selectedSanksi;
  late DateTime _tanggal;
  late bool _isActive;

  final List<String> _sanksiOptions = [
    'peringatan lisan',
    'surat peringatan 1',
    'surat peringatan 2',
    'surat peringatan 3',
    'drop out',
  ];

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    _kodePelanggaranController = TextEditingController(
      text: widget.pelanggaranData['kodePelanggaran'] ?? '',
    );
    _jenisPelanggaranController = TextEditingController(
      text: widget.pelanggaranData['jenisPelanggaran'] ?? '',
    );
    _pointController = TextEditingController(
      text: widget.pelanggaranData['point']?.toString() ?? '',
    );
    _selectedSanksi = widget.pelanggaranData['hukuman'] ?? 'peringatan lisan';
    _isActive = widget.pelanggaranData['isActive'] ?? true;

    // Parse tanggal
    final originalTanggal = widget.pelanggaranData['originalTanggal'];
    if (originalTanggal != null && originalTanggal.isNotEmpty) {
      try {
        _tanggal = DateTime.parse(originalTanggal);
      } catch (e) {
        _tanggal = DateTime.now();
      }
    } else {
      _tanggal = DateTime.now();
    }
  }

  @override
  void dispose() {
    _kodePelanggaranController.dispose();
    _jenisPelanggaranController.dispose();
    _pointController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  String _capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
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
      setState(() {
        _tanggal = picked;
      });
    }
  }

  bool _hasChanges() {
    return _kodePelanggaranController.text !=
            widget.pelanggaranData['kodePelanggaran'] ||
        _jenisPelanggaranController.text !=
            widget.pelanggaranData['jenisPelanggaran'] ||
        _pointController.text != widget.pelanggaranData['point']?.toString() ||
        _selectedSanksi != widget.pelanggaranData['hukuman'] ||
        _isActive != widget.pelanggaranData['isActive'] ||
        _formatDate(_tanggal) != widget.pelanggaranData['originalTanggal'];
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_hasChanges()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada perubahan data'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final id = widget.pelanggaranData['id'];

      final Map<String, dynamic> formData = {
        'tanggal': _formatDate(_tanggal),
        'kode_pelanggaran': _kodePelanggaranController.text.trim(),
        'jenis_pelanggaran': _jenisPelanggaranController.text.trim(),
        'point': int.tryParse(_pointController.text) ?? 0,
        'hukuman': _selectedSanksi,
        'is_active': _isActive,
      };

      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/pelanggaran/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(formData),
      );

      final result = json.decode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data pelanggaran berhasil diperbarui'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        throw Exception(
          result['error'] ?? 'Gagal memperbarui data pelanggaran',
        );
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
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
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
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent1, AppColors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.edit, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Data Pelanggaran',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Perbarui informasi data pelanggaran',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.grey),
                ),
              ],
            ),
          ),

          Divider(color: Colors.grey[200], height: 1),

          // Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tanggal Field
                    _buildLabel('Tanggal'),
                    GestureDetector(
                      onTap: () => _selectDate(context),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFf8fafc),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFe2e8f0)),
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
                              _formatDisplayDate(_tanggal),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kode Pelanggaran
                    _buildLabel('Kode Pelanggaran'),
                    _buildTextField(
                      controller: _kodePelanggaranController,
                      hintText: 'Masukkan kode pelanggaran',
                      prefixIcon: Icons.tag,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Kode pelanggaran tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Jenis Pelanggaran
                    _buildLabel('Jenis Pelanggaran'),
                    _buildTextField(
                      controller: _jenisPelanggaranController,
                      hintText: 'Masukkan jenis pelanggaran',
                      prefixIcon: Icons.list_alt,
                      maxLines: 2,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Jenis pelanggaran tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Point
                    _buildLabel('Point'),
                    _buildTextField(
                      controller: _pointController,
                      hintText: 'Masukkan point pelanggaran',
                      prefixIcon: Icons.star_outline,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Point tidak boleh kosong';
                        }
                        final point = int.tryParse(value);
                        if (point == null || point <= 0) {
                          return 'Point harus lebih dari 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Sanksi
                    _buildLabel('Sanksi'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFf8fafc),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFe2e8f0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.gavel,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: _selectedSanksi,
                                icon: Icon(
                                  Icons.keyboard_arrow_down,
                                  color: Colors.grey[400],
                                ),
                                items:
                                    _sanksiOptions.map((sanksi) {
                                      return DropdownMenuItem(
                                        value: sanksi,
                                        child: Text(
                                          _capitalizeWords(sanksi),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _selectedSanksi = value);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Status Aktif
                    _buildLabel('Status'),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFf8fafc),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFe2e8f0)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isActive ? Icons.check_circle : Icons.cancel,
                            color: _isActive ? AppColors.success : Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isActive ? 'Aktif' : 'Nonaktif',
                              style: TextStyle(
                                color:
                                    _isActive ? AppColors.success : Colors.red,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: _isActive,
                            onChanged: (value) {
                              setState(() => _isActive = value);
                            },
                            activeTrackColor: AppColors.success,
                            thumbColor: WidgetStateProperty.resolveWith(
                              (states) =>
                                  states.contains(WidgetState.selected)
                                      ? Colors.white
                                      : Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child:
                            _isLoading
                                ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Text(
                                  'Simpan Perubahan',
                                  style: TextStyle(
                                    color: Colors.white,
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
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        prefixIcon: Icon(prefixIcon, color: AppColors.secondary, size: 20),
        filled: true,
        fillColor: const Color(0xFFf8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.secondary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
