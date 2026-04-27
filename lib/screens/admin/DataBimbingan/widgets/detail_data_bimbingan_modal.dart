import 'package:flutter/material.dart';
import '../../../../utils/app_colors.dart';

class DetailDataBimbinganModal extends StatelessWidget {
  final Map<String, dynamic> bimbinganData;

  const DetailDataBimbinganModal({super.key, required this.bimbinganData});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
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
                      colors: [AppColors.secondary, AppColors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.visibility,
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
                        'Detail Bimbingan',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Informasi lengkap data bimbingan',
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

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Jenis Badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _getJenisColor(
                        bimbinganData['jenis'] ?? '',
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getJenisColor(
                          bimbinganData['jenis'] ?? '',
                        ).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.category,
                          color: _getJenisColor(bimbinganData['jenis'] ?? ''),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Jenis: ${bimbinganData['jenis'] ?? '-'}',
                          style: TextStyle(
                            color: _getJenisColor(bimbinganData['jenis'] ?? ''),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Detail Items - Siswa Info
                  _buildDetailItem(
                    icon: Icons.badge_outlined,
                    label: 'NIS',
                    value: bimbinganData['nis'] ?? '-',
                    iconColor: AppColors.secondary,
                  ),
                  _buildDetailItem(
                    icon: Icons.person_outline,
                    label: 'Nama Siswa',
                    value: bimbinganData['namaSiswa'] ?? '-',
                    iconColor: AppColors.accent1,
                  ),
                  _buildDetailItem(
                    icon: Icons.school_outlined,
                    label: 'Jurusan',
                    value: bimbinganData['jurusan'] ?? '-',
                    iconColor: AppColors.tertiary,
                  ),

                  // Divider
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: Colors.grey[200]),
                  ),

                  // Bimbingan Info
                  _buildDetailItem(
                    icon: Icons.support_agent_outlined,
                    label: 'Nama Konselor',
                    value: bimbinganData['namaKonselor'] ?? '-',
                    iconColor: Colors.purple,
                  ),
                  _buildDetailItem(
                    icon: Icons.calendar_today,
                    label: 'Tanggal',
                    value: bimbinganData['tanggal'] ?? '-',
                    iconColor: Colors.orange,
                  ),

                  // Isi Bimbingan
                  _buildDetailItemLong(
                    icon: Icons.description_outlined,
                    label: 'Isi Bimbingan',
                    value: bimbinganData['isi'] ?? '-',
                    iconColor: AppColors.primary,
                  ),

                  // Tindakan
                  _buildDetailItemLong(
                    icon: Icons.task_alt,
                    label: 'Tindakan',
                    value: bimbinganData['tindakan'] ?? '-',
                    iconColor: AppColors.success,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),

          // Close Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Tutup',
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

  Color _getJenisColor(String jenis) {
    switch (jenis.toLowerCase()) {
      case 'pribadi':
        return Colors.purple;
      case 'kedisiplinan':
        return Colors.orange;
      case 'karir':
        return AppColors.accent1;
      case 'sosial':
        return AppColors.success;
      case 'belajar':
        return AppColors.secondary;
      case 'referal':
        return Colors.blue;
      case 'informasi':
        return Colors.indigo;
      case 'home visit':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    bool isLast = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItemLong({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    bool isLast = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFe2e8f0)),
            ),
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
