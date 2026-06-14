import { SiswaModel } from "../models/SiswaModel.js";
import { UserModel } from "../models/UserModel.js";
import OrangTuaModel from "../models/OrangTuaModel.js";
import xlsx from "xlsx";
import { logActivity } from "../utils/logger.js";

export class SiswaController {
  // Get all siswa
  static async getAllSiswa(req, res) {
    try {
      let siswa;
      if (req.user && req.user.role === "Wali Kelas" && req.user.jurusan) {
        siswa = await SiswaModel.getSiswaByJurusan(req.user.jurusan);
      } else {
        siswa = await SiswaModel.getAllSiswa();
      }
      res.status(200).json({
        success: true,
        message: "Data siswa berhasil diambil",
        data: siswa,
      });
    } catch (error) {
      console.error("❌ Get all siswa error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data siswa",
        error: error.message,
      });
    }
  }

  // Get siswa by ID
  static async getSiswaById(req, res) {
    try {
      const { id } = req.params;
      const siswa = await SiswaModel.getSiswaById(id);

      if (!siswa) {
        return res.status(404).json({
          success: false,
          message: "Siswa tidak ditemukan",
        });
      }

      res.status(200).json({
        success: true,
        message: "Data siswa berhasil diambil",
        data: siswa,
      });
    } catch (error) {
      console.error("❌ Get siswa by ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data siswa",
        error: error.message,
      });
    }
  }

  // Get siswa by jurusan
  static async getSiswaByJurusan(req, res) {
    try {
      const { jurusan } = req.params;
      const siswa = await SiswaModel.getSiswaByJurusan(jurusan);

      res.status(200).json({
        success: true,
        message: `Data siswa jurusan ${jurusan} berhasil diambil`,
        data: siswa,
      });
    } catch (error) {
      console.error("❌ Get siswa by jurusan error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data siswa",
        error: error.message,
      });
    }
  }

  // Create siswa
  static async createSiswa(req, res) {
    try {
      const {
        nis,
        nama_siswa,
        tempat_lahir,
        tanggal_lahir,
        agama,
        alamat,
        telepon,
        jurusan,
        hobi,
        cita_cita,
        pengguna_id,
      } = req.body;

      // Validasi input
      if (
        !nis ||
        !nama_siswa ||
        !tempat_lahir ||
        !tanggal_lahir ||
        !agama ||
        !alamat ||
        !telepon ||
        !jurusan
      ) {
        return res.status(400).json({
          success: false,
          message: "Data siswa tidak lengkap",
        });
      }

      // Check if NIS already exists
      const existingSiswa = await SiswaModel.getSiswaByNIS(nis);
      if (existingSiswa) {
        return res.status(400).json({
          success: false,
          message: "NIS sudah terdaftar",
        });
      }

      // Cek otomatis pengguna_id jika tidak disediakan
      let finalPenggunaId = pengguna_id;
      if (!finalPenggunaId && nama_siswa) {
        const matchedPengguna = await UserModel.getUserByNamaAndRole(nama_siswa, "Siswa");
        if (matchedPengguna) {
          const existingPenggunaLink = await SiswaModel.getSiswaByPenggunaId(matchedPengguna.id_pengguna);
          if (!existingPenggunaLink) {
            finalPenggunaId = matchedPengguna.id_pengguna;
          }
        }
      }

      const siswaData = {
        nis,
        nama_siswa,
        tempat_lahir,
        tanggal_lahir,
        agama,
        alamat,
        telepon,
        jurusan,
        hobi,
        cita_cita,
        pengguna_id: finalPenggunaId,
      };

      const newSiswa = await SiswaModel.createSiswa(siswaData);

      await logActivity(req, 'CREATE', 'Siswa', `Menambahkan data siswa baru: ${nama_siswa} (NIS: ${nis})`);

      res.status(201).json({
        success: true,
        message: "Siswa berhasil ditambahkan",
        data: newSiswa,
      });
    } catch (error) {
      console.error("❌ Create siswa error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menambahkan siswa",
        error: error.message,
      });
    }
  }

  // Update siswa
  static async updateSiswa(req, res) {
    try {
      const { id } = req.params;
      const {
        nis,
        nama_siswa,
        tempat_lahir,
        tanggal_lahir,
        agama,
        alamat,
        telepon,
        jurusan,
        hobi,
        cita_cita,
        pengguna_id,
        is_active,
      } = req.body;

      // Check if siswa exists
      const existingSiswa = await SiswaModel.getSiswaById(id);
      if (!existingSiswa) {
        return res.status(404).json({
          success: false,
          message: "Siswa tidak ditemukan",
        });
      }

      // Check if NIS is being changed and if it already exists
      if (nis && nis !== existingSiswa.nis) {
        const siswaWithNIS = await SiswaModel.getSiswaByNIS(nis);
        if (siswaWithNIS) {
          return res.status(400).json({
            success: false,
            message: "NIS sudah digunakan siswa lain",
          });
        }
      }

      const siswaData = {};
      if (nis !== undefined) siswaData.nis = nis;
      if (nama_siswa !== undefined) siswaData.nama_siswa = nama_siswa;
      if (tempat_lahir !== undefined) siswaData.tempat_lahir = tempat_lahir;
      if (tanggal_lahir !== undefined) siswaData.tanggal_lahir = tanggal_lahir;
      if (agama !== undefined) siswaData.agama = agama;
      if (alamat !== undefined) siswaData.alamat = alamat;
      if (telepon !== undefined) siswaData.telepon = telepon;
      if (jurusan !== undefined) siswaData.jurusan = jurusan;
      if (hobi !== undefined) siswaData.hobi = hobi;
      if (cita_cita !== undefined) siswaData.cita_cita = cita_cita;
      // Cek otomatis pengguna_id jika nama_siswa berubah
      let finalPenggunaId = pengguna_id !== undefined ? pengguna_id : existingSiswa.pengguna_id;
      if (!finalPenggunaId || (nama_siswa && nama_siswa !== existingSiswa.nama_siswa)) {
        const matchedPengguna = await UserModel.getUserByNamaAndRole(nama_siswa || existingSiswa.nama_siswa, "Siswa");
        if (matchedPengguna) {
          const existingPenggunaLink = await SiswaModel.getSiswaByPenggunaId(matchedPengguna.id_pengguna);
          if (!existingPenggunaLink || existingPenggunaLink.id_siswa == id) {
            finalPenggunaId = matchedPengguna.id_pengguna;
          }
        }
      }

      if (finalPenggunaId !== undefined) siswaData.pengguna_id = finalPenggunaId;
      if (is_active !== undefined) siswaData.is_active = is_active;

      const updatedSiswa = await SiswaModel.updateSiswa(id, siswaData);

      await logActivity(req, 'UPDATE', 'Siswa', `Memperbarui data siswa: ${existingSiswa.nama_siswa} (NIS: ${existingSiswa.nis})`);

      res.status(200).json({
        success: true,
        message: "Data siswa berhasil diperbarui",
        data: updatedSiswa,
      });
    } catch (error) {
      console.error("❌ Update siswa error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memperbarui data siswa",
        error: error.message,
      });
    }
  }

  // Delete siswa
  static async deleteSiswa(req, res) {
    try {
      const { id } = req.params;

      // Check if siswa exists
      const existingSiswa = await SiswaModel.getSiswaById(id);
      if (!existingSiswa) {
        return res.status(404).json({
          success: false,
          message: "Siswa tidak ditemukan",
        });
      }

      await SiswaModel.deleteSiswa(id);

      await logActivity(req, 'DELETE', 'Siswa', `Menghapus data siswa: ${existingSiswa.nama_siswa} (NIS: ${existingSiswa.nis})`);

      res.status(200).json({
        success: true,
        message: "Siswa berhasil dihapus",
      });
    } catch (error) {
      console.error("❌ Delete siswa error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus siswa",
        error: error.message,
      });
    }
  }

  // Get siswa by pengguna ID (for logged-in siswa user)
  static async getSiswaByPenggunaId(req, res) {
    try {
      const { penggunaId } = req.params;

      // First try to get siswa by pengguna_id
      let siswa = await SiswaModel.getSiswaByPenggunaId(penggunaId);

      // Fallback: if not found, try to match by nama from pengguna
      if (!siswa) {
        console.log(
          `Siswa not found by pengguna_id ${penggunaId}, trying fallback by nama...`,
        );
        const pengguna = await UserModel.getUserById(penggunaId);
        if (pengguna && pengguna.nama) {
          siswa = await SiswaModel.getSiswaByNama(pengguna.nama);

          // If found, update siswa to link with pengguna_id for future queries
          if (siswa) {
            console.log(
              `Found siswa by nama, linking pengguna_id ${penggunaId} to siswa ${siswa.id_siswa}`,
            );
            await SiswaModel.updateSiswa(siswa.id_siswa, {
              pengguna_id: penggunaId,
            });
          }
        }
      }

      if (!siswa) {
        return res.status(404).json({
          success: false,
          message: "Data siswa tidak ditemukan untuk pengguna ini",
        });
      }

      res.status(200).json({
        success: true,
        message: "Data siswa berhasil diambil",
        data: siswa,
      });
    } catch (error) {
      console.error("❌ Get siswa by pengguna ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data siswa",
        error: error.message,
      });
    }
  }

  // Get distinct jurusan
  static async getDistinctJurusan(req, res) {
    try {
      const jurusan = await SiswaModel.getDistinctJurusan();
      res.status(200).json({
        success: true,
        message: "Data jurusan berhasil diambil",
        data: jurusan,
      });
    } catch (error) {
      console.error("❌ Get distinct jurusan error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data jurusan",
        error: error.message,
      });
    }
  }

  // Delete siswa by jurusan (bulk delete with cascade)
  static async deleteSiswaByJurusan(req, res) {
    try {
      const { jurusan } = req.params;

      if (!jurusan) {
        return res.status(400).json({
          success: false,
          message: "Jurusan harus diisi",
        });
      }

      // Get siswa list first to know what to delete
      const siswaList = await SiswaModel.getSiswaByJurusan(jurusan);

      if (!siswaList || siswaList.length === 0) {
        return res.status(404).json({
          success: false,
          message: `Tidak ada siswa dengan jurusan ${jurusan}`,
        });
      }

      // Collect pengguna IDs and nama for deletion
      const penggunaIds = siswaList.map((s) => s.pengguna_id).filter(Boolean);
      const siswaIds = siswaList.map((s) => s.id_siswa);
      const siswaNames = siswaList.map((s) => s.nama_siswa);

      // Delete orang_tua first (to avoid foreign key constraint)
      for (const siswaId of siswaIds) {
        try {
          await OrangTuaModel.deleteOrangTuaBySiswaId(siswaId);
          console.log(`✅ Deleted orang_tua for siswa ${siswaId}`);
        } catch (err) {
          console.error(
            `Failed to delete orang_tua for siswa ${siswaId}:`,
            err.message,
          );
        }
      }

      // Delete siswa
      const result = await SiswaModel.deleteSiswaByJurusan(jurusan);

      // Delete related pengguna (users)
      let deletedPenggunaCount = 0;

      // Method 1: Delete by pengguna_id if exists
      if (penggunaIds.length > 0) {
        for (const penggunaId of penggunaIds) {
          try {
            await UserModel.deleteUser(penggunaId);
            console.log(`✅ Deleted pengguna by ID ${penggunaId}`);
            deletedPenggunaCount++;
          } catch (err) {
            console.error(
              `Failed to delete pengguna ${penggunaId}:`,
              err.message,
            );
          }
        }
      }

      // Method 2: Fallback - Delete by nama_siswa and role 'Siswa'
      for (const namaSiswa of siswaNames) {
        try {
          const pengguna = await UserModel.getUserByNamaAndRole(
            namaSiswa,
            "Siswa",
          );
          if (pengguna && !penggunaIds.includes(pengguna.id_pengguna)) {
            await UserModel.deleteUser(pengguna.id_pengguna);
            console.log(`✅ Deleted pengguna by nama ${namaSiswa}`);
            deletedPenggunaCount++;
          }
        } catch (err) {
          console.error(
            `Failed to delete pengguna for siswa ${namaSiswa}:`,
            err.message,
          );
        }
      }

      await logActivity(req, 'DELETE', 'Siswa', `Menghapus massal ${result.deletedCount} data siswa jurusan ${jurusan}`);

      res.status(200).json({
        success: true,
        message: `Berhasil menghapus ${result.deletedCount} data siswa jurusan ${jurusan}`,
        data: {
          deletedSiswa: result.deletedCount,
          deletedPengguna: deletedPenggunaCount,
          jurusan: jurusan,
        },
      });
    } catch (error) {
      console.error("❌ Delete siswa by jurusan error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus data siswa",
        error: error.message,
      });
    }
  }

  // Import siswa from Excel
  static async importSiswa(req, res) {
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
          // Check if NIS already exists
          const existingSiswa = await SiswaModel.getSiswaByNIS(
            row.nis?.toString(),
          );
          if (existingSiswa) {
            errors.push(`NIS ${row.nis}: Sudah terdaftar`);
            continue;
          }

          const siswaData = {
            nis: row.nis?.toString() || "",
            nama_siswa: row.nama_siswa || "",
            tempat_lahir: row.tempat_lahir || "",
            tanggal_lahir: row.tanggal_lahir
              ? new Date(row.tanggal_lahir)
              : null,
            agama: row.agama || "",
            alamat: row.alamat || "",
            telepon: row.telepon?.toString() || "",
            jurusan: row.jurusan || "",
            hobi: row.hobi || null,
            cita_cita: row.cita_cita || null,
          };

          // Sistem otomatis mencari pengguna_id
          if (siswaData.nama_siswa) {
            const matchedPengguna = await UserModel.getUserByNamaAndRole(siswaData.nama_siswa, "Siswa");
            if (matchedPengguna) {
              const existingPenggunaLink = await SiswaModel.getSiswaByPenggunaId(matchedPengguna.id_pengguna);
              if (!existingPenggunaLink) {
                siswaData.pengguna_id = matchedPengguna.id_pengguna;
              }
            }
          }

          const result = await SiswaModel.createSiswa(siswaData);
          if (result) {
            importedCount++;
          }
        } catch (rowError) {
          errors.push(`NIS ${row.nis}: ${rowError.message}`);
        }
      }

      if (importedCount > 0) {
        await logActivity(req, 'IMPORT', 'Siswa', `Mengimpor ${importedCount} data siswa dari file Excel`);
      }

      return res.status(200).json({
        success: true,
        message: `Berhasil mengimpor ${importedCount} data siswa`,
        data: {
          count: importedCount,
          errors: errors.length > 0 ? errors : undefined,
        },
      });
    } catch (error) {
      console.error("❌ Import siswa error:", error);
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  }
}
