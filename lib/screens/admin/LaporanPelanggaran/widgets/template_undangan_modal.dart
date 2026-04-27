import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../../../../utils/app_colors.dart';

class TemplateUndanganModal extends StatefulWidget {
  final Map<String, dynamic> data;

  const TemplateUndanganModal({super.key, required this.data});

  @override
  State<TemplateUndanganModal> createState() => _TemplateUndanganModalState();
}

class _TemplateUndanganModalState extends State<TemplateUndanganModal> {
  bool _generating = false;
  String _guruBkName = 'Guru BK';
  String _nipGuruBK = '.............................';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('userData') ?? '{}';
      if (userDataString.isNotEmpty) {
        final userData = json.decode(userDataString);
        if (mounted) {
          setState(() {
            _guruBkName = userData['nama_pengguna'] ?? userData['nama'] ?? 'Guru BK';
            _nipGuruBK = userData['nip'] ?? '.............................';
          });
        }
      }
    } catch (e) {
      debugPrint('Error parsing user data: $e');
    }
  }

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(width: 80, child: pw.Text(label, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
        pw.Text(': ', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
        pw.Expanded(child: pw.Text(value, style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
      ],
    );
  }

  Future<void> _generatePDF() async {
    setState(() => _generating = true);
    try {
      final ByteData logoData = await rootBundle.load('assets/images/kop_logo.jpg');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoBytes);

      final data = widget.data;
      final now = DateTime.now();

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // KOP SURAT
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 65, height: 80, child: pw.Image(logoImage)),
                    pw.SizedBox(width: 15),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          pw.Text('PEMERINTAH PROVINSI JAWA TIMUR', style: pw.TextStyle(font: pw.Font.times(), fontSize: 13)),
                          pw.Text('DINAS PENDIDIKAN', style: pw.TextStyle(font: pw.Font.times(), fontSize: 13)),
                          pw.Text('SMK NEGERI 1 DRIYOREJO', style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 14)),
                          pw.Text('Jalan Mirah Delima Kota Baru Driyorejo (KBD), Kabupaten Gresik, Jawa Timur 61177', style: pw.TextStyle(font: pw.Font.times(), fontSize: 10)),
                          pw.Text('Telepon (031) 7580088', style: pw.TextStyle(font: pw.Font.times(), fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Container(
                  width: double.infinity,
                  child: pw.Column(children: [
                    pw.Divider(thickness: 2, height: 2),
                    pw.Divider(thickness: 0.5, height: 2),
                  ]),
                ),
                pw.SizedBox(height: 15),

                // Nomor dan Tanggal
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Nomor : .............................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.Text('Gresik, ....................... ${now.year}', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Hal', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.Text('   : ', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.Text('UNDANGAN WALI PESERTA DIDIK', style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12)),
                  ],
                ),
                pw.SizedBox(height: 25),

                // Yth.
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Yth.', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.Text('   : Bapak / Ibu Wali Peserta Didik', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                  ],
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 30, top: 4, bottom: 4),
                  child: pw.Text((data['namaSiswa'] ?? '-').toUpperCase(), style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 30),
                  child: pw.Text('Di tempat', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                ),
                pw.SizedBox(height: 20),

                // Isi Surat
                pw.Text('Dengan hormat,', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Dengan ini kami mengharap kehadiran Bapak / Ibu untuk memenuhi undangan kami di SMKN 1 Driyorejo - Gresik pada:',
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                ),
                pw.SizedBox(height: 10),

                // Poin-poin undangan
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 20),
                  child: pw.Column(
                    children: [
                      _buildPdfRow('hari / tanggal', '................................................................'),
                      pw.SizedBox(height: 6),
                      _buildPdfRow('pukul', '........................................................ WIB'),
                      pw.SizedBox(height: 6),
                      _buildPdfRow('tempat', 'Kantor BK SMKN 1 Driyorejo – Gresik'),
                      pw.SizedBox(height: 6),
                      _buildPdfRow('keperluan', 'Pembinaan peserta didik bersama orang tua'),
                    ],
                  ),
                ),
                pw.SizedBox(height: 15),

                pw.Text('Untuk kepentingan Putra / Putri Bapak / Ibu yaitu:', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                pw.SizedBox(height: 10),

                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 20),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Container(width: 80, child: pw.Text('nama', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12))),
                          pw.Text(': ', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                          pw.Expanded(child: pw.Text((data['namaSiswa'] ?? '-').toUpperCase(), style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12))),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      _buildPdfRow('kelas', data['jurusan'] ?? '-'),
                      pw.SizedBox(height: 6),
                      _buildPdfRow('NISN', data['nis'] ?? '-'),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // Demikian
                pw.Text(
                  'Demikian surat panggilan ini kami buat, atas perhatiannya diucapkan terima kasih.',
                  style: pw.TextStyle(font: pw.Font.times(), fontSize: 12),
                ),
                pw.SizedBox(height: 15),

                // Catatan
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(width: 20),
                    pw.Text('Catatan:', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                    pw.SizedBox(width: 10),
                    pw.Text('Demi kepentingan peserta didik mohon tidak diwakilkan', style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12, decoration: pw.TextDecoration.underline)),
                  ],
                ),
                pw.SizedBox(height: 35),

                // Signatures
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      children: [
                        pw.Text('Guru BK', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        pw.SizedBox(height: 60),
                        pw.Text(_guruBkName, style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12, decoration: pw.TextDecoration.underline)),
                        pw.SizedBox(height: 4),
                        pw.Text('NIP $_nipGuruBK', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                      ]
                    ),
                    pw.Column(
                      children: [
                        pw.Text('Wali Kelas', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                        pw.SizedBox(height: 60),
                        pw.Text('...........................................', style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 12)),
                        pw.SizedBox(height: 4),
                        pw.Text('NIP .......................................', style: pw.TextStyle(font: pw.Font.times(), fontSize: 12)),
                      ]
                    ),
                  ]
                ),
              ],
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final sanitizedName = (data['namaSiswa'] ?? 'Siswa').replaceAll(RegExp(r'\s+'), '_');
      final fileName = 'Surat_Undangan_${data['nis'] ?? 'NIS'}_$sanitizedName.pdf';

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
          Navigator.of(context).pop(); // close modal
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Surat undangan berhasil di simpan di folder Download',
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
    } catch (err) {
      debugPrint('Error generating PDF: $err');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuat PDF. Silakan coba lagi.'),
            backgroundColor: Color(0xFFef4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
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
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Equivalent of the react modal UI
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
                            'Template Surat Undangan',
                            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.data['namaSiswa'] ?? '-'} - ${widget.data['nis'] ?? '-'}',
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
                child: Column(
                  children: [
                    // Info Pill
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10b981), Color(0xFF34d399)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.mail_outline, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Undangan Wali Peserta Didik',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          )
                        ],
                      ),
                    ),

                    // Grid
                    Row(
                      children: [
                        Expanded(child: _buildInfoCard('NAMA SISWA', widget.data['namaSiswa'] ?? '-')),
                        const SizedBox(width: 12),
                        Expanded(child: _buildInfoCard('NIS / NISN', widget.data['nis'] ?? '-')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _buildInfoCard('KELAS / JURUSAN', widget.data['jurusan'] ?? '-')),
                        const SizedBox(width: 12),
                        Expanded(child: _buildInfoCard('GURU BK', _guruBkName)),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Notice Box
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFFef4444).withValues(alpha: 0.05),
                            const Color(0xFFf87171).withValues(alpha: 0.05)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFef4444).withValues(alpha: 0.2)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Catatan:', style: TextStyle(color: Color(0xFFdc2626), fontSize: 12, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text(
                            'Kolom Tanggal, Waktu (Pukul), dan Nama/NIP Wali Kelas perlu diisi manual setelah dokumen dicetak.',
                            style: TextStyle(color: Color(0xFFb91c1c), fontSize: 13),
                          ),
                        ],
                      ),
                    ),

                    // Determine if generating
                    GestureDetector(
                      onTap: _generating ? null : _generatePDF,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _generating ? const Color(0xFFcbd5e1) : null,
                          gradient: _generating
                              ? null
                              : const LinearGradient(colors: [AppColors.primary, Color(0xFF008bb0)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: _generating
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
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.download, color: Colors.white, size: 20),
                                    SizedBox(width: 10),
                                    Text('Download Template Undangan (PDF)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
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
    );
  }
}
