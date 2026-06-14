import { LogAktivitasModel } from '../models/LogAktivitasModel.js';

/**
 * Mencatat aktivitas pengguna ke dalam database
 * @param {Object} req - Express request object (untuk mengambil data user)
 * @param {String} jenisAktivitas - 'CREATE', 'UPDATE', 'DELETE', 'IMPORT', 'UPLOAD'
 * @param {String} modul - Nama modul, misal: 'Siswa', 'Pelanggaran'
 * @param {String} keterangan - Penjelasan detail aktivitas
 */
export const logActivity = async (req, jenisAktivitas, modul, keterangan) => {
  try {
    // Pastikan req.user ada (dari middleware auth)
    if (!req.user || !req.user.id_pengguna) return;

    // Opsional: Hanya log jika role adalah Guru BK / Admin
    // Tapi karena admin dashboard juga bisa diakses role tertentu, kita catat untuk Guru BK saja.
    if (req.user.role !== 'Guru BK' && req.user.role !== 'Admin') return;

    const logData = {
      pengguna_id: req.user.id_pengguna,
      jenis_aktivitas: jenisAktivitas,
      modul: modul,
      keterangan: keterangan
    };

    const { error } = await LogAktivitasModel.createLog(logData);
    if (error) {
      console.error('❌ Error saving activity log:', error.message);
    }
  } catch (error) {
    console.error('❌ Failed to execute logActivity:', error);
  }
};
