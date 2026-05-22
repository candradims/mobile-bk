import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class HistoriKonselingScreen extends StatefulWidget {
  const HistoriKonselingScreen({super.key});

  @override
  State<HistoriKonselingScreen> createState() => _HistoriKonselingScreenState();
}

class _HistoriKonselingScreenState extends State<HistoriKonselingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  DateTime? _filterStart;
  String _filterJenis = '';
  List<String> _jenisOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _historiData = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
    } catch (e) {
      return '';
    }
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);
      final penggunaId = userData['id_pengguna'];

      if (penggunaId == null) {
        debugPrint('User ID tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Get orang tua info berdasarkan pengguna_id
      final orangTuaRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua/pengguna/$penggunaId'),
        headers: headers,
      );

      dynamic orangTuaData;
      int? siswaId;
      dynamic siswaInfo;

      if (orangTuaRes.statusCode == 200) {
        orangTuaData = json.decode(orangTuaRes.body);
        siswaId = orangTuaData['data']?['siswa_id'];
        siswaInfo = orangTuaData['data']?['siswa'];
      }

      if (siswaId == null) {
        debugPrint('Siswa ID tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      // Fetch bimbingan berdasarkan siswa_id
      final bimbinganRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/bimbingan/siswa/$siswaId'),
        headers: headers,
      );

      if (bimbinganRes.statusCode != 200) {
        debugPrint('Gagal mengambil data bimbingan');
        setState(() => _isLoading = false);
        return;
      }

      final bimbinganData = json.decode(bimbinganRes.body);

      // Transform data untuk tampilan
      final List<dynamic> dataList = bimbinganData['data'] ?? [];
      final transformedData =
          dataList.map((item) {
            final siswa = item['siswa'] ?? {};

            return {
              'id': item['id_bimbingan'],
              'date': _formatDate(item['tanggal']),
              'originalDate': item['tanggal']?.toString().split('T')[0] ?? '',
              'nis': siswa['nis'] ?? siswaInfo?['nis'] ?? '',
              'namaSiswa':
                  siswa['nama_siswa'] ?? siswaInfo?['nama_siswa'] ?? '',
              'jurusan': siswa['jurusan'] ?? siswaInfo?['jurusan'] ?? '-',
              'namaKonselor': item['nama_konselor'] ?? '-',
              'jenis': item['jenis'] ?? '-',
              'isi': item['isi'] ?? '-',
              'tindakan': item['tindakan'] ?? '-',
              'suratHomeVisit': item['surat_home_visit'],
              '_sortDate': item['updated_at'] ?? item['created_at'] ?? item['tanggal'] ?? '',
            };
          }).toList()
          ..sort((a, b) {
            final dateA = DateTime.tryParse(a['_sortDate'] ?? '') ?? DateTime(2000);
            final dateB = DateTime.tryParse(b['_sortDate'] ?? '') ?? DateTime(2000);
            return dateB.compareTo(dateA); // DESC: terbaru di atas
          });

      setState(() {
        _historiData = List<Map<String, dynamic>>.from(transformedData);
        _extractJenisOptions();
      });
    } catch (e) {
      debugPrint('Error fetching data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Extract unique jenis values from histori data
  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _historiData) {
      final jenis = item['jenis']?.toString().trim() ?? '';
      if (jenis.isNotEmpty && jenis != '-') {
        uniqueJenis.add(jenis);
      }
    }
    _jenisOptions = uniqueJenis.toList()..sort();
  }

  void _handleRefresh() {
    setState(() {
      _searchController.clear();
      _searchTerm = '';
      _filterStart = null;
      _filterJenis = '';
      _currentPage = 1;
    });
    _fetchData();
  }

  List<Map<String, dynamic>> get _filteredData {
    return _historiData.where((item) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          (item['jenis']?.toString().toLowerCase().contains(
                _searchTerm.toLowerCase(),
              ) ??
              false) ||
          (item['namaKonselor']?.toString().toLowerCase().contains(
                _searchTerm.toLowerCase(),
              ) ??
              false);

      bool matchesStart = true;
      if (_filterStart != null && item['originalDate'] != null) {
        final itemDate = DateTime.tryParse(item['originalDate']);
        if (itemDate != null) {
          matchesStart =
              itemDate.isAfter(_filterStart!) ||
              itemDate.isAtSameMomentAs(_filterStart!);
        }
      }

      // Filter by jenis
      final matchesJenis =
          _filterJenis.isEmpty || item['jenis'] == _filterJenis;

      return matchesSearch && matchesStart && matchesJenis;
    }).toList();
  }

  int get _totalPages =>
      (_filteredData.length / _itemsPerPage)
          .ceil()
          .clamp(1, double.infinity)
          .toInt();

  List<Map<String, dynamic>> get _currentPageData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    return _filteredData.skip(startIndex).take(_itemsPerPage).toList();
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterStart ?? DateTime.now(),
      firstDate: DateTime(2020),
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
        _filterStart = picked;
        _currentPage = 1;
      });
    }
  }

  Widget _buildJenisDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color:
            _filterJenis.isNotEmpty
                ? AppColors.secondary.withValues(alpha: 0.1)
                : const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              _filterJenis.isNotEmpty
                  ? AppColors.secondary
                  : const Color(0xFFe2e8f0),
          width: 2,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _filterJenis.isEmpty ? null : _filterJenis,
          hint: Text(
            'Semua Jenis',
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
          ),
          icon: Icon(
            Icons.keyboard_arrow_down,
            color:
                _filterJenis.isNotEmpty
                    ? AppColors.secondary
                    : Colors.grey[400],
            size: 20,
          ),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Semua Jenis', style: TextStyle(fontSize: 12)),
            ),
            ..._jenisOptions.map(
              (jenis) => DropdownMenuItem(
                value: jenis,
                child: Text(
                  jenis,
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged:
              (value) => setState(() {
                _filterJenis = value ?? '';
                _currentPage = 1;
              }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Histori Bimbingan',
      child: Column(
        children: [
          // Statistics Cards
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildStatisticsCards(),
          ),

          // Search & Filter Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSearchFilterSection(),
          ),

          // Content List
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                      ),
                    )
                    : _buildContentList(),
          ),

          // Pagination
          if (!_isLoading && _filteredData.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.psychology,
            label: 'Total Konseling',
            value: '${_historiData.length}',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.filter_list,
            label: 'Data Terfilter',
            value: '${_filteredData.length}',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFf1f5f9), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.secondary, AppColors.tertiary],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search field
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchTerm = value;
                _currentPage = 1;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari Jenis atau Nama Konselor...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
              filled: true,
              fillColor: const Color(0xFFf8fafc),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFe2e8f0),
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFe2e8f0),
                  width: 2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.secondary,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Date filters and refresh button
          Row(
            children: [
              Expanded(
                child: _buildDateButton(
                  onTap: () => _selectDate(context, true),
                  text:
                      _filterStart != null
                          ? '${_filterStart!.day}/${_filterStart!.month}/${_filterStart!.year}'
                          : 'Tanggal',
                  hasValue: _filterStart != null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _buildJenisDropdown()),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _handleRefresh,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.secondary, AppColors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }



  Widget _buildDateButton({
    required VoidCallback onTap,
    required String text,
    required bool hasValue,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color:
              hasValue
                  ? AppColors.secondary.withValues(alpha: 0.1)
                  : const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasValue ? AppColors.secondary : const Color(0xFFe2e8f0),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 16,
              color: hasValue ? AppColors.secondary : Colors.grey[400],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: hasValue ? AppColors.secondary : Colors.grey[500],
                  fontSize: 12,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentList() {
    if (_currentPageData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey[200]!, Colors.grey[300]!],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off, size: 40, color: Colors.grey[500]),
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada data',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Data histori konseling anak tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _currentPageData.length,
      itemBuilder: (context, index) {
        final item = _currentPageData[index];
        final startIndex = (_currentPage - 1) * _itemsPerPage;
        return _buildKonselingCard(item, startIndex + index + 1);
      },
    );
  }

  Widget _buildKonselingCard(Map<String, dynamic> item, int number) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFe2e8f0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.secondary, width: 4),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '#$number',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      item['date'] ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    item['jenis'] ?? '-',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey[200]),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Two columns: NIS/JURUSAN | NAMA SISWA/KONSELOR
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabelValue('NIS', item['nis'] ?? '-'),
                          const SizedBox(height: 12),
                          _buildLabelValue(
                            'JURUSAN',
                            item['jurusan'] ?? '-',
                            valueColor: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabelValue(
                            'NAMA SISWA',
                            item['namaSiswa'] ?? '-',
                          ),
                          const SizedBox(height: 12),
                          _buildLabelValue(
                            'KONSELOR',
                            item['namaKonselor'] ?? '-',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Divider(height: 1, color: Colors.grey[200]),
                const SizedBox(height: 16),

                // ISI KONSELING
                _buildLabelValue('ISI KONSELING', ''),
                const SizedBox(height: 4),
                Text(
                  item['isi'] ?? '-',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF334155),
                    height: 1.4,
                  ),
                ),

                // TINDAKAN
                if ((item['tindakan'] ?? '').toString().isNotEmpty &&
                    item['tindakan'] != '-') ...[
                  const SizedBox(height: 16),
                  _buildLabelValue('TINDAKAN', ''),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: const Border(
                        left: BorderSide(color: AppColors.secondary, width: 3),
                      ),
                    ),
                    child: Text(
                      item['tindakan'] ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],

                // Surat Home Visit
                _buildSuratHomeVisitSection(item),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDocument(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final url = ApiConfig.fixUrl(path);
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening document: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka dokumen'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _downloadDocument(String? path, String nis) async {
    if (path == null || path.isEmpty) return;
    
    try {
      final url = ApiConfig.fixUrl(path);
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        Directory? downloadDir;
        if (Platform.isAndroid) {
          downloadDir = Directory('/storage/emulated/0/Download');
          if (!await downloadDir.exists()) {
            downloadDir = await getExternalStorageDirectory();
          }
        } else {
          downloadDir = await getApplicationDocumentsDirectory();
        }

        if (downloadDir != null) {
          final fileName = 'Surat_Home_Visit_$nis.pdf';
          final filePath = '${downloadDir.path}/$fileName';
          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Surat home visit berhasil di simpan di folder Download',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Color(0xFF10b981),
                duration: Duration(seconds: 4),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error downloading document: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengunduh dokumen. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildSuratHomeVisitSection(Map<String, dynamic> item) {
    final hasSuratHomeVisit =
        item['suratHomeVisit'] != null &&
        item['suratHomeVisit'].toString().isNotEmpty;

    if (!hasSuratHomeVisit) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 16),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFecfdf5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFa7f3d0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF10b981),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Surat Home Visit',
                  style: TextStyle(
                    color: Color(0xFF065f46),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dokumen telah tersedia',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () => _openDocument(item['suratHomeVisit']?.toString()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10b981),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility_outlined, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Lihat',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _downloadDocument(
                  item['suratHomeVisit']?.toString(),
                  item['nis'] ?? '',
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.download_outlined, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Unduh',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabelValue(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[500],
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        if (value.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: valueColor ?? const Color(0xFF1e293b),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPagination() {
    final startIndex = (_currentPage - 1) * _itemsPerPage + 1;
    final endIndex = (_currentPage * _itemsPerPage).clamp(
      0,
      _filteredData.length,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFf1f5f9), width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$startIndex - $endIndex dari ${_filteredData.length}',
            style: const TextStyle(color: Color(0xFF334155), fontSize: 12),
          ),
          Row(
            children: [
              _buildPageButton('Prev', _currentPage > 1, () {
                setState(() => _currentPage--);
              }),
              const SizedBox(width: 8),
              ...List.generate(_totalPages.clamp(0, 5), (index) {
                final pageNum = index + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _buildPageButton(
                    '$pageNum',
                    true,
                    () => setState(() => _currentPage = pageNum),
                    isActive: _currentPage == pageNum,
                  ),
                );
              }),
              const SizedBox(width: 8),
              _buildPageButton('Next', _currentPage < _totalPages, () {
                setState(() => _currentPage++);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPageButton(
    String text,
    bool enabled,
    VoidCallback onPressed, {
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient:
              isActive || (enabled && text != 'Prev' && text != 'Next')
                  ? const LinearGradient(
                    colors: [AppColors.secondary, AppColors.tertiary],
                  )
                  : null,
          color:
              isActive ? null : (enabled ? Colors.grey[200] : Colors.grey[100]),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            color:
                isActive
                    ? Colors.white
                    : (enabled ? Colors.grey[700] : Colors.grey[400]),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
