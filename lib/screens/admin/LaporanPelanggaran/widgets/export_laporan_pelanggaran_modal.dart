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

class ExportLaporanPelanggaranModal extends StatefulWidget {
  final Map<String, dynamic> laporanData;

  const ExportLaporanPelanggaranModal({super.key, required this.laporanData});

  @override
  State<ExportLaporanPelanggaranModal> createState() =>
      _ExportLaporanPelanggaranModalState();
}

class _ExportLaporanPelanggaranModalState
    extends State<ExportLaporanPelanggaranModal> {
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
      final pelanggaranList =
          widget.laporanData['pelanggaranList']
              as List<Map<String, dynamic>>? ??
          [];
      final totalSkor = widget.laporanData['totalSkor'] as int? ?? 0;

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
                    'LAPORAN PELANGGARAN SISWA',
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

                // Student Info
                _buildPdfRow('NIS', widget.laporanData['nis'] ?? '-'),
                _buildPdfRow(
                  'Nama Siswa',
                  widget.laporanData['namaSiswa'] ?? '-',
                ),
                _buildPdfRow('Jurusan', widget.laporanData['jurusan'] ?? '-'),
                _buildPdfRow(
                  'Jumlah Pelanggaran',
                  widget.laporanData['jumlahPelanggaran'] ?? '-',
                ),
                _buildPdfRow('Total Skor', '$totalSkor'),
                _buildPdfRow('Sanksi', widget.laporanData['hukuman'] ?? '-'),

                pw.SizedBox(height: 20),

                // Pelanggaran Table
                pw.Text(
                  'Daftar Pelanggaran',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 10),

                // Table
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black),
                  children: [
                    // Header
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.grey200,
                      ),
                      children: [
                        _buildTableHeaderCell('No'),
                        _buildTableHeaderCell('Jenis Pelanggaran'),
                        _buildTableHeaderCell('Point'),
                        _buildTableHeaderCell('Jumlah'),
                        _buildTableHeaderCell('Total Skor'),
                      ],
                    ),
                    // Body
                    ...pelanggaranList.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return pw.TableRow(
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.white,
                        ),
                        children: [
                          _buildTableCell('${index + 1}'),
                          _buildTableCell(
                            item['jenisPelanggaran'] ?? '-',
                            align: pw.TextAlign.left,
                          ),
                          _buildTableCell('${item['point'] ?? 0}'),
                          _buildTableCell('${item['jumlahPelanggaran'] ?? 1}'),
                          _buildTableCell('${item['totalSkor'] ?? 0}'),
                        ],
                      );
                    }),
                    // Total Row
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.grey200,
                      ),
                      children: [
                        _buildTableCell(''),
                        _buildTableCell(
                          'Total',
                          fontWeight: pw.FontWeight.bold,
                          align: pw.TextAlign.right,
                        ),
                        _buildTableCell(''),
                        _buildTableCell(''),
                        _buildTableCell(
                          '$totalSkor',
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ],
                    ),
                  ],
                ),

                pw.SizedBox(height: 40),

                // Signature section
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.SizedBox(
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
          'Laporan_Pelanggaran_${nis}_${DateTime.now().millisecondsSinceEpoch}.pdf';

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

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 140,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 11,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(
            ': ',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.black),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 11,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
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

  pw.Widget _buildTableCell(
    String text, {
    pw.FontWeight? fontWeight,
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: fontWeight,
          color: PdfColors.black,
        ),
        textAlign: align,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pelanggaranList =
        widget.laporanData['pelanggaranList'] as List<Map<String, dynamic>>? ??
        [];
    final totalSkor = widget.laporanData['totalSkor'] as int? ?? 0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.accent1],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                // Handle Bar
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Export Laporan PDF',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${widget.laporanData['namaSiswa']} - ${widget.laporanData['nis']}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Preview Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Preview
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFf8fafc),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFe2e8f0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Preview Laporan',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildPreviewRow(
                          'NIS',
                          widget.laporanData['nis'] ?? '-',
                        ),
                        _buildPreviewRow(
                          'Nama',
                          widget.laporanData['namaSiswa'] ?? '-',
                        ),
                        _buildPreviewRow(
                          'Jurusan',
                          widget.laporanData['jurusan'] ?? '-',
                        ),
                        _buildPreviewRow(
                          'Pelanggaran',
                          '${pelanggaranList.length} jenis',
                        ),
                        _buildPreviewRow('Total Skor', '$totalSkor'),
                        _buildPreviewRow(
                          'Sanksi',
                          widget.laporanData['hukuman'] ?? '-',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pelanggaran List Preview
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFe2e8f0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daftar Pelanggaran',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (pelanggaranList.isEmpty)
                          const Text(
                            'Tidak ada data pelanggaran',
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          )
                        else
                          ...pelanggaranList.take(3).map((item) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFf8fafc),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['jenisPelanggaran'] ?? '-',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${item['totalSkor']}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        if (pelanggaranList.length > 3)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '+ ${pelanggaranList.length - 3} pelanggaran lainnya',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFf1f5f9),
                      foregroundColor: Colors.grey[700],
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () => _downloadPdf(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[300],
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Memproses...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                            : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.download_outlined, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Download PDF',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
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
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ),
          const Text(': ', style: TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
