import { SiswaModel } from "../models/SiswaModel.js";
import { BimbinganModel } from "../models/BimbinganModel.js";
import { DaftarPelanggaranModel } from "../models/DaftarPelanggaranModel.js";
import { UserModel } from "../models/UserModel.js";

export class AdminDashboardController {
  static async getDashboardStats(req, res) {
    try {
      // Jalankan query secara paralel
      const [siswaData, penggunaData, bimbinganData, pelanggaranData] =
        await Promise.all([
          SiswaModel.getAllSiswa(),
          UserModel.getAllUsers(),
          BimbinganModel.getAllBimbingan(),
          DaftarPelanggaranModel.getAllDaftarPelanggaran(),
        ]);

      // 1. Total Siswa
      const totalSiswa = siswaData?.length || 0;

      // 2. Total Wali Murid (Orang Tua)
      let totalGuru = 0;
      (penggunaData || []).forEach((user) => {
        if (user.role?.toLowerCase() === "orang tua") {
          totalGuru++;
        }
      });

      // 3. Total Bimbingan
      const totalBimbingan = bimbinganData?.length || 0;

      // 4. Total Pelanggaran & Top 4 Siswa
      let totalPelanggaran = pelanggaranData?.length || 0;

      const siswaScores = {};
      const pelanggaranCatMap = {};

      (pelanggaranData || []).forEach((item) => {
        // Top 4 Siswa computation
        const siswaId = item.siswa_id;
        const namaSiswa =
          item.siswa?.pengguna?.nama || item.siswa?.nama_siswa || "Unknown";
        const jurusan = item.siswa?.jurusan || "-";
        const totalSkor = item.total_skor || 0;

        if (siswaId) {
          if (!siswaScores[siswaId]) {
            siswaScores[siswaId] = {
              siswaId,
              name: namaSiswa,
              kelas: jurusan,
              poin: 0,
            };
          }
          siswaScores[siswaId].poin += totalSkor;
        }

        // Pelanggaran Trend computation (Top 5 Categories)
        const catName = item.pelanggaran?.jenis_pelanggaran || "-";
        // Di frontend lama, mereka menggunakan count (banyaknya record), bukan sum of jumlah_pelanggaran
        pelanggaranCatMap[catName] = (pelanggaranCatMap[catName] || 0) + 1;
      });

      const topPelanggaran = Object.values(siswaScores)
        .sort((a, b) => b.poin - a.poin)
        .slice(0, 4);

      const pelanggaranTrend = Object.keys(pelanggaranCatMap)
        .map((name) => ({ kategori: name, count: pelanggaranCatMap[name] }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 5);

      // 5. Layanan Bimbingan (Top 5 Bimbingan Categories)
      const bimbinganCatMap = {};
      (bimbinganData || []).forEach((b) => {
        const name = b.jenis || "-";
        bimbinganCatMap[name] = (bimbinganCatMap[name] || 0) + 1;
      });

      const layananBimbingan = Object.keys(bimbinganCatMap)
        .map((name) => ({ nama: name, count: bimbinganCatMap[name] }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 5);

      // 6. Chart Data (Siswa and Bimbingan per Jurusan)
      const jurusanStats = {};

      (siswaData || []).forEach((siswa) => {
        const jurusan = siswa.jurusan || "Tidak Diketahui";
        if (!jurusanStats[jurusan]) {
          jurusanStats[jurusan] = {
            name: jurusan,
            Siswa: 0,
            "Jumlah Bimbingan": 0,
          };
        }
        jurusanStats[jurusan].Siswa++;
      });

      (bimbinganData || []).forEach((bimbingan) => {
        const jurusan = bimbingan.siswa?.jurusan || "Tidak Diketahui";
        if (!jurusanStats[jurusan]) {
          jurusanStats[jurusan] = {
            name: jurusan,
            Siswa: 0,
            "Jumlah Bimbingan": 0,
          };
        }
        jurusanStats[jurusan]["Jumlah Bimbingan"]++;
      });

      const chartData = Object.values(jurusanStats).sort((a, b) =>
        a.name.localeCompare(b.name),
      );

      // ─── Response ─────────────────────────────────────────────
      res.status(200).json({
        success: true,
        message: "Admin Dashboard stats berhasil diambil",
        data: {
          stats: {
            totalSiswa,
            totalGuru,
            totalBimbingan,
            totalPelanggaran,
          },
          topPelanggaran,
          pelanggaranTrend,
          layananBimbingan,
          chartData,
        },
      });
    } catch (error) {
      console.error("❌ Get admin dashboard stats error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data dashboard admin",
        error: error.message,
      });
    }
  }
}

export default AdminDashboardController;
