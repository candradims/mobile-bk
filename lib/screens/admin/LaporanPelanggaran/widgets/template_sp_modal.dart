import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../../../../utils/api_config.dart';
import '../../../../utils/app_colors.dart';

class TemplateSPModal extends StatefulWidget {
  final Map<String, dynamic> data;

  const TemplateSPModal({super.key, required this.data});

  @override
  State<TemplateSPModal> createState() => _TemplateSPModalState();
}

class _TemplateSPModalState extends State<TemplateSPModal> {
  Map<String, dynamic>? _orangTuaData;
  bool _loading = false;
  bool _generating = false;
  String _guruBkName = 'Guru BK';

  @override
  void initState() {
    super.initState();
    _fetchOrangTuaData();
  }

  Future<void> _fetchOrangTuaData() async {
    final siswaId = widget.data['siswaId'];
    if (siswaId == null) return;

    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final userDataString = prefs.getString('userData') ?? '{}';
      if (userDataString.isNotEmpty) {
        final userData = json.decode(userDataString);
        _guruBkName = userData['nama_pengguna'] ?? userData['nama'] ?? 'Guru BK';
      }

      final token = prefs.getString('authToken') ?? '';
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua/siswa/$siswaId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      final result = json.decode(response.body);
      if (response.statusCode == 200 &&
          result['success'] == true &&
          result['data'] != null) {
        if (mounted) {
          setState(() => _orangTuaData = result['data']);
        }
      }
    } catch (e) {
      debugPrint('Error fetching orang tua data: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _getSPNumber(String? sanksi) {
    if (sanksi == null) return 0;
    final h = sanksi.toLowerCase();
    if (h.contains('surat peringatan 3') || h.contains('sp 3')) return 3;
    if (h.contains('surat peringatan 2') || h.contains('sp 2')) return 2;
    if (h.contains('surat peringatan 1') || h.contains('sp 1')) return 1;
    return 0;
  }

  Future<void> _generatePDF() async {
    setState(() => _generating = true);
    try {
      final ByteData logoData = await rootBundle.load(
        'assets/images/kop_logo.jpg',
      );
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoBytes);

      final data = widget.data;
      final spNumber = _getSPNumber(data['hukuman']?.toString());
      final now = DateTime.now();
      final bulanIndonesia = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      final pelanggaranList =
          data['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(25 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return [
              // KOP SURAT
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Logo
                  pw.Container(
                    width: 65,
                    height: 80,
                    child: pw.Image(logoImage),
                  ),
                  pw.SizedBox(width: 15),
                  // Text Kop
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'PEMERINTAH PROVINSI JAWA TIMUR',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 14),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'DINAS PENDIDIKAN',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 14),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'SMK NEGERI 1 DRIYOREJO',
                          style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 16),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'Jalan Mirah Delima Kota Baru Driyorejo (KBD), Kabupaten Gresik, Jawa Timur 61177',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 9),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'Telepon (031) 7580088',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              // Garis Kop (Double line: Thick then thin)
              pw.Container(
                width: double.infinity,
                child: pw.Column(
                  children: [
                    pw.Divider(thickness: 2.5, height: 2.5, color: PdfColors.black),
                    pw.Divider(thickness: 0.8, height: 1.5, color: PdfColors.black),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // TITLE
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'SURAT PERNYATAAN SP-${spNumber > 0 ? spNumber : ''}',
                      style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 14),
                    ),
                    pw.SizedBox(height: 1),
                    pw.Container(width: 180, child: pw.Divider(thickness: 1.5, color: PdfColors.black)),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // IDENTITAS
              pw.Text('Yang bertanda tangan di bawah ini:', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
              pw.SizedBox(height: 6),

              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 0),
                child: pw.Column(
                  children: [
                    _buildPdfLabelValue('Nama', ': ${data['namaSiswa'] ?? '............................................................'}'),
                    pw.SizedBox(height: 6),
                    _buildPdfLabelValue('Kelas', ': ${data['jurusan'] ?? '............................................................'}'),
                    pw.SizedBox(height: 6),
                    _buildPdfLabelValue('Nomor Induk', ': ${data['nis'] ?? '............................................................'}'),
                    pw.SizedBox(height: 6),
                    _buildPdfLabelValue('Nama Orang Tua', ': ${(_orangTuaData?['nama_ayah']?.toString().isNotEmpty == true && _orangTuaData?['nama_ayah'] != '-') ? _orangTuaData!['nama_ayah'] : (_orangTuaData?['nama_ibu']?.toString().isNotEmpty == true && _orangTuaData?['nama_ibu'] != '-' ? _orangTuaData!['nama_ibu'] : '............................................................')}'),
                    pw.SizedBox(height: 6),
                    _buildPdfLabelValue('Alamat Orang Tua / Telp.', ': ${(_orangTuaData?['alamat']?.toString().isNotEmpty == true && _orangTuaData?['alamat'] != '-') ? _orangTuaData!['alamat'] : '............................................................'} / ${(_orangTuaData?['telepon']?.toString().isNotEmpty == true && _orangTuaData?['telepon'] != '-') ? _orangTuaData!['telepon'] : '............................................................'}'),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // ISI PERNYATAAN
              pw.Text('Menyatakan bahwa saya melanggar tata tertib sekolah, yaitu:', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
              pw.SizedBox(height: 6),

              // DAFTAR PELANGGARAN
              ...pelanggaranList.asMap().entries.map((entry) {
                final idx = entry.key;
                final p = entry.value;
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(width: 15, child: pw.Text('${idx + 1}.', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
                      pw.Expanded(
                        child: pw.Text(
                          '${p['jenisPelanggaran']}',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              pw.SizedBox(height: 6),

              // SANKSI
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 20),
                child: pw.Text(
                  'Sehubungan dengan pelanggaran tersebut, maka saya bersedia diberikan sanksi berupa:',
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 20),
                child: pw.Text(
                  '.' * 150,
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                  maxLines: 1,
                ),
              ),
              pw.SizedBox(height: 6),

              // KESANGGUPAN
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 20),
                child: pw.Text(
                  'Bila di kemudian hari saya melanggar tata tertib sekolah, maka saya sanggup menerima sanksi dari sekolah, yaitu:',
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(width: 35, child: pw.Text('1.', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
                  pw.SizedBox(width: 5),
                  pw.Expanded(child: pw.Text('.' * 140, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12), maxLines: 1)),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(width: 35, child: pw.Text('2.', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
                  pw.SizedBox(width: 5),
                  pw.Expanded(child: pw.Text('.' * 140, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12), maxLines: 1)),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(width: 35, child: pw.Text('3.', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
                  pw.SizedBox(width: 5),
                  pw.Expanded(child: pw.Text('.' * 140, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12), maxLines: 1)),
                ],
              ),
              pw.SizedBox(height: 10),

              // PENUTUP
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 20),
                child: pw.Text(
                  'Demikian surat pernyataan ini saya buat tanpa ada paksaan dari pihak manapun dan telah saya pertimbangkan dengan sebaik-baiknya.',
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 25),

              // MENGETAHUI & SIGNATURES AREA
              // DATE
              pw.Row(
                children: [
                  pw.Expanded(child: pw.SizedBox()), // Kolom kiri kosong
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 30),
                      child: pw.Text('Gresik, ${now.day} ${bulanIndonesia[now.month - 1]} ${now.year}', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              
              // SIGNATURES ROW 1: Orang Tua & Siswa
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Kolom Kiri: Orang Tua
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Mengetahui,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        pw.SizedBox(height: 2),
                        pw.Text('Orang Tua Siswa,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        pw.SizedBox(height: 60),
                        pw.Container(width: 150, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                      ],
                    ),
                  ),
                  // Kolom Kanan: Siswa
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 30),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Yang membuat pernyataan,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                          pw.SizedBox(height: 2),
                          pw.Text('Siswa,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                          
                          if (spNumber >= 3) ...[
                            pw.SizedBox(height: 10),
                            pw.Container(
                              width: 50,
                              height: 35,
                              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black, width: 0.8)),
                              child: pw.Center(
                                child: pw.Column(
                                  mainAxisAlignment: pw.MainAxisAlignment.center,
                                  children: [
                                    pw.Text('Materai', style: pw.TextStyle(font: pw.Font.times(), fontSize: 8)),
                                    pw.Text('10000', style: pw.TextStyle(font: pw.Font.times(), fontSize: 8)),
                                  ],
                                ),
                              ),
                            ),
                            pw.SizedBox(height: 15),
                          ] else ...[
                            pw.SizedBox(height: 60),
                          ],
                          
                          pw.Container(width: 150, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                          pw.SizedBox(height: 2),
                          pw.Text('NIS ....................................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              
              pw.SizedBox(height: 20),
              
              // SIGNATURES ROW 2: Tim Tata Tertib & Wali Kelas
              pw.Center(
                child: pw.Text('Mengetahui,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Kolom Kiri: Tim Tata Tertib
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Tim Tata Tertib Kesiswaan,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        pw.SizedBox(height: 60),
                        pw.Container(width: 150, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                        pw.SizedBox(height: 2),
                        pw.Text('NIP. ....................................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                      ],
                    ),
                  ),
                  // Kolom Kanan: Wali Kelas
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 30),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Wali Kelas ........................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                          pw.SizedBox(height: 60),
                          pw.Container(width: 150, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                          pw.SizedBox(height: 2),
                          pw.Text('NIP. ....................................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              // SIGNATURES ROW 3: Kepala Sekolah
              pw.Center(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Menyetujui,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.SizedBox(height: 2),
                    pw.Text('Kepala SMK Negeri 1 Driyorejo', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.SizedBox(height: 60),
                    pw.Text('NUNUK ISDANTI, S.Pd., M.Pd.', style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12)),
                    pw.Container(width: 175, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                    pw.SizedBox(height: 2),
                    pw.Text('NIP 197905242007012010', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                  ],
                ),
              ),
            ];
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final namaSiswa = (data['namaSiswa'] ?? 'siswa').toString().replaceAll(
        RegExp(r'\s+'),
        '_',
      );
      final fileName =
          'Surat_Peringatan_${spNumber}_${data['nis']}_$namaSiswa.pdf';

      // Save directly to Downloads folder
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
        final filePath = '${downloadDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(pdfBytes);

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Surat peringatan berhasil di simpan di folder Download',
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
    } catch (e) {
      debugPrint('PDF generation error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuat PDF. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  pw.Widget _buildPdfLabelValue(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 140, // Lebar yang pas untuk menampung "Alamat Orang Tua / Telp."
          child: pw.Text(
            label,
            style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final spNumber = _getSPNumber(data['hukuman']?.toString());
    final pelanggaranList = data['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

    Color badgeGradientStart;
    Color badgeGradientEnd;
    String badgeText;
    if (spNumber >= 3) {
      badgeGradientStart = const Color(0xFFef4444);
      badgeGradientEnd = const Color(0xFFf87171);
      badgeText = 'Surat Peringatan ke-$spNumber';
    } else if (spNumber >= 2) {
      badgeGradientStart = const Color(0xFFf59e0b);
      badgeGradientEnd = const Color(0xFFfbbf24);
      badgeText = 'Surat Peringatan ke-$spNumber';
    } else if (spNumber == 1) {
      badgeGradientStart = const Color(0xFF3b82f6);
      badgeGradientEnd = const Color(0xFF60a5fa);
      badgeText = 'Surat Peringatan ke-$spNumber';
    } else {
      badgeGradientStart = const Color(0xFF3b82f6);
      badgeGradientEnd = const Color(0xFF60a5fa);
      badgeText = 'Peringatan Lisan';
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        type: MaterialType.card,
        elevation: 0,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 650),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, Color(0xFF008bb0)], // primary to accent1
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Template Surat Peringatan',
                            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${data['namaSiswa'] ?? '-'} - ${data['nis'] ?? '-'}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              _loading
                  ? const Padding(
                      padding: EdgeInsets.all(40.0),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.secondary),
                            SizedBox(height: 12),
                            Text('Memuat data...', style: TextStyle(color: Color(0xFF64748b))),
                          ],
                        ),
                      ),
                    )
                  : Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // SP Type Badge
                            Container(
                              margin: const EdgeInsets.only(bottom: 24),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [badgeGradientStart, badgeGradientEnd],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4)),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.description_outlined, color: Colors.white, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    badgeText,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                  )
                                ],
                              ),
                            ),

                            // Grid
                            Row(
                              children: [
                                Expanded(child: _buildInfoCard('NAMA SISWA', data['namaSiswa'] ?? '-')),
                                const SizedBox(width: 12),
                                Expanded(child: _buildInfoCard('NIS', data['nis'] ?? '-')),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _buildInfoCard('JURUSAN', data['jurusan'] ?? '-')),
                                const SizedBox(width: 12),
                                Expanded(child: _buildInfoCard('TOTAL SKOR', '${data['totalSkor'] ?? 0}')),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _buildInfoCard('SANKSI', data['hukuman'] ?? '-')),
                                const SizedBox(width: 12),
                                Expanded(child: _buildInfoCard('GURU BK', _guruBkName)),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Orang Tua Info
                            if (_orangTuaData != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 20),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF00bfca).withValues(alpha: 0.05),
                                      const Color(0xFF035b71).withValues(alpha: 0.05)
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFF00bfca).withValues(alpha: 0.2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Text('DATA ORANG TUA/WALI', style: TextStyle(color: Color(0xFF64748b), fontSize: 11, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${_orangTuaData!['nama_ayah'] ?? _orangTuaData!['nama_ibu'] ?? '-'} — ${_orangTuaData!['telepon'] ?? '-'}',
                                      style: const TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),

                            // Pelanggaran Summary
                            Container(
                              margin: const EdgeInsets.only(bottom: 24),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFf8fafc),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFe2e8f0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text('DAFTAR PELANGGARAN (${pelanggaranList.length})', style: const TextStyle(color: Color(0xFF64748b), fontSize: 11, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxHeight: 150),
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: pelanggaranList.length,
                                      separatorBuilder: (_, __) => Divider(color: Colors.grey[200], height: 1),
                                      itemBuilder: (context, index) {
                                        final p = pelanggaranList[index];
                                        final point = p['point'] ?? 0;
                                        final jumlah = p['jumlahPelanggaran'] ?? 1;
                                        final total = p['totalSkor'] ?? (point * jumlah);
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 6),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${index + 1}. ${p['jenisPelanggaran'] ?? '-'}',
                                                  style: const TextStyle(color: Color(0xFF334155), fontSize: 13),
                                                ),
                                              ),
                                              Text(
                                                '$point × $jumlah = $total',
                                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Generate Button
                            GestureDetector(
                              onTap: (_generating || spNumber == 0) ? null : _generatePDF,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                decoration: BoxDecoration(
                                  color: (_generating || spNumber == 0) ? const Color(0xFFcbd5e1) : null,
                                  gradient: (_generating || spNumber == 0)
                                      ? null
                                      : const LinearGradient(colors: [AppColors.primary, Color(0xFF008bb0)]),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: (_generating || spNumber == 0)
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: AppColors.primary.withValues(alpha: 0.3),
                                            blurRadius: 20,
                                            offset: const Offset(0, 6),
                                          )
                                        ],
                                ),
                                child: Center(
                                  child: _generating
                                      ? const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                                            SizedBox(width: 10),
                                            Text('Membuat PDF...', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                          ],
                                        )
                                      : spNumber == 0
                                          ? const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.description_outlined, color: Colors.white, size: 20),
                                                SizedBox(width: 10),
                                                Text('Hanya Peringatan Lisan (Tidak Ada SP)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                              ],
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.download, color: Colors.white, size: 20),
                                                const SizedBox(width: 10),
                                                Text('Download Surat Peringatan ke-$spNumber (PDF)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
               fontSize: 11,
              color: Color(0xFF64748b),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
