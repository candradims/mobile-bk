import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../../utils/app_colors.dart';

class ExportLaporanBimbinganModal extends StatefulWidget {
  final Map<String, dynamic> laporanData;

  const ExportLaporanBimbinganModal({super.key, required this.laporanData});

  @override
  State<ExportLaporanBimbinganModal> createState() =>
      _ExportLaporanBimbinganModalState();
}

class _ExportLaporanBimbinganModalState
    extends State<ExportLaporanBimbinganModal> {
  bool _isLoading = false;
  String _userName = 'Administrator';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData') ?? '{}';
    final userData = json.decode(userDataString);
    setState(() {
      _userName = userData['nama'] ?? 'Administrator';
    });
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    final months = [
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
    return '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
  }

  Future<void> _downloadPdf(BuildContext context) async {
    setState(() => _isLoading = true);

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final ByteData logoData = await rootBundle.load('assets/images/kop_logo.jpg');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoBytes);

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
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

                // Header
                pw.Center(
                  child: pw.Text(
                    'LAPORAN BIMBINGAN KONSELING',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text(
                    'Tanggal Cetak: ${_getCurrentDate()}',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.black),
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Container(
                  height: 2,
                  color: PdfColors.black,
                ),
                pw.SizedBox(height: 24),

                // Data Table
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(120),
                    1: const pw.FlexColumnWidth(),
                  },
                  children: [
                    // Header
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.grey200,
                      ),
                      children: [
                        _buildTableHeaderCell('Field'),
                        _buildTableHeaderCell('Keterangan'),
                      ],
                    ),
                    _buildTableRow('Tanggal', widget.laporanData['tanggal'] ?? '-'),
                    _buildTableRow('NIS', widget.laporanData['nis'] ?? '-'),
                    _buildTableRow('Nama Siswa', widget.laporanData['namaSiswa'] ?? '-'),
                    _buildTableRow('Jurusan', widget.laporanData['jurusan'] ?? '-'),
                    _buildTableRow('Nama Konselor', widget.laporanData['namaKonselor'] ?? '-'),
                    _buildTableRow('Jenis Bimbingan', widget.laporanData['jenis'] ?? '-'),
                    _buildTableRow('Isi Bimbingan', widget.laporanData['isi'] ?? '-'),
                    _buildTableRow('Tindakan', widget.laporanData['tindakan'] ?? '-'),
                  ],
                ),

                pw.SizedBox(height: 40),

                // Signature section
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Container(
                    width: 150,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'Tanda tangan',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.black,
                          ),
                        ),
                        pw.SizedBox(height: 50),
                        pw.Container(
                          width: 120,
                          height: 1,
                          color: PdfColors.black,
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          _userName,
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                pw.Spacer(),

                // Footer
                pw.Center(
                  child: pw.Text(
                    'Sistem Informasi Bimbingan Konseling - SI-BK',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
                  ),
                ),
              ],
            );
          },
        ),
      );

      // Generate filename
      final nis = widget.laporanData['nis'] ?? 'unknown';
      final fileName =
          'Laporan_Bimbingan_${nis}_${DateTime.now().millisecondsSinceEpoch}.pdf';

      // Save PDF to Downloads folder
      final pdfBytes = await pdf.save();

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }
      if (downloadsDir == null) {
        throw Exception('Gagal mengakses folder Download');
      }

      final filePath = '${downloadsDir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pdfBytes);

      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Laporan berhasil disimpan di folder Download',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        navigator.pop();
      }
    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Gagal mengunduh laporan: $e'),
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

  pw.Widget _buildTableHeaderCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.TableRow _buildTableRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black,
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            value,
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.black,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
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
                  child: const Icon(
                    Icons.download,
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
                        'Export Laporan',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Preview dan export laporan bimbingan',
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

          // Preview Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFe2e8f0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    const Center(
                      child: Text(
                        'LAPORAN BIMBINGAN KONSELING',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'Tanggal Cetak: ${_getCurrentDate()}',
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 2,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Data Table
                    _buildPreviewRow(
                      'Tanggal',
                      widget.laporanData['tanggal'] ?? '-',
                    ),
                    _buildPreviewRow('NIS', widget.laporanData['nis'] ?? '-'),
                    _buildPreviewRow(
                      'Nama Siswa',
                      widget.laporanData['namaSiswa'] ?? '-',
                    ),
                    _buildPreviewRow(
                      'Jurusan',
                      widget.laporanData['jurusan'] ?? '-',
                    ),
                    _buildPreviewRow(
                      'Nama Konselor',
                      widget.laporanData['namaKonselor'] ?? '-',
                    ),
                    _buildPreviewRow(
                      'Jenis Bimbingan',
                      widget.laporanData['jenis'] ?? '-',
                    ),

                    const SizedBox(height: 12),
                    _buildPreviewSection(
                      'Isi Bimbingan',
                      widget.laporanData['isi'] ?? '-',
                    ),
                    const SizedBox(height: 12),
                    _buildPreviewSection(
                      'Tindakan',
                      widget.laporanData['tindakan'] ?? '-',
                    ),

                    const SizedBox(height: 24),

                    // Footer
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'Tanda tangan',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 40),
                          Container(
                            width: 120,
                            height: 1,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _userName,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        'Sistem Informasi Bimbingan Konseling - SI-BK',
                        style: TextStyle(color: Colors.grey[400], fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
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
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _downloadPdf(context),
                    icon:
                        _isLoading
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.download, size: 18),
                    label: Text(
                      _isLoading ? 'Mengunduh...' : 'Unduh',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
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

  Widget _buildPreviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: AppColors.primary, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.primary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label:',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFf8fafc),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFe2e8f0)),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
