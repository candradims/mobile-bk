import { BimbinganModel } from "../models/BimbinganModel.js";
import { logActivity } from "../utils/logger.js";

export class BimbinganController {
  // Get all bimbingan
  static async getAll(req, res) {
    try {
      let bimbingan;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        bimbingan = await BimbinganModel.getAllBimbinganByJurusan(req.user.jurusan);
      } else {
        bimbingan = await BimbinganModel.getAllBimbingan();
      }

      res.json({
        success: true,
        message: "Data bimbingan berhasil diambil",
        data: bimbingan,
      });
    } catch (error) {
      console.error("Error getting bimbingan:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Get bimbingan by ID
  static async getById(req, res) {
    try {
      const { id } = req.params;
      const bimbingan = await BimbinganModel.getBimbinganById(id);

      if (!bimbingan) {
        return res.status(404).json({
          success: false,
          message: "Data bimbingan tidak ditemukan",
        });
      }

      res.json({
        success: true,
        message: "Data bimbingan berhasil diambil",
        data: bimbingan,
      });
    } catch (error) {
      console.error("Error getting bimbingan by id:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Get bimbingan by siswa ID
  static async getBySiswaId(req, res) {
    try {
      const { siswaId } = req.params;
      const bimbingan = await BimbinganModel.getBimbinganBySiswaId(siswaId);

      res.json({
        success: true,
        message: "Data bimbingan siswa berhasil diambil",
        data: bimbingan,
      });
    } catch (error) {
      console.error("Error getting bimbingan by siswa:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Get bimbingan by jenis
  static async getByJenis(req, res) {
    try {
      const { jenis } = req.params;
      const bimbingan = await BimbinganModel.getBimbinganByJenis(jenis);

      res.json({
        success: true,
        message: `Data bimbingan jenis ${jenis} berhasil diambil`,
        data: bimbingan,
      });
    } catch (error) {
      console.error("Error getting bimbingan by jenis:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Get bimbingan by konselor ID
  static async getByKonselorId(req, res) {
    try {
      const { konselorId } = req.params;
      const bimbingan = await BimbinganModel.getBimbinganByKonselorId(
        konselorId
      );

      res.json({
        success: true,
        message: "Data bimbingan konselor berhasil diambil",
        data: bimbingan,
      });
    } catch (error) {
      console.error("Error getting bimbingan by konselor:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Create bimbingan
  static async create(req, res) {
    try {
      const {
        siswa_id,
        nis,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
      } = req.body;

      // Validasi input
      let finalSiswaId = siswa_id;

      // Jika siswa_id tidak ada tapi nis ada, cari siswa berdasarkan NIS
      if (!finalSiswaId && nis) {
        const siswa = await BimbinganModel.getSiswaByNis(nis);
        if (!siswa) {
          return res.status(400).json({
            success: false,
            message: `Siswa dengan NIS ${nis} tidak ditemukan`,
          });
        }
        finalSiswaId = siswa.id_siswa;
      }

      if (!finalSiswaId) {
        return res.status(400).json({
          success: false,
          message: "Siswa ID atau NIS wajib diisi",
        });
      }

      if (!nama_konselor) {
        return res.status(400).json({
          success: false,
          message: "Nama konselor wajib diisi",
        });
      }

      if (!jenis) {
        return res.status(400).json({
          success: false,
          message: "Jenis bimbingan wajib diisi",
        });
      }

      if (!isi) {
        return res.status(400).json({
          success: false,
          message: "Isi bimbingan wajib diisi",
        });
      }

      if (!tindakan) {
        return res.status(400).json({
          success: false,
          message: "Tindakan wajib diisi",
        });
      }

      // Create bimbingan
      const bimbingan = await BimbinganModel.createBimbingan({
        siswa_id: finalSiswaId,
        tanggal: tanggal || new Date().toISOString().split("T")[0],
        nama_konselor,
        konselor_id: konselor_id || req.user?.id || null,
        jenis,
        isi,
        tindakan,
      });

      // Get data untuk notifikasi ke siswa dan orang tua
      const notificationData =
        await BimbinganController.getNotificationRecipients(finalSiswaId);

      await logActivity(req, 'CREATE', 'Bimbingan', `Menambahkan catatan bimbingan untuk siswa ID: ${finalSiswaId} (Jenis: ${jenis})`);

      res.status(201).json({
        success: true,
        message: "Data bimbingan berhasil ditambahkan",
        data: bimbingan,
        notification: notificationData,
      });
    } catch (error) {
      console.error("Error creating bimbingan:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Update bimbingan
  static async update(req, res) {
    try {
      const { id } = req.params;
      const {
        siswa_id,
        nis,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
      } = req.body;

      // Check if exists
      const existing = await BimbinganModel.getBimbinganById(id);
      if (!existing) {
        return res.status(404).json({
          success: false,
          message: "Data bimbingan tidak ditemukan",
        });
      }

      let finalSiswaId = siswa_id;

      // Jika siswa_id tidak ada tapi nis ada, cari siswa berdasarkan NIS
      if (!finalSiswaId && nis) {
        const siswa = await BimbinganModel.getSiswaByNis(nis);
        if (!siswa) {
          return res.status(400).json({
            success: false,
            message: `Siswa dengan NIS ${nis} tidak ditemukan`,
          });
        }
        finalSiswaId = siswa.id_siswa;
      }

      const bimbingan = await BimbinganModel.updateBimbingan(id, {
        siswa_id: finalSiswaId,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
      });

      // Get data untuk notifikasi ke siswa dan orang tua
      const notificationData =
        await BimbinganController.getNotificationRecipients(
          finalSiswaId || existing.siswa_id
        );

      await logActivity(req, 'UPDATE', 'Bimbingan', `Memperbarui catatan bimbingan untuk siswa ID: ${finalSiswaId || existing.siswa_id} (Jenis: ${jenis || existing.jenis})`);

      res.json({
        success: true,
        message: "Data bimbingan berhasil diupdate",
        data: bimbingan,
        notification: notificationData,
      });
    } catch (error) {
      console.error("Error updating bimbingan:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Delete bimbingan
  static async delete(req, res) {
    try {
      const { id } = req.params;

      // Check if exists
      const existing = await BimbinganModel.getBimbinganById(id);
      if (!existing) {
        return res.status(404).json({
          success: false,
          message: "Data bimbingan tidak ditemukan",
        });
      }

      await BimbinganModel.deleteBimbingan(id);

      await logActivity(req, 'DELETE', 'Bimbingan', `Menghapus catatan bimbingan untuk siswa ID: ${existing.siswa_id}`);

      res.json({
        success: true,
        message: "Data bimbingan berhasil dihapus",
      });
    } catch (error) {
      console.error("Error deleting bimbingan:", error);
      res.status(500).json({
        success: false,
        message: error.message,
      });
    }
  }

  // Get top 5 jenis bimbingan by frequency
  static async getTop5Bimbingan(req, res) {
    try {
      let bimbingan;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        bimbingan = await BimbinganModel.getAllBimbinganByJurusan(req.user.jurusan);
      } else {
        bimbingan = await BimbinganModel.getAllBimbingan();
      }

      // Count frequency of each jenis bimbingan
      const jenisCount = {};
      bimbingan.forEach((item) => {
        const jenis = item.jenis;
        if (jenis) {
          if (!jenisCount[jenis]) {
            jenisCount[jenis] = 0;
          }
          jenisCount[jenis]++;
        }
      });

      // Convert to array and sort by count descending
      const sorted = Object.entries(jenisCount)
        .map(([nama, count]) => ({ nama, count }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 5);

      res.status(200).json({
        success: true,
        message: "Top 5 layanan bimbingan berhasil diambil",
        data: sorted,
      });
    } catch (error) {
      console.error("Error getting top 5 bimbingan:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil top 5 layanan bimbingan",
        error: error.message,
      });
    }
  }

  // Upload surat home visit
  static async uploadSuratHomeVisit(req, res) {
    try {
      const { bimbinganId } = req.body;

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File tidak ditemukan",
        });
      }

      if (!bimbinganId) {
        return res.status(400).json({
          success: false,
          message: "Bimbingan ID harus disertakan",
        });
      }

      // Check if exists
      const existing = await BimbinganModel.getBimbinganById(bimbinganId);
      if (!existing) {
        return res.status(404).json({
          success: false,
          message: "Data bimbingan tidak ditemukan",
        });
      }

      // Build file URL
      const fileUrl = `http://localhost:3000/uploads/surat-home-visit/${req.file.filename}`;

      // Update bimbingan with surat_home_visit
      await BimbinganModel.updateBimbingan(bimbinganId, {
        surat_home_visit: fileUrl,
      });

      await logActivity(req, 'UPLOAD', 'Bimbingan', `Mengupload surat home visit untuk bimbingan ID: ${bimbinganId}`);

      res.status(200).json({
        success: true,
        message: "Surat home visit berhasil diupload",
        data: {
          fileUrl,
          bimbinganId,
        },
      });
    } catch (error) {
      console.error("❌ Upload surat home visit error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengupload surat home visit",
        error: error.message,
      });
    }
  }

  // Helper: Get notification recipients (siswa dan orang tua)
  static async getNotificationRecipients(siswaId) {
    try {
      const recipients = {
        siswa: null,
        orangTua: null,
      };

      // Get siswa data with pengguna
      const siswaData = await BimbinganModel.getPenggunaSiswaById(siswaId);
      if (siswaData) {
        recipients.siswa = {
          id_siswa: siswaData.id_siswa,
          nis: siswaData.nis,
          nama_siswa: siswaData.nama_siswa,
          pengguna_id: siswaData.pengguna_id,
          pengguna: siswaData.pengguna,
        };
      }

      // Get orang tua data with pengguna
      const orangTuaData = await BimbinganModel.getOrangTuaBySiswaId(siswaId);
      if (orangTuaData) {
        recipients.orangTua = {
          id_orangtua: orangTuaData.id_orangtua,
          pengguna_id: orangTuaData.pengguna_id,
          pengguna: orangTuaData.pengguna,
        };
      }

      return recipients;
    } catch (error) {
      console.error("Error getting notification recipients:", error);
      return { siswa: null, orangTua: null };
    }
  }
}
