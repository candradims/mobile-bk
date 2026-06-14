import { WaliKelasModel } from "../models/WaliKelasModel.js";
import { UserModel } from "../models/UserModel.js";
import xlsx from "xlsx";
import { logActivity } from "../utils/logger.js";

export class WaliKelasController {
  // Get all wali kelas
  static async getAllWaliKelas(req, res) {
    try {
      const waliKelas = await WaliKelasModel.getAllWaliKelas();
      res.status(200).json({
        success: true,
        message: "Data wali kelas berhasil diambil",
        data: waliKelas,
      });
    } catch (error) {
      console.error("❌ Get all wali kelas error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data wali kelas",
        error: error.message,
      });
    }
  }

  // Get wali kelas by ID
  static async getWaliKelasById(req, res) {
    try {
      const { id } = req.params;
      const waliKelas = await WaliKelasModel.getWaliKelasById(id);

      if (!waliKelas) {
        return res.status(404).json({
          success: false,
          message: "Wali Kelas tidak ditemukan",
        });
      }

      res.status(200).json({
        success: true,
        message: "Data wali kelas berhasil diambil",
        data: waliKelas,
      });
    } catch (error) {
      console.error("❌ Get wali kelas by ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data wali kelas",
        error: error.message,
      });
    }
  }

  // Create wali kelas
  static async createWaliKelas(req, res) {
    try {
      const { nip, nama, jurusan } = req.body;

      if (!nama || !jurusan) {
        return res.status(400).json({
          success: false,
          message: "Data wali kelas tidak lengkap",
        });
      }

      // Sistem otomatis mencari dan menghubungkan akun pengguna berdasarkan role Wali Kelas dan nama
      const matchedPengguna = await UserModel.getUserByNamaAndRole(nama, "Wali Kelas");
      if (!matchedPengguna) {
        return res.status(404).json({
          success: false,
          message: `Akun pengguna dengan nama '${nama}' dan role 'Wali Kelas' tidak ditemukan. Silakan buat akun pengguna terlebih dahulu.`,
        });
      }

      // Check if pengguna_id is already assigned
      const existingWaliKelas = await WaliKelasModel.getWaliKelasByPenggunaId(matchedPengguna.id_pengguna);
      if (existingWaliKelas) {
        return res.status(400).json({
          success: false,
          message: "Akun pengguna tersebut sudah terikat dengan data Wali Kelas lain",
        });
      }

      const waliKelasData = {
        nip: nip || null,
        nama,
        jurusan,
        pengguna_id: matchedPengguna.id_pengguna,
      };

      const newWaliKelas = await WaliKelasModel.createWaliKelas(waliKelasData);

      await logActivity(req, 'CREATE', 'Wali Kelas', `Menambahkan data wali kelas: ${nama} (${jurusan})`);

      res.status(201).json({
        success: true,
        message: "Wali Kelas berhasil ditambahkan",
        data: newWaliKelas,
      });
    } catch (error) {
      console.error("❌ Create wali kelas error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menambahkan wali kelas",
        error: error.message,
      });
    }
  }

  // Update wali kelas
  static async updateWaliKelas(req, res) {
    try {
      const { id } = req.params;
      const { nip, nama, jurusan } = req.body;

      // Check if wali kelas exists
      const existingWaliKelas = await WaliKelasModel.getWaliKelasById(id);
      if (!existingWaliKelas) {
        return res.status(404).json({
          success: false,
          message: "Wali Kelas tidak ditemukan",
        });
      }

      let finalPenggunaId = existingWaliKelas.pengguna_id;

      // If nama changes, try to find a new linked account, or just keep the old one?
      // Since it's automatic, if name changes we should try to link the new account.
      if (nama && nama !== existingWaliKelas.nama) {
        const matchedPengguna = await UserModel.getUserByNamaAndRole(nama, "Wali Kelas");
        if (matchedPengguna) {
           const existingPenggunaLink = await WaliKelasModel.getWaliKelasByPenggunaId(matchedPengguna.id_pengguna);
           if (!existingPenggunaLink || existingPenggunaLink.id_wali_kelas == id) {
              finalPenggunaId = matchedPengguna.id_pengguna;
           } else {
              return res.status(400).json({
                success: false,
                message: "Akun pengguna dengan nama baru tersebut sudah terikat dengan data Wali Kelas lain",
              });
           }
        } else {
           return res.status(404).json({
             success: false,
             message: `Akun pengguna dengan nama '${nama}' dan role 'Wali Kelas' tidak ditemukan.`,
           });
        }
      }

      const waliKelasData = {};
      if (nip !== undefined) waliKelasData.nip = nip;
      if (nama !== undefined) waliKelasData.nama = nama;
      if (jurusan !== undefined) waliKelasData.jurusan = jurusan;
      waliKelasData.pengguna_id = finalPenggunaId;

      const updatedWaliKelas = await WaliKelasModel.updateWaliKelas(id, waliKelasData);

      await logActivity(req, 'UPDATE', 'Wali Kelas', `Memperbarui data wali kelas: ${existingWaliKelas.nama}`);

      res.status(200).json({
        success: true,
        message: "Data wali kelas berhasil diperbarui",
        data: updatedWaliKelas,
      });
    } catch (error) {
      console.error("❌ Update wali kelas error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memperbarui data wali kelas",
        error: error.message,
      });
    }
  }

  // Delete wali kelas
  static async deleteWaliKelas(req, res) {
    try {
      const { id } = req.params;

      const existingWaliKelas = await WaliKelasModel.getWaliKelasById(id);
      if (!existingWaliKelas) {
        return res.status(404).json({
          success: false,
          message: "Wali Kelas tidak ditemukan",
        });
      }

      await WaliKelasModel.deleteWaliKelas(id);

      await logActivity(req, 'DELETE', 'Wali Kelas', `Menghapus data wali kelas: ${existingWaliKelas.nama}`);

      res.status(200).json({
        success: true,
        message: "Wali Kelas berhasil dihapus",
      });
    } catch (error) {
      console.error("❌ Delete wali kelas error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus wali kelas",
        error: error.message,
      });
    }
  }

  // Import wali kelas from Excel
  static async importWaliKelas(req, res) {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File tidak ditemukan",
        });
      }

      const workbook = xlsx.read(req.file.buffer, { type: "buffer" });
      const sheetName = workbook.SheetNames[0];
      const worksheet = workbook.Sheets[sheetName];
      const data = xlsx.utils.sheet_to_json(worksheet);

      if (data.length === 0) {
        return res.status(400).json({
          success: false,
          message: "File Excel kosong",
        });
      }

      let importedCount = 0;
      let errors = [];

      for (const row of data) {
        try {
          // If the excel specifies a user email, we could look it up.
          // For simplicity we'll just insert name, nip, jurusan. They'll need to manually link pengguna later or if the excel has pengguna_id we use it.
          const waliKelasData = {
            nip: row.nip?.toString() || null,
            nama: row.nama || "",
            jurusan: row.jurusan || "",
          };

          if (row.pengguna_id) {
             waliKelasData.pengguna_id = row.pengguna_id;
          }

          if (waliKelasData.nama && waliKelasData.jurusan) {
             const result = await WaliKelasModel.createWaliKelas(waliKelasData);
             if (result) {
               importedCount++;
             }
          } else {
             errors.push(`Row missing nama or jurusan: ${JSON.stringify(row)}`);
          }
        } catch (rowError) {
          errors.push(`Error on row: ${rowError.message}`);
        }
      }

      if (importedCount > 0) {
        await logActivity(req, 'IMPORT', 'Wali Kelas', `Mengimpor ${importedCount} data wali kelas dari file Excel`);
      }

      return res.status(200).json({
        success: true,
        message: `Berhasil mengimpor ${importedCount} data wali kelas`,
        data: {
          count: importedCount,
          errors: errors.length > 0 ? errors : undefined,
        },
      });
    } catch (error) {
      console.error("❌ Import wali kelas error:", error);
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  }
}

export default WaliKelasController;
