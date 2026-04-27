import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class TambahDataOrangTuaModal extends StatefulWidget {
  final List<Map<String, dynamic>> siswaOptions;

  const TambahDataOrangTuaModal({super.key, required this.siswaOptions});

  @override
  State<TambahDataOrangTuaModal> createState() =>
      _TambahDataOrangTuaModalState();
}

class _TambahDataOrangTuaModalState extends State<TambahDataOrangTuaModal> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form Controllers
  String? _selectedSiswaId;
  String _selectedSiswaName = '';
  final TextEditingController _namaAyahController = TextEditingController();
  final TextEditingController _tempatLahirAyahController =
      TextEditingController();
  DateTime? _tanggalLahirAyah;
  final TextEditingController _namaIbuController = TextEditingController();
  final TextEditingController _tempatLahirIbuController =
      TextEditingController();
  DateTime? _tanggalLahirIbu;
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _teleponController = TextEditingController();
  String _selectedStatus = 'Kawin';

  final List<String> _statusOptions = ['Kawin', 'Cerai'];

  @override
  void dispose() {
    _namaAyahController.dispose();
    _tempatLahirAyahController.dispose();
    _namaIbuController.dispose();
    _tempatLahirIbuController.dispose();
    _alamatController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  Future<void> _selectDate(BuildContext context, bool isAyah) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          isAyah
              ? (_tanggalLahirAyah ?? DateTime(1970))
              : (_tanggalLahirIbu ?? DateTime(1970)),
      firstDate: DateTime(1920),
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
      setState(() {
        if (isAyah) {
          _tanggalLahirAyah = picked;
        } else {
          _tanggalLahirIbu = picked;
        }
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSiswaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih siswa'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final Map<String, dynamic> formData = {
        'siswa_id': int.parse(_selectedSiswaId!),
        'nama_ayah': _namaAyahController.text,
        'tempat_lahir_ayah': _tempatLahirAyahController.text,
        'tanggal_lahir_ayah':
            _tanggalLahirAyah != null ? _formatDate(_tanggalLahirAyah!) : null,
        'nama_ibu': _namaIbuController.text,
        'tempat_lahir_ibu': _tempatLahirIbuController.text,
        'tanggal_lahir_ibu':
            _tanggalLahirIbu != null ? _formatDate(_tanggalLahirIbu!) : null,
        'alamat': _alamatController.text,
        'telepon': _teleponController.text,
        'status': _selectedStatus,
      };

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua'),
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
              content: Text('Data orang tua berhasil ditambahkan'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        throw Exception(result['error'] ?? 'Gagal menambahkan data orang tua');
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
                    Icons.person_add,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tambah Data Orang Tua',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Isi form berikut dengan lengkap',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: Colors.grey[400]),
                ),
              ],
            ),
          ),

          Divider(color: Colors.grey[200], height: 1),

          // Form Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pilih Siswa Section
                    _buildSectionTitle('Data Siswa'),
                    const SizedBox(height: 12),
                    _buildSiswaDropdown(),
                    const SizedBox(height: 16),

                    // Nama Siswa (auto-fill)
                    _buildSectionTitle('Nama Siswa'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFe2e8f0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, color: AppColors.secondary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedSiswaName.isEmpty ? 'Otomatis terisi setelah memilih NIS' : _selectedSiswaName,
                              style: TextStyle(
                                color: _selectedSiswaName.isEmpty ? Colors.grey[400] : AppColors.primary,
                                fontSize: 14,
                                fontWeight: _selectedSiswaName.isEmpty ? FontWeight.normal : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Data Ayah Section
                    _buildSectionTitle(
                      'Data Ayah',
                      icon: Icons.man,
                      iconColor: Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _namaAyahController,
                      label: 'Nama Ayah',
                      hint: 'Masukkan nama ayah',
                      icon: Icons.person,
                      validator:
                          (value) =>
                              value?.isEmpty ?? true
                                  ? 'Nama ayah wajib diisi'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _tempatLahirAyahController,
                      label: 'Tempat Lahir',
                      hint: 'Masukkan tempat lahir ayah',
                      icon: Icons.location_city,
                    ),
                    const SizedBox(height: 16),
                    _buildDatePicker(
                      label: 'Tanggal Lahir',
                      selectedDate: _tanggalLahirAyah,
                      onTap: () => _selectDate(context, true),
                    ),

                    const SizedBox(height: 24),

                    // Data Ibu Section
                    _buildSectionTitle(
                      'Data Ibu',
                      icon: Icons.woman,
                      iconColor: Colors.pink,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _namaIbuController,
                      label: 'Nama Ibu',
                      hint: 'Masukkan nama ibu',
                      icon: Icons.person,
                      validator:
                          (value) =>
                              value?.isEmpty ?? true
                                  ? 'Nama ibu wajib diisi'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _tempatLahirIbuController,
                      label: 'Tempat Lahir',
                      hint: 'Masukkan tempat lahir ibu',
                      icon: Icons.location_city,
                    ),
                    const SizedBox(height: 16),
                    _buildDatePicker(
                      label: 'Tanggal Lahir',
                      selectedDate: _tanggalLahirIbu,
                      onTap: () => _selectDate(context, false),
                    ),

                    const SizedBox(height: 24),

                    // Kontak Section
                    _buildSectionTitle('Kontak & Alamat'),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _alamatController,
                      label: 'Alamat',
                      hint: 'Masukkan alamat lengkap',
                      icon: Icons.home,
                      maxLines: 3,
                      validator:
                          (value) =>
                              value?.isEmpty ?? true
                                  ? 'Alamat wajib diisi'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _teleponController,
                      label: 'No. Telepon',
                      hint: 'Masukkan no. telepon',
                      icon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      validator:
                          (value) =>
                              value?.isEmpty ?? true
                                  ? 'No. telepon wajib diisi'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    _buildStatusDropdown(),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),

          // Footer Buttons
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey[300]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : const Text(
                              'Simpan Data',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, {IconData? icon, Color? iconColor}) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: iconColor ?? AppColors.secondary),
          const SizedBox(width: 8),
        ],
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildSiswaDropdown() {
    return Autocomplete<Map<String, dynamic>>(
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
        setState(() {
          _selectedSiswaId = siswa['id'].toString();
          _selectedSiswaName = siswa['nama']?.toString() ?? '';
        });
      },
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFf8fafc),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFe2e8f0)),
          ),
          child: TextFormField(
            controller: textController,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: 'Cari NIS Siswa',
              labelStyle: const TextStyle(color: Colors.grey),
              hintText: 'Ketik NIS untuk mencari...',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: const Icon(Icons.school, color: AppColors.secondary),
              suffixIcon: Icon(Icons.search, color: Colors.grey[400]),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            validator: (_) =>
                _selectedSiswaId == null ? 'Siswa wajib dipilih' : null,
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
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.grey),
        hintStyle: TextStyle(color: Colors.grey[400]),
        prefixIcon: Icon(icon, color: AppColors.secondary),
        filled: true,
        fillColor: const Color(0xFFf8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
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

  Widget _buildDatePicker({
    required String label,
    required DateTime? selectedDate,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFe2e8f0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: AppColors.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedDate != null
                        ? _formatDisplayDate(selectedDate)
                        : 'Pilih tanggal',
                    style: TextStyle(
                      color:
                          selectedDate != null
                              ? AppColors.primary
                              : Colors.grey[400],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedStatus,
        decoration: const InputDecoration(
          labelText: 'Status Pernikahan',
          labelStyle: TextStyle(color: Colors.grey),
          prefixIcon: Icon(Icons.favorite, color: AppColors.secondary),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
        items:
            _statusOptions.map((status) {
              return DropdownMenuItem<String>(
                value: status,
                child: Text(status),
              );
            }).toList(),
        onChanged:
            (value) => setState(() => _selectedStatus = value ?? 'Kawin'),
      ),
    );
  }
}
