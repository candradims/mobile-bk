import { UserModel } from "../models/UserModel.js";
import * as XLSX from "xlsx";
import { logActivity } from "../utils/logger.js";

export class PenggunaController {
  // Get all users
  static async getAllUsers(req, res) {
    try {
      const users = await UserModel.getAllUsers();

      // Remove password dari response
      const usersWithoutPassword = users.map((user) => {
        const { password, ...userWithoutPassword } = user;
        return userWithoutPassword;
      });

      res.status(200).json({
        success: true,
        message: "Data pengguna berhasil diambil",
        data: usersWithoutPassword,
      });
    } catch (error) {
      console.error("❌ Get all users error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data pengguna",
        error: error.message,
      });
    }
  }

  // Get user by ID
  static async getUserById(req, res) {
    try {
      const { id } = req.params;

      if (!id) {
        return res.status(400).json({
          success: false,
          message: "ID pengguna wajib diisi",
        });
      }

      const user = await UserModel.getUserById(parseInt(id));

      if (!user) {
        return res.status(404).json({
          success: false,
          message: "Pengguna tidak ditemukan",
        });
      }

      // Untuk detail, tampilkan password juga
      res.status(200).json({
        success: true,
        message: "Data pengguna berhasil diambil",
        data: user,
      });
    } catch (error) {
      console.error("❌ Get user by ID error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data pengguna",
        error: error.message,
      });
    }
  }

  // Create new user
  static async createUser(req, res) {
    try {
      const { nama, email, password, role } = req.body;

      if (!nama || !email || !password || !role) {
        return res.status(400).json({
          success: false,
          message: "Semua field wajib diisi",
        });
      }

      // Validasi role
      const validRoles = ["Guru BK", "Siswa", "Orang Tua", "Wali Kelas"];
      if (!validRoles.includes(role)) {
        return res.status(400).json({
          success: false,
          message: `Role tidak valid. Role harus: ${validRoles.join(", ")}`,
        });
      }

      // Check if email already exists
      const existingUser = await UserModel.getUserByEmail(email);
      if (existingUser) {
        return res.status(409).json({
          success: false,
          message: "Email sudah terdaftar",
        });
      }

      // Create new user
      const newUser = await UserModel.createUser({
        nama,
        email,
        password,
        role,
        tanggal_daftar: new Date().toISOString().split("T")[0],
        is_active: true,
      });

      // Response tanpa password
      const { password: _, ...userResponse } = newUser[0];

      await logActivity(req, 'CREATE', 'Pengguna', `Menambahkan akun pengguna baru: ${nama} (${role})`);

      res.status(201).json({
        success: true,
        message: "Pengguna berhasil dibuat",
        data: userResponse,
      });
    } catch (error) {
      console.error("❌ Create user error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal membuat pengguna",
        error: error.message,
      });
    }
  }

  // Update user
  static async updateUser(req, res) {
    try {
      const { id } = req.params;
      const updateData = req.body;

      if (!id) {
        return res.status(400).json({
          success: false,
          message: "ID pengguna wajib diisi",
        });
      }

      // Check if user exists
      const existingUser = await UserModel.getUserById(parseInt(id));
      if (!existingUser) {
        return res.status(404).json({
          success: false,
          message: "Pengguna tidak ditemukan",
        });
      }

      // Validasi role jika ada
      if (updateData.role) {
        const validRoles = ["Guru BK", "Siswa", "Orang Tua", "Wali Kelas"];
        if (!validRoles.includes(updateData.role)) {
          return res.status(400).json({
            success: false,
            message: `Role tidak valid. Role harus: ${validRoles.join(", ")}`,
          });
        }
      }

      // Check if email already used by another user
      if (updateData.email && updateData.email !== existingUser.email) {
        const emailExists = await UserModel.getUserByEmail(updateData.email);
        if (emailExists) {
          return res.status(409).json({
            success: false,
            message: "Email sudah digunakan oleh pengguna lain",
          });
        }
      }

      // Update user
      const updatedUser = await UserModel.updateUser(parseInt(id), updateData);

      // Response tanpa password
      const { password, ...userResponse } = updatedUser[0];

      await logActivity(req, 'UPDATE', 'Pengguna', `Memperbarui akun pengguna: ${existingUser.nama}`);

      res.status(200).json({
        success: true,
        message: "Pengguna berhasil diperbarui",
        data: userResponse,
      });
    } catch (error) {
      console.error("❌ Update user error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memperbarui pengguna",
        error: error.message,
      });
    }
  }

  // Delete user
  static async deleteUser(req, res) {
    try {
      const { id } = req.params;

      if (!id) {
        return res.status(400).json({
          success: false,
          message: "ID pengguna wajib diisi",
        });
      }

      // Check if user exists
      const existingUser = await UserModel.getUserById(parseInt(id));
      if (!existingUser) {
        return res.status(404).json({
          success: false,
          message: "Pengguna tidak ditemukan",
        });
      }

      // Delete user
      await UserModel.deleteUser(parseInt(id));

      await logActivity(req, 'DELETE', 'Pengguna', `Menghapus akun pengguna: ${existingUser.nama} (${existingUser.role})`);

      res.status(200).json({
        success: true,
        message: "Pengguna berhasil dihapus",
      });
    } catch (error) {
      console.error("❌ Delete user error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus pengguna",
        error: error.message,
      });
    }
  }

  // Get users by role
  static async getUsersByRole(req, res) {
    try {
      const { role } = req.params;

      const validRoles = ["Guru BK", "Siswa", "Orang Tua", "Wali Kelas"];
      if (!validRoles.includes(role)) {
        return res.status(400).json({
          success: false,
          message: `Role tidak valid. Role harus: ${validRoles.join(", ")}`,
        });
      }

      const users = await UserModel.getUsersByRole(role);

      // Remove password dari response
      const usersWithoutPassword = users.map((user) => {
        const { password, ...userWithoutPassword } = user;
        return userWithoutPassword;
      });

      res.status(200).json({
        success: true,
        message: `Data pengguna dengan role ${role} berhasil diambil`,
        data: usersWithoutPassword,
      });
    } catch (error) {
      console.error("❌ Get users by role error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data pengguna",
        error: error.message,
      });
    }
  }

  // Import users from Excel file
  static async importUsers(req, res) {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File Excel wajib diupload",
        });
      }

      console.log("📁 Processing uploaded file:", req.file.originalname);

      // Parse Excel file from buffer
      const workbook = XLSX.read(req.file.buffer, {
        type: "buffer",
        cellDates: true,
        cellText: false,
        raw: false,
      });

      const firstSheetName = workbook.SheetNames[0];
      const worksheet = workbook.Sheets[firstSheetName];
      const jsonData = XLSX.utils.sheet_to_json(worksheet);

      console.log("📊 Parsed rows:", jsonData.length);

      if (jsonData.length === 0) {
        return res.status(400).json({
          success: false,
          message: "File Excel kosong atau tidak memiliki data",
        });
      }

      const results = {
        success: [],
        failed: [],
      };

      const validRoles = ["Guru BK", "Siswa", "Orang Tua", "Wali Kelas"];

      for (const row of jsonData) {
        try {
          // Map column names (case-insensitive)
          const rowLower = {};
          Object.keys(row).forEach((key) => {
            rowLower[key.toLowerCase().trim()] = row[key];
          });

          const nama =
            row.nama ||
            row.name ||
            row.Nama ||
            row.Name ||
            rowLower.nama ||
            rowLower.name ||
            "";

          const email = row.email || row.Email || rowLower.email || "";

          const password =
            row.password ||
            row.Password ||
            row.kata_sandi ||
            row.sandi ||
            rowLower.password ||
            rowLower.kata_sandi ||
            rowLower.sandi ||
            "default123";

          let role = row.role || row.Role || rowLower.role || "";

          // Normalize role
          if (role) {
            const roleLower = role.toString().toLowerCase().trim();
            if (roleLower === "admin" || roleLower === "guru bk" || roleLower === "gurubk") role = "Guru BK";
            else if (roleLower === "siswa") role = "Siswa";
            else if (roleLower === "orang tua" || roleLower === "orangtua")
              role = "Orang Tua";
            else if (roleLower === "wali kelas" || roleLower === "walikelas")
              role = "Wali Kelas";
          }

          // Validate required fields
          if (!nama || !email || !role) {
            results.failed.push({
              nama: nama || "Unknown",
              error: "Data tidak lengkap (nama, email, atau role kosong)",
            });
            continue;
          }

          // Validate role
          if (!validRoles.includes(role)) {
            results.failed.push({
              nama,
              error: `Role tidak valid: ${role}`,
            });
            continue;
          }

          // Check if email already exists
          const existingUser = await UserModel.getUserByEmail(email);
          if (existingUser) {
            results.failed.push({
              nama,
              error: `Email ${email} sudah terdaftar`,
            });
            continue;
          }

          // Create user
          await UserModel.createUser({
            nama,
            email,
            password,
            role,
            tanggal_daftar: new Date().toISOString().split("T")[0],
            is_active: true,
          });

          results.success.push(nama);
        } catch (error) {
          results.failed.push({
            nama: row.nama || row.name || "Unknown",
            error: error.message,
          });
        }
      }

      console.log(
        `✅ Import complete - Success: ${results.success.length}, Failed: ${results.failed.length}`,
      );

      if (results.success.length > 0) {
        await logActivity(req, 'IMPORT', 'Pengguna', `Mengimpor ${results.success.length} akun pengguna dari file Excel`);
      }

      res.status(200).json({
        success: true,
        message: `Import selesai. Berhasil: ${results.success.length}, Gagal: ${results.failed.length}`,
        data: {
          totalProcessed: jsonData.length,
          successCount: results.success.length,
          failedCount: results.failed.length,
          successNames: results.success,
          failedDetails: results.failed,
        },
      });
    } catch (error) {
      console.error("❌ Import users error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengimport data pengguna",
        error: error.message,
      });
    }
  }

  // Update notifikasi_last_read
  static async updateNotifikasiLastRead(req, res) {
    try {
      const { id } = req.params;

      if (!id) {
        return res.status(400).json({
          success: false,
          message: "ID pengguna wajib diisi",
        });
      }

      const updatedUser = await UserModel.updateNotifikasiLastRead(parseInt(id));

      res.status(200).json({
        success: true,
        message: "Status notifikasi berhasil diperbarui",
        data: updatedUser,
      });
    } catch (error) {
      console.error("❌ Update notifikasi_last_read error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memperbarui status notifikasi",
        error: error.message,
      });
    }
  }
}

