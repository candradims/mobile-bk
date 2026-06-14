import { supabase } from '../config/database.js';

export const LogAktivitasController = {
  getLogs: async (req, res) => {
    try {
      // Hanya Guru BK yang bisa melihat log (ini juga ditangani di rute middleware, tapi pastikan)
      if (req.user.role !== 'Guru BK' && req.user.role !== 'Admin') {
        return res.status(403).json({
          success: false,
          message: 'Akses ditolak: Hanya Guru BK yang dapat melihat log aktivitas.'
        });
      }

      // Gunakan query supabase langsung untuk melakukan join dengan tabel pengguna
      const { data, error } = await supabase
        .from('log_aktivitas')
        .select(`
          id_log,
          jenis_aktivitas,
          modul,
          keterangan,
          created_at,
          pengguna:pengguna_id (
            id_pengguna,
            nama,
            role
          )
        `)
        .order('created_at', { ascending: false })
        .limit(1000); // Batasi 1000 log terbaru agar tidak berat

      if (error) {
        throw error;
      }

      res.status(200).json({
        success: true,
        message: 'Berhasil mengambil data log aktivitas',
        data: data
      });
    } catch (error) {
      console.error('Error in getLogs:', error.message);
      res.status(500).json({
        success: false,
        message: 'Terjadi kesalahan pada server saat mengambil log aktivitas.',
        error: error.message
      });
    }
  }
};
