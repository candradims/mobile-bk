import 'package:flutter/material.dart';
import '../../../../utils/app_colors.dart';

class TambahDaftarPelanggaranModal extends StatefulWidget {
  final List<Map<String, dynamic>> siswaOptions;
  final List<Map<String, dynamic>> pelanggaranOptions;
  final Function(Map<String, dynamic>) onSave;

  const TambahDaftarPelanggaranModal({
    super.key,
    required this.siswaOptions,
    required this.pelanggaranOptions,
    required this.onSave,
  });

  @override
  State<TambahDaftarPelanggaranModal> createState() =>
      _TambahDaftarPelanggaranModalState();
}

class _TambahDaftarPelanggaranModalState
    extends State<TambahDaftarPelanggaranModal> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  // Form data
  String? _selectedSiswaId;
  String _nis = '';
  String _namaSiswa = '';
  String _jurusan = '';
  String _tanggal = '';
  String _keterangan = '';

  // Multiple pelanggaran list
  final List<Map<String, dynamic>> _pelanggaranList = [
    {
      'pelanggaranId': null,
      'namaPelanggaran': '',
      'point': 0,
      'jumlahPelanggaran': 1,
    },
  ];

  int _totalSkor = 0;
  String _sanksi = '';

  @override
  void initState() {
    super.initState();
    _tanggal = DateTime.now().toIso8601String().split('T')[0];
  }

  void _calculateTotalAndSanksi() {
    int total = 0;
    for (var item in _pelanggaranList) {
      final point = item['point'] as int? ?? 0;
      final jumlah = item['jumlahPelanggaran'] as int? ?? 1;
      total += point * jumlah;
    }

    String sanksi = '';
    if (total >= 100) {
      sanksi = 'Drop Out';
    } else if (total >= 75) {
      sanksi = 'Surat Peringatan 3';
    } else if (total >= 50) {
      sanksi = 'Surat Peringatan 2';
    } else if (total >= 25) {
      sanksi = 'Surat Peringatan 1';
    } else if (total > 0) {
      sanksi = 'Peringatan Lisan';
    }

    setState(() {
      _totalSkor = total;
      _sanksi = sanksi;
    });
  }

  void _handleSiswaChange(String? siswaId) {
    if (siswaId == null) return;
    final siswa = widget.siswaOptions.firstWhere(
      (s) => s['id'].toString() == siswaId,
      orElse: () => {},
    );
    setState(() {
      _selectedSiswaId = siswaId;
      _nis = siswa['nis']?.toString() ?? '';
      _namaSiswa = siswa['nama']?.toString() ?? '';
      _jurusan = siswa['jurusan']?.toString() ?? '-';
    });
  }

  void _handlePelanggaranChange(int index, String? pelanggaranId) {
    if (pelanggaranId == null) return;
    final pelanggaran = widget.pelanggaranOptions.firstWhere(
      (p) => p['id'].toString() == pelanggaranId,
      orElse: () => {},
    );
    setState(() {
      _pelanggaranList[index] = {
        'pelanggaranId': int.tryParse(pelanggaranId),
        'namaPelanggaran': pelanggaran['nama'] ?? '',
        'point': pelanggaran['point'] ?? 0,
        'jumlahPelanggaran': _pelanggaranList[index]['jumlahPelanggaran'] ?? 1,
      };
    });
    _calculateTotalAndSanksi();
  }

  void _handleJumlahChange(int index, int jumlah) {
    setState(() {
      _pelanggaranList[index]['jumlahPelanggaran'] = jumlah;
    });
    _calculateTotalAndSanksi();
  }

  void _addPelanggaranRow() {
    setState(() {
      _pelanggaranList.add({
        'pelanggaranId': null,
        'namaPelanggaran': '',
        'point': 0,
        'jumlahPelanggaran': 1,
      });
    });
  }

  void _removePelanggaranRow(int index) {
    if (_pelanggaranList.length > 1) {
      setState(() {
        _pelanggaranList.removeAt(index);
      });
      _calculateTotalAndSanksi();
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _tanggal =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  void _handleSubmit() {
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

    final hasValidPelanggaran = _pelanggaranList.any(
      (p) => p['pelanggaranId'] != null,
    );
    if (!hasValidPelanggaran) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimal satu pelanggaran harus dipilih'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final validPelanggaranList =
        _pelanggaranList.where((p) => p['pelanggaranId'] != null).toList();

    final formData = {
      'siswaId': int.tryParse(_selectedSiswaId!),
      'nis': _nis,
      'namaSiswa': _namaSiswa,
      'jurusan': _jurusan,
      'tanggal': _tanggal,
      'keterangan': _keterangan,
      'pelanggaranList': validPelanggaranList,
      'totalSkor': _totalSkor,
      'hukuman': _sanksi,
    };

    widget.onSave(formData);
    Navigator.pop(context);
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  Color _getPointColor(int point) {
    if (point >= 20) return Colors.red;
    if (point >= 10) return Colors.orange;
    return AppColors.success;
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
                      colors: [AppColors.primary, AppColors.accent1],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tambah Daftar Pelanggaran',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Isi form untuk menambah pelanggaran siswa',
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

          // Form Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pilih Siswa
                    _buildSectionTitle('Data Siswa', Icons.person),
                    const SizedBox(height: 12),
                    _buildSiswaSearchField(),

                    if (_selectedSiswaId != null) ...[
                      const SizedBox(height: 12),
                      _buildInfoCard(),
                    ],

                    const SizedBox(height: 20),

                    // Tanggal
                    _buildSectionTitle(
                      'Tanggal Pelanggaran',
                      Icons.calendar_today,
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _selectDate,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _formatDate(_tanggal),
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Daftar Pelanggaran
                    _buildSectionTitle(
                      'Daftar Pelanggaran',
                      Icons.warning_amber,
                    ),
                    const SizedBox(height: 12),

                    ...List.generate(_pelanggaranList.length, (index) {
                      return _buildPelanggaranRow(index);
                    }),

                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _addPelanggaranRow,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah Pelanggaran'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Total Skor dan Sanksi
                    if (_totalSkor > 0) _buildTotalCard(),

                    const SizedBox(height: 20),

                    // Keterangan
                    _buildSectionTitle('Keterangan (Opsional)', Icons.note),
                    const SizedBox(height: 12),
                    TextFormField(
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Tambahkan keterangan...',
                        hintStyle: TextStyle(color: Colors.grey[400]),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.secondary,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (value) => _keterangan = value,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Action Buttons
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey[300]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'Batal',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child:
                        _isSubmitting
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text(
                              'Simpan',
                              style: TextStyle(fontWeight: FontWeight.w600),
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

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildSiswaSearchField() {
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
        _handleSiswaChange(siswa['id'].toString());
      },
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextFormField(
            controller: textController,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: 'Cari NIS Siswa',
              labelStyle: TextStyle(color: Colors.grey[600]),
              hintText: 'Ketik NIS untuk mencari...',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: Icon(Icons.person_search, color: Colors.grey[600]),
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



  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withValues(alpha: 0.05), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _buildInfoRow('NIS', _nis),
          const SizedBox(height: 8),
          _buildInfoRow('Nama', _namaSiswa),
          const SizedBox(height: 8),
          _buildInfoRow('Jurusan', _jurusan),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
        ),
        const Text(': ', style: TextStyle(color: AppColors.primary)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPelanggaranRow(int index) {
    final item = _pelanggaranList[index];
    final point = item['point'] as int? ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pelanggaran ${index + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
              if (_pelanggaranList.length > 1)
                IconButton(
                  onPressed: () => _removePelanggaranRow(index),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Dropdown Pelanggaran
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: DropdownButtonFormField<String>(
              initialValue: item['pelanggaranId']?.toString(),
              items:
                  widget.pelanggaranOptions
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p['id'].toString(),
                          child: Text(
                            '${p['kode']} - ${p['nama']} (${p['point']} poin)',
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
              onChanged: (value) => _handlePelanggaranChange(index, value),
              decoration: const InputDecoration(
                labelText: 'Pilih Pelanggaran',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              dropdownColor: Colors.white,
              icon: Icon(Icons.expand_more, color: Colors.grey[600]),
              isExpanded: true,
            ),
          ),

          if (item['pelanggaranId'] != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                // Point Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getPointColor(point).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$point poin',
                    style: TextStyle(
                      color: _getPointColor(point),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                // Jumlah
                const Text('Jumlah: ', style: TextStyle(fontSize: 13)),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () {
                          final currentJumlah =
                              item['jumlahPelanggaran'] as int? ?? 1;
                          if (currentJumlah > 1) {
                            _handleJumlahChange(index, currentJumlah - 1);
                          }
                        },
                        icon: const Icon(Icons.remove, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                      Text(
                        '${item['jumlahPelanggaran'] ?? 1}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        onPressed: () {
                          final currentJumlah =
                              item['jumlahPelanggaran'] as int? ?? 1;
                          _handleJumlahChange(index, currentJumlah + 1);
                        },
                        icon: const Icon(Icons.add, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.tertiary],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Skor',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  '$_totalSkor poin',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.gavel, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  _sanksi,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
