import '../../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:excel/excel.dart' as xl;
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../../../utils/app_colors.dart';

class ImportDataWaliKelasModal extends StatefulWidget {
  const ImportDataWaliKelasModal({super.key});

  @override
  State<ImportDataWaliKelasModal> createState() => _ImportDataWaliKelasModalState();
}

class _ImportDataWaliKelasModalState extends State<ImportDataWaliKelasModal> {
  PlatformFile? _selectedFile;
  Uint8List? _fileBytes;
  bool _isLoading = false;
  String _error = '';
  int _importedCount = 0;
  bool _showSuccess = false;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes != null) {
          setState(() { _selectedFile = file; _fileBytes = file.bytes; _error = ''; });
        } else {
          setState(() { _error = 'Gagal membaca file. Silakan coba lagi.'; });
        }
      }
    } catch (e) {
      setState(() { _error = 'Gagal memilih file: ${e.toString()}'; });
    }
  }

  void _removeFile() {
    setState(() { _selectedFile = null; _fileBytes = null; _error = ''; });
  }

  Future<void> _handleImport() async {
    if (_selectedFile == null || _fileBytes == null) {
      setState(() { _error = 'Harap pilih file terlebih dahulu.'; });
      return;
    }
    setState(() { _isLoading = true; _error = ''; });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/wali-kelas/import');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';

      final String contentType = _selectedFile!.name.endsWith('.xlsx')
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : 'application/vnd.ms-excel';

      request.files.add(http.MultipartFile.fromBytes(
        'file', _fileBytes!,
        filename: _selectedFile!.name,
        contentType: MediaType.parse(contentType),
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          setState(() {
            _importedCount = result['data']?['count'] ?? result['imported'] ?? 0;
            _showSuccess = true;
            _isLoading = false;
          });
        } else {
          throw Exception(result['message'] ?? 'Gagal mengimpor data');
        }
      } else {
        final result = json.decode(response.body);
        throw Exception(result['message'] ?? 'Gagal mengimpor data');
      }
    } catch (e) {
      setState(() { _error = 'Terjadi kesalahan: ${e.toString()}'; _isLoading = false; });
    }
  }

  void _handleClose() { Navigator.pop(context, _showSuccess); }

  Future<void> _downloadTemplate() async {
    try {
      if (!mounted) return;
      showDialog(
        context: context, barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.secondary)),
      );

      final excel = xl.Excel.createExcel();
      final sheetName = 'Template Wali Kelas';
      excel.rename(excel.getDefaultSheet()!, sheetName);
      final sheet = excel[sheetName];

      final headerStyle = xl.CellStyle(
        backgroundColorHex: xl.ExcelColor.fromHexString('#035b71'),
        fontColorHex: xl.ExcelColor.fromHexString('#FFFFFF'),
        bold: true, fontSize: 12, horizontalAlign: xl.HorizontalAlign.Center, verticalAlign: xl.VerticalAlign.Center,
      );

      final dataStyle = xl.CellStyle(fontSize: 11, verticalAlign: xl.VerticalAlign.Center);

      final headers = ['nip', 'nama', 'jurusan'];
      for (var i = 0; i < headers.length; i++) {
        final cell = sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = xl.TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      final sampleData = [
        ['198001012005011001', 'Ahmad Sudirman', 'TEI'],
        ['198205122008012003', 'Siti Rahmawati', 'DKV'],
      ];

      for (var row = 0; row < sampleData.length; row++) {
        for (var col = 0; col < sampleData[row].length; col++) {
          final cell = sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row + 1));
          cell.value = xl.TextCellValue(sampleData[row][col]);
          cell.cellStyle = dataStyle;
        }
      }

      sheet.setColumnWidth(0, 20); // nip
      sheet.setColumnWidth(1, 30); // nama
      sheet.setColumnWidth(2, 15); // jurusan

      final fileBytes = excel.save();
      if (fileBytes == null) throw Exception('Gagal membuat file Excel');

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }
      if (downloadsDir == null) throw Exception('Gagal mengakses folder Download');

      final filePath = '${downloadsDir.path}/Template_Import_Wali_Kelas.xlsx';
      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      if (!mounted) return;
      Navigator.pop(context);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [Icon(Icons.check_circle, color: Colors.white, size: 20), SizedBox(width: 12), Expanded(child: Text('Template berhasil disimpan di folder Download', style: TextStyle(color: Colors.white)))]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );

      if (!mounted) return;
      _handleClose();
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mendownload template: ${e.toString()}'), backgroundColor: Colors.red),
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85, minChildSize: 0.5, maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(color: Color(0xFFe7f3f5), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(children: [
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
            Padding(padding: const EdgeInsets.all(20), child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              GestureDetector(onTap: _handleClose, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle), child: const Icon(Icons.close, color: AppColors.primary, size: 20))),
            ])),
            Expanded(child: SingleChildScrollView(controller: scrollController, padding: const EdgeInsets.symmetric(horizontal: 24), child: _showSuccess ? _buildSuccessContent() : _buildImportContent())),
          ]),
        );
      },
    );
  }

  Widget _buildImportContent() {
    return Column(children: [
      // Icon Header
      Container(width: 80, height: 80, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppColors.secondary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))]),
        child: const Icon(Icons.supervisor_account, color: Colors.white, size: 36)),
      const SizedBox(height: 20),
      ShaderMask(shaderCallback: (bounds) => const LinearGradient(colors: [AppColors.primary, AppColors.tertiary]).createShader(bounds),
        child: const Text('Import Data Wali Kelas', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white))),
      const SizedBox(height: 8),
      Text('Unggah file Excel untuk mengimpor data wali kelas', style: TextStyle(color: AppColors.accent1.withValues(alpha: 0.8), fontSize: 14), textAlign: TextAlign.center),
      const SizedBox(height: 32),

      // Form Card
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.secondary.withValues(alpha: 0.03), AppColors.primary.withValues(alpha: 0.05)]),
        borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Template info
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.05), AppColors.secondary.withValues(alpha: 0.03)]),
          borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
        ), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.info_outline, size: 18, color: AppColors.secondary)),
            const SizedBox(width: 10),
            const Text('Format Excel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ]),
          const SizedBox(height: 12),
          Text('Kolom yang diperlukan:', style: TextStyle(fontSize: 13, color: AppColors.accent1.withValues(alpha: 0.8))),
          const SizedBox(height: 10),
          _buildTemplateCol('nip', 'NIP wali kelas (opsional)'),
          _buildTemplateCol('nama', 'Nama lengkap wali kelas'),
          _buildTemplateCol('jurusan', 'Jurusan yang diampu'),
        ])),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: ElevatedButton.icon(
          onPressed: _downloadTemplate,
          icon: const Icon(Icons.download, size: 18),
          label: const Text('Download Template Excel'),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
        )),
        const SizedBox(height: 24),

        // File Picker
        const Text('Pilih File Excel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
        const SizedBox(height: 12),
        GestureDetector(onTap: _pickFile, child: Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: _selectedFile != null ? AppColors.success.withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _selectedFile != null ? AppColors.success.withValues(alpha: 0.5) : AppColors.secondary.withValues(alpha: 0.3), width: 2),
          ),
          child: _selectedFile != null ? _buildSelectedFileInfo() : _buildFilePickerPlaceholder(),
        )),

        // Error Message
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
            child: Row(children: [const Icon(Icons.error_outline, color: Colors.red, size: 20), const SizedBox(width: 12), Expanded(child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 13)))])),
        ],

        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: (_isLoading || _selectedFile == null) ? null : _handleImport,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white, disabledBackgroundColor: Colors.grey[300], padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
          child: _isLoading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.upload, size: 20), SizedBox(width: 8), Text('Import Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))]),
        )),
      ])),
      const SizedBox(height: 32),
    ]);
  }

  Widget _buildTemplateCol(String col, String desc) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
        child: Text(col, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.secondary, fontFamily: 'monospace'))),
      const SizedBox(width: 10),
      Expanded(child: Text(desc, style: TextStyle(fontSize: 12, color: Colors.grey[600]))),
    ]));
  }

  Widget _buildFilePickerPlaceholder() {
    return Column(children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: const Icon(Icons.cloud_upload_outlined, size: 40, color: AppColors.secondary)),
      const SizedBox(height: 16),
      const Text('Tap untuk memilih file', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primary)),
      const SizedBox(height: 8),
      Text('Format yang didukung: .xlsx, .xls', style: TextStyle(fontSize: 13, color: Colors.grey[500])),
    ]);
  }

  Widget _buildSelectedFileInfo() {
    return Row(children: [
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.description, color: AppColors.success, size: 28)),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_selectedFile!.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Text(_formatFileSize(_selectedFile!.size), style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ])),
      GestureDetector(onTap: _removeFile, child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: const Icon(Icons.close, color: Colors.red, size: 18))),
    ]);
  }

  Widget _buildSuccessContent() {
    return Column(children: [
      const SizedBox(height: 40),
      Container(width: 100, height: 100, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.success, Color(0xFF34d399)]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppColors.success.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 15))]),
        child: const Icon(Icons.check, color: Colors.white, size: 50)),
      const SizedBox(height: 32),
      const Text('Import Berhasil!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary)),
      const SizedBox(height: 12),
      Text('$_importedCount data wali kelas berhasil diimpor', style: TextStyle(fontSize: 16, color: Colors.grey[600]), textAlign: TextAlign.center),
      const SizedBox(height: 40),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: _handleClose,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
        child: const Text('Selesai', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      )),
      const SizedBox(height: 40),
    ]);
  }
}
