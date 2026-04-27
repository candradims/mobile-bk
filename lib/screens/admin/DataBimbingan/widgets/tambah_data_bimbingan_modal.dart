import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class TambahDataBimbinganModal extends StatefulWidget {
  final List<Map<String, dynamic>> siswaOptions;

  const TambahDataBimbinganModal({super.key, required this.siswaOptions});

  @override
  State<TambahDataBimbinganModal> createState() =>
      _TambahDataBimbinganModalState();
}

class _TambahDataBimbinganModalState extends State<TambahDataBimbinganModal> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form data
  String _selectedNis = '';
  String _selectedNamaSiswa = '';
  String _jurusan = '';
  final TextEditingController _namaKonselorController = TextEditingController();
  DateTime _tanggal = DateTime.now();
  String _selectedJenis = '';
  final TextEditingController _isiController = TextEditingController();
  final TextEditingController _tindakanController = TextEditingController();

  final List<String> _jenisOptions = [
    'Pribadi',
    'Kedisiplinan',
    'Karir',
    'Sosial',
    'Belajar',
    'Referal',
    'Informasi',
    'Home Visit',
  ];

  @override
  void dispose() {
    _namaKonselorController.dispose();
    _isiController.dispose();
    _tindakanController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  void _handleNisChange(String? nis) {
    if (nis == null || nis.isEmpty) {
      setState(() {
        _selectedNis = '';
        _selectedNamaSiswa = '';
        _jurusan = '';
      });
      return;
    }

    final selectedSiswa = widget.siswaOptions.firstWhere(
      (s) => s['nis'] == nis,
      orElse: () => {},
    );

    setState(() {
      _selectedNis = nis;
      _selectedNamaSiswa = selectedSiswa['nama'] ?? '';
      _jurusan = selectedSiswa['jurusan'] ?? '-';
    });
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

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedNis.isEmpty || _selectedNamaSiswa.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih siswa terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedJenis.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih jenis bimbingan terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      // Get siswa_id from selected nis
      final selectedSiswa = widget.siswaOptions.firstWhere(
        (s) => s['nis'] == _selectedNis,
        orElse: () => {},
      );
      final siswaId = selectedSiswa['id'];

      final Map<String, dynamic> formData = {
        'siswa_id': siswaId,
        'nama_konselor': _namaKonselorController.text.trim(),
        'tanggal': _formatDate(_tanggal),
        'jenis': _selectedJenis,
        'isi': _isiController.text.trim(),
        'tindakan': _tindakanController.text.trim(),
      };

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/bimbingan'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(formData),
      );

      final result = json.decode(response.body);

      if (response.statusCode == 201 && result['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data bimbingan berhasil ditambahkan'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        throw Exception(result['error'] ?? 'Gagal menambahkan data bimbingan');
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
                      colors: [AppColors.success, Color(0xFF34d399)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tambah Bimbingan',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Tambah data bimbingan siswa baru',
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
                    // NIS Searchable
                    _buildLabel('NIS'),
                    Autocomplete<Map<String, dynamic>>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return widget.siswaOptions;
                        }
                        return widget.siswaOptions.where((siswa) {
                          final nis = siswa['nis']?.toString().toLowerCase() ?? '';
                          final nama = siswa['nama']?.toString().toLowerCase() ?? '';
                          final query = textEditingValue.text.toLowerCase();
                          return nis.contains(query) || nama.contains(query);
                        });
                      },
                      displayStringForOption: (siswa) => siswa['nis']?.toString() ?? '',
                      onSelected: (siswa) {
                        _handleNisChange(siswa['nis']?.toString());
                      },
                      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
                        return Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFf8fafc),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: TextFormField(
                            controller: textController,
                            focusNode: focusNode,
                            decoration: InputDecoration(
                              hintText: 'Ketik NIS untuk mencari...',
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                              prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.secondary, size: 20),
                              suffixIcon: Icon(Icons.search, color: Colors.grey[400]),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            validator: (_) =>
                                _selectedNis.isEmpty ? 'NIS wajib dipilih' : null,
                          ),
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(12),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 250),
                              child: ListView.separated(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shrinkWrap: true,
                                itemCount: options.length,
                                separatorBuilder: (_, __) =>
                                    Divider(color: Colors.grey[200], height: 1),
                                itemBuilder: (context, index) {
                                  final siswa = options.elementAt(index);
                                  return InkWell(
                                    onTap: () => onSelected(siswa),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      child: Text(
                                        siswa['nis']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Nama Siswa (auto-fill, read-only)
                    _buildLabel('Nama Siswa'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, color: AppColors.secondary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedNamaSiswa.isEmpty ? 'Otomatis terisi setelah memilih NIS' : _selectedNamaSiswa,
                              style: TextStyle(
                                color: _selectedNamaSiswa.isEmpty ? Colors.grey[400] : AppColors.primary,
                                fontSize: 14,
                                fontWeight: _selectedNamaSiswa.isEmpty ? FontWeight.normal : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Jurusan (Read-only)
                    _buildLabel('Jurusan'),
                    _buildReadOnlyField(
                      value: _jurusan.isEmpty ? '-' : _jurusan,
                      icon: Icons.school_outlined,
                    ),
                    const SizedBox(height: 16),

                    // Nama Konselor
                    _buildLabel('Nama Konselor'),
                    _buildTextField(
                      controller: _namaKonselorController,
                      hint: 'Masukkan nama konselor',
                      icon: Icons.support_agent_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama konselor tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Tanggal
                    _buildLabel('Tanggal'),
                    _buildDateField(),
                    const SizedBox(height: 16),

                    // Jenis Bimbingan
                    _buildLabel('Jenis Bimbingan'),
                    _buildDropdownField(
                      value: _selectedJenis.isEmpty ? null : _selectedJenis,
                      hint: 'Pilih Jenis Bimbingan',
                      items:
                          _jenisOptions
                              .map(
                                (j) =>
                                    DropdownMenuItem(value: j, child: Text(j)),
                              )
                              .toList(),
                      onChanged:
                          (value) =>
                              setState(() => _selectedJenis = value ?? ''),
                      icon: Icons.category_outlined,
                    ),
                    const SizedBox(height: 16),

                    // Isi Bimbingan
                    _buildLabel('Isi Bimbingan'),
                    _buildTextAreaField(
                      controller: _isiController,
                      hint: 'Masukkan isi bimbingan...',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Isi bimbingan tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Tindakan
                    _buildLabel('Tindakan'),
                    _buildTextAreaField(
                      controller: _tindakanController,
                      hint: 'Masukkan tindakan yang dilakukan...',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Tindakan tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),

          // Submit Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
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
                          'Simpan Data',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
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
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.secondary, size: 20),
        filled: true,
        fillColor: const Color(0xFFf8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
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

  Widget _buildTextAreaField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: 4,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFf8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.secondary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildDropdownField({
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required void Function(String?) onChanged,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Icon(icon, color: AppColors.secondary, size: 20),
          ),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: value,
                hint: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    hint,
                    style: TextStyle(color: Colors.grey[400], fontSize: 14),
                  ),
                ),
                icon: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.grey[400],
                  ),
                ),
                items: items,
                onChanged: onChanged,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField({required String value, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.secondary, size: 20),
          const SizedBox(width: 12),
          Text(value, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: () => _selectDate(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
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
              style: const TextStyle(color: AppColors.primary, fontSize: 14),
            ),
            const Spacer(),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}
