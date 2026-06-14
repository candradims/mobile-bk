import { DaftarPelanggaranModel } from "../models/DaftarPelanggaranModel.js";
import { logActivity } from "../utils/logger.js";

export class DaftarPelanggaranController {
  // Get all daftar pelanggaran
  static async getAll(req, res) {
    try {
      let daftarPelanggaran;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaranByJurusan(req.user.jurusan);
      } else {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaran();
      }

      res.status(200).json({
        success: true,
        message: "Data daftar pelanggaran berhasil diambil",
        data: daftarPelanggaran,
      });
    } catch (error) {
      console.error("❌ Get all daftar pelanggaran error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data daftar pelanggaran",
        error: error.message,
      });
    }
  }

  // Get daftar pelanggaran by ID
  static async getById(req, res) {
    try {
      const { id } = req.params;
      const daftarPelanggaran =
        await DaftarPelanggaranModel.getDaftarPelanggaranById(id);

      if (!daftarPelanggaran) {
        return res.status(404).json({
          success: false,
          message: "Data daftar pelanggaran tidak ditemukan",
        });
      }

      res.status(200).json({
        success: true,
        message: "Data daftar pelanggaran berhasil diambil",
        data: daftarPelanggaran,
      });
    } catch (error) {
      console.error("❌ Get daftar pelanggaran by ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data daftar pelanggaran",
        error: error.message,
      });
    }
  }

  // Get daftar pelanggaran by siswa ID
  static async getBySiswaId(req, res) {
    try {
      const { siswaId } = req.params;
      const daftarPelanggaran =
        await DaftarPelanggaranModel.getDaftarPelanggaranBySiswaId(siswaId);

      res.status(200).json({
        success: true,
        message: "Data daftar pelanggaran siswa berhasil diambil",
        data: daftarPelanggaran,
      });
    } catch (error) {
      console.error("❌ Get daftar pelanggaran by siswa ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data daftar pelanggaran siswa",
        error: error.message,
      });
    }
  }

  // Create daftar pelanggaran
  static async create(req, res) {
    try {
      const {
        siswa_id,
        pelanggaran_id,
        tanggal,
        jumlah_pelanggaran,
        point,
        hukuman_diberikan,
        keterangan,
        status,
      } = req.body;

      // Validate required fields
      if (!siswa_id || !pelanggaran_id) {
        return res.status(400).json({
          success: false,
          message: "Siswa dan Pelanggaran harus dipilih",
        });
      }

      // Calculate total_skor = point * jumlah_pelanggaran
      const jumlah = jumlah_pelanggaran || 1;
      const totalSkor = (point || 0) * jumlah;

      // Get created_by from JWT auth
      const createdBy = req.user?.id_pengguna || null;

      // Check if existing record for the same student and violation (regardless of date)
      const checkDate = tanggal || new Date().toISOString().split("T")[0];
      const existingRecords = await DaftarPelanggaranModel.getDaftarPelanggaranBySiswaId(siswa_id);
      const existing = existingRecords.find(r => r.pelanggaran_id === pelanggaran_id);

      if (existing) {
        // Auto-increment jumlah
        const newJumlah = (existing.jumlah_pelanggaran || 0) + (jumlah_pelanggaran || 1);
        const newTotalSkor = (point || existing.pelanggaran?.point || 0) * newJumlah;
        
        const updatedDaftarPelanggaran = await DaftarPelanggaranModel.updateDaftarPelanggaran(
          existing.id_daftar_pelanggaran,
          {
            jumlah_pelanggaran: newJumlah,
            total_skor: newTotalSkor,
            hukuman_diberikan: hukuman_diberikan || existing.hukuman_diberikan,
            keterangan: keterangan || existing.keterangan,
            tanggal: checkDate
          }
        );

        await logActivity(req, 'UPDATE', 'Daftar Pelanggaran', `Menambahkan poin pelanggaran untuk siswa ID: ${siswa_id}`);

        return res.status(201).json({
          success: true,
          message: "Data daftar pelanggaran berhasil diperbarui (jumlah ditambahkan)",
          data: updatedDaftarPelanggaran,
        });
      }

      const daftarPelanggaranData = {
        siswa_id,
        pelanggaran_id,
        tanggal: checkDate,
        jumlah_pelanggaran: jumlah,
        total_skor: totalSkor,
        hukuman_diberikan: hukuman_diberikan || null,
        keterangan: keterangan || null,
        status: status || "Aktif",
        created_by: createdBy,
      };

      const newDaftarPelanggaran =
        await DaftarPelanggaranModel.createDaftarPelanggaran(
          daftarPelanggaranData
        );

      await logActivity(req, 'CREATE', 'Daftar Pelanggaran', `Menambahkan daftar pelanggaran baru untuk siswa ID: ${siswa_id}`);

      res.status(201).json({
        success: true,
        message: "Data daftar pelanggaran berhasil ditambahkan",
        data: newDaftarPelanggaran,
      });
    } catch (error) {
      console.error("❌ Create daftar pelanggaran error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menambahkan data daftar pelanggaran",
        error: error.message,
      });
    }
  }

  // Update daftar pelanggaran
  static async update(req, res) {
    try {
      const { id } = req.params;
      const {
        siswa_id,
        pelanggaran_id,
        tanggal,
        jumlah_pelanggaran,
        point,
        hukuman_diberikan,
        keterangan,
        status,
      } = req.body;

      // Check if exists
      const existing = await DaftarPelanggaranModel.getDaftarPelanggaranById(
        id
      );
      if (!existing) {
        return res.status(404).json({
          success: false,
          message: "Data daftar pelanggaran tidak ditemukan",
        });
      }

      // Build update data
      const updateData = {};
      if (siswa_id !== undefined) updateData.siswa_id = siswa_id;
      if (pelanggaran_id !== undefined)
        updateData.pelanggaran_id = pelanggaran_id;
      if (tanggal !== undefined) updateData.tanggal = tanggal;
      if (jumlah_pelanggaran !== undefined)
        updateData.jumlah_pelanggaran = jumlah_pelanggaran;
      if (hukuman_diberikan !== undefined)
        updateData.hukuman_diberikan = hukuman_diberikan;
      if (keterangan !== undefined) updateData.keterangan = keterangan;
      if (status !== undefined) updateData.status = status;

      // Recalculate total_skor if point or jumlah_pelanggaran changed
      if (point !== undefined || jumlah_pelanggaran !== undefined) {
        const jumlah =
          jumlah_pelanggaran !== undefined
            ? jumlah_pelanggaran
            : existing.jumlah_pelanggaran;
        const pointValue =
          point !== undefined ? point : existing.pelanggaran?.point || 0;
        updateData.total_skor = pointValue * jumlah;
      }

      const updatedDaftarPelanggaran =
        await DaftarPelanggaranModel.updateDaftarPelanggaran(id, updateData);

      await logActivity(req, 'UPDATE', 'Daftar Pelanggaran', `Memperbarui daftar pelanggaran ID: ${id}`);

      res.status(200).json({
        success: true,
        message: "Data daftar pelanggaran berhasil diperbarui",
        data: updatedDaftarPelanggaran,
      });
    } catch (error) {
      console.error("❌ Update daftar pelanggaran error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memperbarui data daftar pelanggaran",
        error: error.message,
      });
    }
  }

  // Get top 5 jenis pelanggaran by frequency
  static async getTop5Pelanggaran(req, res) {
    try {
      let daftarPelanggaran;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaranByJurusan(req.user.jurusan);
      } else {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaran();
      }

      // Count frequency of each jenis_pelanggaran
      const pelanggaranCount = {};
      daftarPelanggaran.forEach((item) => {
        const jenis = item.pelanggaran?.jenis_pelanggaran;
        if (jenis) {
          if (!pelanggaranCount[jenis]) {
            pelanggaranCount[jenis] = 0;
          }
          pelanggaranCount[jenis] += item.jumlah_pelanggaran || 1;
        }
      });

      // Convert to array and sort by count descending
      const sorted = Object.entries(pelanggaranCount)
        .map(([kategori, count]) => ({ kategori, count }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 5);

      res.status(200).json({
        success: true,
        message: "Top 5 pelanggaran berhasil diambil",
        data: sorted,
      });
    } catch (error) {
      console.error("❌ Get top 5 pelanggaran error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil top 5 pelanggaran",
        error: error.message,
      });
    }
  }

  // Get summary per siswa (total skor kumulatif dan hukuman)
  static async getSummaryBySiswa(req, res) {
    try {
      let daftarPelanggaran;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaranByJurusan(req.user.jurusan);
      } else {
        daftarPelanggaran = await DaftarPelanggaranModel.getAllDaftarPelanggaran();
      }

      // Group by siswa_id and calculate cumulative total_skor
      const siswaSummary = {};
      daftarPelanggaran.forEach((item) => {
        const siswaId = item.siswa_id;
        if (!siswaSummary[siswaId]) {
          siswaSummary[siswaId] = {
            siswaId: siswaId,
            nis: item.siswa?.nis || "-",
            namaSiswa: item.siswa?.nama_siswa || "-",
            jurusan: item.siswa?.jurusan || "-",
            totalSkor: 0,
            jumlahPelanggaran: 0,
            pelanggaranList: [],
            hukuman: "",
          };
        }
        siswaSummary[siswaId].totalSkor += item.total_skor || 0;
        siswaSummary[siswaId].jumlahPelanggaran += item.jumlah_pelanggaran || 1;
        siswaSummary[siswaId].pelanggaranList.push({
          id: item.id_daftar_pelanggaran,
          jenis: item.pelanggaran?.jenis_pelanggaran || "-",
          point: item.pelanggaran?.point || 0,
          jumlah: item.jumlah_pelanggaran || 1,
          totalSkor: item.total_skor || 0,
          tanggal: item.tanggal,
        });
      });

      // Determine hukuman based on cumulative totalSkor
      Object.values(siswaSummary).forEach((siswa) => {
        const total = siswa.totalSkor;
        if (total >= 100) {
          siswa.hukuman = "drop out";
        } else if (total >= 75) {
          siswa.hukuman = "surat peringatan 3";
        } else if (total >= 50) {
          siswa.hukuman = "surat peringatan 2";
        } else if (total >= 25) {
          siswa.hukuman = "surat peringatan 1";
        } else if (total > 0) {
          siswa.hukuman = "peringatan lisan";
        }
      });

      const summary = Object.values(siswaSummary).sort(
        (a, b) => b.totalSkor - a.totalSkor
      );

      res.status(200).json({
        success: true,
        message: "Summary pelanggaran per siswa berhasil diambil",
        data: summary,
      });
    } catch (error) {
      console.error("❌ Get summary by siswa error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil summary pelanggaran per siswa",
        error: error.message,
      });
    }
  }

  // Delete daftar pelanggaran
  static async delete(req, res) {
    try {
      const { id } = req.params;

      // Check if exists
      const existing = await DaftarPelanggaranModel.getDaftarPelanggaranById(
        id
      );
      if (!existing) {
        return res.status(404).json({
          success: false,
          message: "Data daftar pelanggaran tidak ditemukan",
        });
      }

      await DaftarPelanggaranModel.deleteDaftarPelanggaran(id);

      await logActivity(req, 'DELETE', 'Daftar Pelanggaran', `Menghapus daftar pelanggaran ID: ${id}`);

      res.status(200).json({
        success: true,
        message: "Data daftar pelanggaran berhasil dihapus",
      });
    } catch (error) {
      console.error("❌ Delete daftar pelanggaran error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus data daftar pelanggaran",
        error: error.message,
      });
    }
  }

  // Upload surat undangan
  static async uploadSuratUndangan(req, res) {
    try {
      const { siswaId } = req.body;

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File tidak ditemukan",
        });
      }

      if (!siswaId) {
        return res.status(400).json({
          success: false,
          message: "Siswa ID harus disertakan",
        });
      }

      // Get all daftar pelanggaran for this siswa
      const pelanggaranList =
        await DaftarPelanggaranModel.getDaftarPelanggaranBySiswaId(siswaId);

      if (!pelanggaranList || pelanggaranList.length === 0) {
        return res.status(404).json({
          success: false,
          message: "Data pelanggaran siswa tidak ditemukan",
        });
      }

      // Build file URL
      const fileUrl = `http://localhost:3000/uploads/surat-undangan/${req.file.filename}`;

      // Update all daftar pelanggaran for this siswa with surat_undangan
      const updatePromises = pelanggaranList.map((item) =>
        DaftarPelanggaranModel.updateDaftarPelanggaran(
          item.id_daftar_pelanggaran,
          {
            surat_undangan: fileUrl,
          }
        )
      );

      await Promise.all(updatePromises);

      await logActivity(req, 'UPLOAD', 'Daftar Pelanggaran', `Mengupload surat panggilan orang tua/undangan untuk siswa ID: ${siswaId}`);

      res.status(200).json({
        success: true,
        message: "Surat undangan berhasil diupload",
        data: {
          fileUrl,
          siswaId,
          updatedCount: pelanggaranList.length,
        },
      });
    } catch (error) {
      console.error("❌ Upload surat undangan error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengupload surat undangan",
        error: error.message,
      });
    }
  }

  // Upload surat peringatan
  static async uploadSuratPeringatan(req, res) {
    try {
      const { siswaId } = req.body;

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File tidak ditemukan",
        });
      }

      if (!siswaId) {
        return res.status(400).json({
          success: false,
          message: "Siswa ID harus disertakan",
        });
      }

      // Get all daftar pelanggaran for this siswa
      const pelanggaranList =
        await DaftarPelanggaranModel.getDaftarPelanggaranBySiswaId(siswaId);

      if (!pelanggaranList || pelanggaranList.length === 0) {
        return res.status(404).json({
          success: false,
          message: "Data pelanggaran siswa tidak ditemukan",
        });
      }

      // Build file URL
      const fileUrl = `http://localhost:3000/uploads/surat-peringatan/${req.file.filename}`;

      // Update all daftar pelanggaran for this siswa with surat_peringatan
      const updatePromises = pelanggaranList.map((item) =>
        DaftarPelanggaranModel.updateDaftarPelanggaran(
          item.id_daftar_pelanggaran,
          {
            surat_peringatan: fileUrl,
          }
        )
      );

      await Promise.all(updatePromises);

      await logActivity(req, 'UPLOAD', 'Daftar Pelanggaran', `Mengupload surat peringatan (SP) untuk siswa ID: ${siswaId}`);

      res.status(200).json({
        success: true,
        message: "Surat peringatan berhasil diupload",
        data: {
          fileUrl,
          siswaId,
          updatedCount: pelanggaranList.length,
        },
      });
    } catch (error) {
      console.error("❌ Upload surat peringatan error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengupload surat peringatan",
        error: error.message,
      });
    }
  }
}

export default DaftarPelanggaranController;
