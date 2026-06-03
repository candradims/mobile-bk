import { SiswaModel } from "../models/SiswaModel.js";
import { BimbinganModel } from "../models/BimbinganModel.js";
import { DaftarPelanggaranModel } from "../models/DaftarPelanggaranModel.js";

/**
 * Controller terdedikasi untuk Dashboard Wali Kelas.
 * Menggabungkan semua data yang dibutuhkan dashboard ke dalam
 * SATU endpoint, sehingga frontend hanya perlu 1 request
 * alih-alih 3-5 request paralel.
 */
export class WaliKelasDashboardController {
  static async getDashboardStats(req, res) {
    try {
      const jurusan = req.user?.jurusan;

      if (!jurusan) {
        return res.status(400).json({
          success: false,
          message: "Jurusan wali kelas tidak ditemukan pada token.",
        });
      }

      // Jalankan 3 query secara paralel — tapi hanya 3 query total
      // (bukan 3 endpoint × auth query = 6+ query)
      const [siswaData, bimbinganData, pelanggaranData] = await Promise.all([
        SiswaModel.getSiswaByJurusan(jurusan),
        BimbinganModel.getAllBimbinganByJurusan(jurusan),
        DaftarPelanggaranModel.getAllDaftarPelanggaranByJurusan(jurusan),
      ]);

      // ─── Stats Siswa ──────────────────────────────────────────
      const totalSiswa = siswaData?.length || 0;

      // ─── Stats Bimbingan ──────────────────────────────────────
      const totalBimbingan = bimbinganData?.length || 0;

      // Hitung semua kategori bimbingan
      const bimbinganCatMap = {};
      const siswaBimbinganSummary = {};
      (bimbinganData || []).forEach((b) => {
        // Untuk pie chart kategori
        const name = b.jenis || "-";
        bimbinganCatMap[name] = (bimbinganCatMap[name] || 0) + 1;

        // Untuk list top siswa dibimbing
        const siswaId = b.siswa_id;
        if (siswaId) {
          if (!siswaBimbinganSummary[siswaId]) {
            siswaBimbinganSummary[siswaId] = {
              siswaId,
              nis: b.siswa?.nis || "-",
              namaSiswa: b.siswa?.nama_siswa || "-",
              jurusan: b.siswa?.jurusan || "-",
              jumlahBimbingan: 0,
            };
          }
          siswaBimbinganSummary[siswaId].jumlahBimbingan += 1;
        }
      });
      const counselingCategories = Object.keys(bimbinganCatMap)
        .map((name) => ({ name, count: bimbinganCatMap[name] }))
        .sort((a, b) => b.count - a.count);

      const top5SiswaBimbingan = Object.values(siswaBimbinganSummary)
        .sort((a, b) => b.jumlahBimbingan - a.jumlahBimbingan)
        .slice(0, 5);

      // ─── Stats Pelanggaran ────────────────────────────────────
      // Group by siswa untuk summary
      const siswaSummary = {};
      let totalPelanggaran = 0;
      let siswaBermasalah = 0;

      (pelanggaranData || []).forEach((item) => {
        const siswaId = item.siswa_id;
        if (!siswaSummary[siswaId]) {
          siswaSummary[siswaId] = {
            siswaId,
            nis: item.siswa?.nis || "-",
            namaSiswa: item.siswa?.nama_siswa || "-",
            jurusan: item.siswa?.jurusan || "-",
            totalSkor: 0,
            jumlahPelanggaran: 0,
            pelanggaranList: [],
          };
        }
        siswaSummary[siswaId].totalSkor += item.total_skor || 0;
        siswaSummary[siswaId].jumlahPelanggaran += item.jumlah_pelanggaran || 1;
        siswaSummary[siswaId].pelanggaranList.push({
          jenis: item.pelanggaran?.jenis_pelanggaran || "-",
          point: item.pelanggaran?.point || 0,
          jumlah: item.jumlah_pelanggaran || 1,
          totalSkor: item.total_skor || 0,
          tanggal: item.tanggal,
        });
        totalPelanggaran += item.jumlah_pelanggaran || 1;
      });

      // Count siswa bermasalah & top 5
      const summaryArray = Object.values(siswaSummary);
      summaryArray.forEach((s) => {
        if (s.totalSkor > 0) siswaBermasalah++;
      });

      const top5Siswa = [...summaryArray]
        .filter((s) => s.totalSkor > 0)
        .sort((a, b) => b.totalSkor - a.totalSkor)
        .slice(0, 5);

      // Hitung semua kategori pelanggaran
      const pelanggaranCatMap = {};
      (pelanggaranData || []).forEach((item) => {
        const name = item.pelanggaran?.jenis_pelanggaran || "-";
        pelanggaranCatMap[name] =
          (pelanggaranCatMap[name] || 0) + (item.jumlah_pelanggaran || 1);
      });
      const violationCategories = Object.keys(pelanggaranCatMap)
        .map((name) => ({ name, count: pelanggaranCatMap[name] }))
        .sort((a, b) => b.count - a.count);

      // ─── Response ─────────────────────────────────────────────
      res.status(200).json({
        success: true,
        message: "Dashboard stats berhasil diambil",
        data: {
          stats: {
            totalSiswa,
            siswaBermasalah,
            totalBimbingan,
            totalPelanggaran,
          },
          top5Siswa,
          top5SiswaBimbingan,
          violationCategories,
          counselingCategories,
        },
      });
    } catch (error) {
      console.error("❌ Get dashboard stats error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data dashboard",
        error: error.message,
      });
    }
  }
}

export default WaliKelasDashboardController;
