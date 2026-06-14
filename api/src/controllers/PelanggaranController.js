import PelanggaranModel from "../models/PelanggaranModel.js";
import DaftarPelanggaranModel from "../models/DaftarPelanggaranModel.js";
import xlsx from "xlsx";
import { logActivity } from "../utils/logger.js";

const PelanggaranController = {
  // Get all pelanggaran
  async getAll(req, res) {
    try {
      const result = await PelanggaranModel.getAllPelanggaran();

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data pelanggaran",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran berhasil diambil",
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

  // Get active pelanggaran only
  async getActive(req, res) {
    try {
      const result = await PelanggaranModel.getActivePelanggaran();

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data pelanggaran aktif",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran aktif berhasil diambil",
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

  // Get pelanggaran by ID
  async getById(req, res) {
    try {
      const { id } = req.params;

      const result = await PelanggaranModel.getPelanggaranById(id);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data pelanggaran",
          error: result.error.message,
        });
      }

      if (!result.data) {
        return res.status(404).json({
          success: false,
          message: "Data pelanggaran tidak ditemukan",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran berhasil diambil",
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

  // Get pelanggaran by jenis
  async getByJenis(req, res) {
    try {
      const { jenis } = req.params;

      const result = await PelanggaranModel.getPelanggaranByJenis(jenis);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengambil data pelanggaran",
          error: result.error.message,
        });
      }

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran berhasil diambil",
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

  // Create pelanggaran
  async create(req, res) {
    try {
      const {
        tanggal,
        kode_pelanggaran,
        jenis_pelanggaran,
        point,
        hukuman,
        is_active,
      } = req.body;

      // Validasi field required
      if (!kode_pelanggaran || !jenis_pelanggaran || !point || !hukuman) {
        return res.status(400).json({
          success: false,
          message:
            "Field kode_pelanggaran, jenis_pelanggaran, point, dan hukuman wajib diisi",
        });
      }

      // Validasi point harus positif
      if (point <= 0) {
        return res.status(400).json({
          success: false,
          message: "Point harus lebih dari 0",
        });
      }

      // Cek apakah kode sudah ada
      const existingKode =
        await PelanggaranModel.checkKodeExists(kode_pelanggaran);
      if (existingKode.data) {
        return res.status(400).json({
          success: false,
          message: "Kode pelanggaran sudah digunakan",
        });
      }

      const result = await PelanggaranModel.createPelanggaran({
        tanggal,
        kode_pelanggaran,
        jenis_pelanggaran,
        point,
        hukuman,
        is_active,
      });

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal menambahkan data pelanggaran",
          error: result.error.message,
        });
      }

      await logActivity(req, 'CREATE', 'Pelanggaran', `Menambahkan jenis pelanggaran baru: ${jenis_pelanggaran} (Kode: ${kode_pelanggaran})`);

      return res.status(201).json({
        success: true,
        message: "Data pelanggaran berhasil ditambahkan",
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

  // Update pelanggaran
  async update(req, res) {
    try {
      const { id } = req.params;
      const {
        tanggal,
        kode_pelanggaran,
        jenis_pelanggaran,
        point,
        hukuman,
        is_active,
      } = req.body;

      // Cek apakah pelanggaran ada
      const existingData = await PelanggaranModel.getPelanggaranById(id);
      if (!existingData.data) {
        return res.status(404).json({
          success: false,
          message: "Data pelanggaran tidak ditemukan",
        });
      }

      // Validasi point jika ada
      if (point !== undefined && point <= 0) {
        return res.status(400).json({
          success: false,
          message: "Point harus lebih dari 0",
        });
      }

      // Jika kode diubah, cek apakah kode baru sudah ada
      if (
        kode_pelanggaran &&
        kode_pelanggaran !== existingData.data.kode_pelanggaran
      ) {
        const existingKode = await PelanggaranModel.checkKodeExists(
          kode_pelanggaran,
          id,
        );
        if (existingKode.data) {
          return res.status(400).json({
            success: false,
            message: "Kode pelanggaran sudah digunakan",
          });
        }
      }

      const result = await PelanggaranModel.updatePelanggaran(id, {
        tanggal,
        kode_pelanggaran,
        jenis_pelanggaran,
        point,
        hukuman,
        is_active,
      });

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal mengupdate data pelanggaran",
          error: result.error.message,
        });
      }

      await logActivity(req, 'UPDATE', 'Pelanggaran', `Memperbarui jenis pelanggaran: ${existingData.data.jenis_pelanggaran}`);

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran berhasil diupdate",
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

  // Delete pelanggaran
  async delete(req, res) {
    try {
      const { id } = req.params;

      // Cek apakah pelanggaran ada
      const existingData = await PelanggaranModel.getPelanggaranById(id);
      if (!existingData.data) {
        return res.status(404).json({
          success: false,
          message: "Data pelanggaran tidak ditemukan",
        });
      }

      // Hapus semua daftar pelanggaran yang terkait terlebih dahulu
      await DaftarPelanggaranModel.deleteDaftarPelanggaranByPelanggaranId(id);

      const result = await PelanggaranModel.deletePelanggaran(id);

      if (result.error) {
        return res.status(500).json({
          success: false,
          message: "Gagal menghapus data pelanggaran",
          error: result.error.message,
        });
      }

      await logActivity(req, 'DELETE', 'Pelanggaran', `Menghapus jenis pelanggaran: ${existingData.data.jenis_pelanggaran}`);

      return res.status(200).json({
        success: true,
        message: "Data pelanggaran berhasil dihapus",
      });
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Internal server error",
        error: error.message,
      });
    }
  },

  // Import pelanggaran from Excel
  async importPelanggaran(req, res) {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File tidak ditemukan",
        });
      }

      // Read Excel file from buffer
      const workbook = xlsx.read(req.file.buffer, { type: "buffer" });
      const sheetName = workbook.SheetNames[0];
      const worksheet = workbook.Sheets[sheetName];
      const data = xlsx.utils.sheet_to_json(worksheet);

      if (data.length === 0) {
        return res.status(400).json({
          success: false,
          message: "File Excel kosong atau format tidak valid",
        });
      }

      let importedCount = 0;
      const errors = [];

      for (let i = 0; i < data.length; i++) {
        const row = data[i];
        const rowNumber = i + 2; // Excel row number (1-indexed + header)

        try {
          // Get values from row
          const tanggal = row.tanggal || row.Tanggal || null;
          const kode_pelanggaran =
            row.kode_pelanggaran || row.Kode_Pelanggaran || row.kode || null;
          const jenis_pelanggaran =
            row.jenis_pelanggaran || row.Jenis_Pelanggaran || row.jenis || null;
          const point = row.point || row.Point || 0;
          const hukuman = row.hukuman || row.Hukuman || "peringatan lisan";

          // Validate required fields
          if (!kode_pelanggaran || !jenis_pelanggaran) {
            errors.push(
              `Baris ${rowNumber}: Kode atau jenis pelanggaran kosong`,
            );
            continue;
          }

          // Check if kode already exists
          const existingKode =
            await PelanggaranModel.checkKodeExists(kode_pelanggaran);
          if (existingKode.data) {
            errors.push(
              `Baris ${rowNumber}: Kode ${kode_pelanggaran} sudah ada`,
            );
            continue;
          }

          // Format tanggal if needed
          let formattedTanggal = null;
          if (tanggal) {
            if (typeof tanggal === "number") {
              // Excel serial date
              const excelDate = new Date((tanggal - 25569) * 86400 * 1000);
              formattedTanggal = excelDate.toISOString().split("T")[0];
            } else if (typeof tanggal === "string") {
              // Try to parse string date
              const parsedDate = new Date(tanggal);
              if (!isNaN(parsedDate.getTime())) {
                formattedTanggal = parsedDate.toISOString().split("T")[0];
              }
            }
          }

          // Create pelanggaran
          const result = await PelanggaranModel.createPelanggaran({
            tanggal: formattedTanggal || new Date().toISOString().split("T")[0],
            kode_pelanggaran,
            jenis_pelanggaran,
            point: parseInt(point) || 1,
            hukuman: hukuman.toLowerCase(),
            is_active: true,
          });

          if (result.error) {
            errors.push(`Baris ${rowNumber}: ${result.error.message}`);
          } else {
            importedCount++;
          }
        } catch (rowError) {
          errors.push(`Baris ${rowNumber}: ${rowError.message}`);
        }
      }

      if (importedCount > 0) {
        await logActivity(req, 'IMPORT', 'Pelanggaran', `Mengimpor ${importedCount} jenis pelanggaran dari file Excel`);
      }

      return res.status(200).json({
        success: true,
        message: `Berhasil mengimport ${importedCount} data pelanggaran`,
        imported: importedCount,
        errors: errors.length > 0 ? errors : undefined,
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

export default PelanggaranController;
