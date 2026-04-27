import OrangTuaModel from "../models/OrangTuaModel.js";
import { UserModel } from "../models/UserModel.js";
import { SiswaModel } from "../models/SiswaModel.js";
import xlsx from "xlsx";

const OrangTuaController = {
  // Get all orang tua
  async getAll(req, res) {
    try {
      const result = await OrangTuaModel.getAllOrangTua();

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data orang tua",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil diambil",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Get orang tua by ID
  async getById(req, res) {
    try {
      const { id } = req.params;

      const result = await OrangTuaModel.getOrangTuaById(id);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data orang tua",
          error: result.error.message,
        });
      }

      if (!result.data) {
        return res.status(404).json({
          success: false,
          message: "Data orang tua tidak ditemukan",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil diambil",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Get orang tua by siswa ID
  async getBySiswaId(req, res) {
    try {
      const { siswaId } = req.params;

      const result = await OrangTuaModel.getOrangTuaBySiswaId(siswaId);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data orang tua",
          error: result.error.message,
        });
      }

      if (!result.data) {
        return res.status(404).json({
          success: false,
          message: "Data orang tua tidak ditemukan untuk siswa ini",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil diambil",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Create orang tua
  async create(req, res) {
    try {
      const {
        siswa_id,
        nama_ayah,
        tempat_lahir_ayah,
        tanggal_lahir_ayah,
        nama_ibu,
        tempat_lahir_ibu,
        tanggal_lahir_ibu,
        alamat,
        telepon,
        status,
        pengguna_id,
      } = req.body;

      // Validasi field required
      if (
        !siswa_id ||
        !nama_ayah ||
        !nama_ibu ||
        !alamat ||
        !telepon ||
        !status
      ) {
        return res.status(400).json({
          success: false,
          message:
            "Field siswa_id, nama_ayah, nama_ibu, alamat, telepon, dan status wajib diisi",
        });
      }

      // Validasi status
      if (!["Kawin", "Cerai"].includes(status)) {
        return res.status(400).json({
          success: false,
          message: "Status harus 'Kawin' atau 'Cerai'",
        });
      }

      // Cek apakah siswa sudah punya data orang tua
      const existingOrangTua =
        await OrangTuaModel.checkSiswaHasOrangTua(siswa_id);
      if (existingOrangTua.data) {
        return res.status(400).json({
          success: false,
          message: "Siswa ini sudah memiliki data orang tua",
        });
      }

      const result = await OrangTuaModel.createOrangTua({
        siswa_id,
        nama_ayah,
        tempat_lahir_ayah,
        tanggal_lahir_ayah,
        nama_ibu,
        tempat_lahir_ibu,
        tanggal_lahir_ibu,
        alamat,
        telepon,
        status,
        pengguna_id,
      });

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal menambahkan data orang tua",
          error: result.error.message,
        });
      }

      return res.status(201).json({
        success: true,
        message: "Data orang tua berhasil ditambahkan",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Update orang tua
  async update(req, res) {
    try {
      const { id } = req.params;
      const {
        siswa_id,
        nama_ayah,
        tempat_lahir_ayah,
        tanggal_lahir_ayah,
        nama_ibu,
        tempat_lahir_ibu,
        tanggal_lahir_ibu,
        alamat,
        telepon,
        status,
        pengguna_id,
      } = req.body;

      // Cek apakah orang tua ada
      const existingData = await OrangTuaModel.getOrangTuaById(id);
      if (!existingData.data) {
        return res.status(404).json({
          success: false,
          message: "Data orang tua tidak ditemukan",
        });
      }

      // Validasi status jika ada
      if (status && !["Kawin", "Cerai"].includes(status)) {
        return res.status(400).json({
          success: false,
          message: "Status harus 'Kawin' atau 'Cerai'",
        });
      }

      // Jika siswa_id diubah, cek apakah siswa baru sudah punya orang tua
      if (siswa_id && siswa_id !== existingData.data.siswa_id) {
        const existingOrangTua = await OrangTuaModel.checkSiswaHasOrangTua(
          siswa_id,
          id,
        );
        if (existingOrangTua.data) {
          return res.status(400).json({
            success: false,
            message: "Siswa ini sudah memiliki data orang tua",
          });
        }
      }

      const result = await OrangTuaModel.updateOrangTua(id, {
        siswa_id,
        nama_ayah,
        tempat_lahir_ayah,
        tanggal_lahir_ayah,
        nama_ibu,
        tempat_lahir_ibu,
        tanggal_lahir_ibu,
        alamat,
        telepon,
        status,
        pengguna_id,
      });

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengupdate data orang tua",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil diupdate",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Delete orang tua
  async delete(req, res) {
    try {
      const { id } = req.params;

      // Cek apakah orang tua ada
      const existingData = await OrangTuaModel.getOrangTuaById(id);
      if (!existingData.data) {
        return res.status(404).json({
          success: false,
          message: "Data orang tua tidak ditemukan",
        });
      }

      const result = await OrangTuaModel.deleteOrangTua(id);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal menghapus data orang tua",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil dihapus",
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Get orang tua by pengguna ID (for logged-in orang tua user)
  async getByPenggunaId(req, res) {
    try {
      const { penggunaId } = req.params;

      // First try to get orang tua by pengguna_id
      let result = await OrangTuaModel.getOrangTuaByPenggunaId(penggunaId);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data orang tua",
          error: result.error.message,
        });
      }

      // Fallback: if not found, try to match by nama from pengguna
      if (!result.data) {
        console.log(
          `Orang tua not found by pengguna_id ${penggunaId}, trying fallback by nama...`,
        );
        const pengguna = await UserModel.getUserById(penggunaId);
        if (pengguna && pengguna.nama) {
          result = await OrangTuaModel.getOrangTuaByNama(pengguna.nama);

          // If found, update orang_tua to link with pengguna_id for future queries
          if (result.data) {
            console.log(
              `Found orang tua by nama, linking pengguna_id ${penggunaId} to orang_tua ${result.data.id_orangtua}`,
            );
            await OrangTuaModel.updateOrangTua(result.data.id_orangtua, {
              pengguna_id: penggunaId,
            });
          }
        }
      }

      if (!result.data) {
        return res.status(404).json({
          success: false,
          message: "Data orang tua tidak ditemukan untuk pengguna ini",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data orang tua berhasil diambil",
        data: result.data,
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Import orang tua from Excel
  async importOrangTua(req, res) {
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
          // Find siswa by NIS (support both 'nis' and 'nis_siswa' column names)
          const nisValue = (row.nis_siswa || row.nis)?.toString();

          if (!nisValue) {
            errors.push(`Baris tidak memiliki kolom NIS`);
            continue;
          }

          const siswaData = await SiswaModel.getSiswaByNIS(nisValue);

          if (!siswaData) {
            errors.push(`NIS ${nisValue}: Siswa tidak ditemukan`);
            continue;
          }

          // Check if siswa already has orang tua
          const existingOrangTua = await OrangTuaModel.checkSiswaHasOrangTua(
            siswaData.id_siswa,
          );
          if (existingOrangTua.data) {
            errors.push(`NIS ${nisValue}: Siswa sudah memiliki data orang tua`);
            continue;
          }

          const orangTuaData = {
            siswa_id: siswaData.id_siswa,
            nama_ayah: row.nama_ayah || "",
            tempat_lahir_ayah: row.tempat_lahir_ayah || null,
            tanggal_lahir_ayah: row.tanggal_lahir_ayah
              ? new Date(row.tanggal_lahir_ayah)
              : null,
            nama_ibu: row.nama_ibu || "",
            tempat_lahir_ibu: row.tempat_lahir_ibu || null,
            tanggal_lahir_ibu: row.tanggal_lahir_ibu
              ? new Date(row.tanggal_lahir_ibu)
              : null,
            alamat: row.alamat || "",
            telepon: row.telepon?.toString() || "",
            status: ["Kawin", "Cerai"].includes(row.status)
              ? row.status
              : "Kawin",
          };

          const result = await OrangTuaModel.createOrangTua(orangTuaData);
          if (result.data) {
            importedCount++;
          } else if (result.error) {
            errors.push(`NIS ${nisValue}: ${result.error.message}`);
          }
        } catch (rowError) {
          errors.push(`NIS ${nisValue}: ${rowError.message}`);
        }
      }

      return res.status(200).json({
        success: true,
        message: `Berhasil mengimpor ${importedCount} data orang tua`,
        data: {
          count: importedCount,
          errors: errors.length > 0 ? errors : undefined,
        },
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },
};

export default OrangTuaController;
