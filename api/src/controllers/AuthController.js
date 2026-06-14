import jwt from "jsonwebtoken";
import bcrypt from "bcrypt";
import { fileTypeFromFile } from "file-type";
import fs from "fs/promises";
import { jwtConfig } from "../config/jwt.js";
import { UserModel } from "../models/UserModel.js";
import { WaliKelasModel } from "../models/WaliKelasModel.js";
import { sendEmail } from "../config/email.js";

// In-memory OTP store: { email: { otp, expiresAt } }
const otpStore = new Map();

const generateToken = (user, jurusan = null) => {
  const payload = {
    id_pengguna: user.id_pengguna,
    email: user.email,
    role: user.role,
    nama: user.nama,
  };

  if (jurusan) {
    payload.jurusan = jurusan;
  }

  return jwt.sign(payload, jwtConfig.secret, {
    expiresIn: jwtConfig.expiresIn,
  });
};

export class AuthController {
  // Login
  static async login(req, res) {
    try {
      const { email, password } = req.body;

      if (!email || !password) {
        return res.status(400).json({
          success: false,
          message: "Email dan password wajib diisi",
        });
      }

      const user = await UserModel.getUserByEmail(email);

      // Periksa apakah user ditemukan
      if (!user) {
        return res.status(401).json({
          success: false,
          message: "Email tidak ditemukan",
        });
      }

      // Periksa apakah akun aktif
      if (!user.is_active) {
        return res.status(403).json({
          success: false,
          message: "Akun Anda tidak aktif. Hubungi administrator.",
        });
      }

      // Periksa password menggunakan bcrypt dengan dukungan legacy plaintext
      let isMatch = false;
      if (user.password.startsWith('$2b$') || user.password.startsWith('$2a$')) {
        isMatch = await bcrypt.compare(password, user.password);
      } else {
        // Fallback untuk password lama (plaintext)
        isMatch = user.password === password;
        if (isMatch) {
          // Migrasi otomatis ke bcrypt
          const hashedPassword = await bcrypt.hash(password, 10);
          await UserModel.updateUser(user.id_pengguna, { password: hashedPassword });
          console.log(`🔒 Password pengguna ${email} otomatis dienkripsi`);
        }
      }

      if (!isMatch) {
        return res.status(401).json({
          success: false,
          message: "Password salah",
        });
      }

      // If user is Wali Kelas, fetch their jurusan
      let jurusan = null;
      if (user.role === "Wali Kelas") {
        try {
          const waliKelas = await WaliKelasModel.getWaliKelasByPenggunaId(user.id_pengguna);
          if (waliKelas) {
            jurusan = waliKelas.jurusan;
          }
        } catch (err) {
          console.error("Wali kelas fetch error:", err);
        }
      }

      // Generate JWT Token
      const token = generateToken(user, jurusan);

      // Response tanpa password
      const userResponse = {
        id_pengguna: user.id_pengguna,
        nama: user.nama,
        email: user.email,
        role: user.role,
        jurusan: jurusan,
        tanggal_daftar: user.tanggal_daftar,
        is_active: user.is_active,
        profile: user.profile,
        created_at: user.created_at,
        updated_at: user.updated_at,
      };

      // Set cookie HttpOnly untuk token
      res.cookie('authToken', token, {
        httpOnly: true,
        secure: process.env.NODE_ENV === 'production',
        sameSite: 'lax',
        maxAge: 24 * 60 * 60 * 1000 // 1 hari
      });

      res.status(200).json({
        success: true,
        message: "Login berhasil",
        data: userResponse,
        token: token, // Tetap dikirim untuk kompatibilitas mobile app
        expiresIn: jwtConfig.expiresIn,
      });
    } catch (error) {
      console.error("❌ Login error:", error);
      res.status(500).json({
        success: false,
        message: "Kesalahan server internal",
        error: error.message,
      });
    }
  }

  // Verify Token (untuk frontend check token validity)
  static async verifyToken(req, res) {
    try {
      // Jika sampai sini berarti token valid (sudah melewati authenticate middleware)
      const { password: _, ...userWithoutPassword } = req.user;

      res.status(200).json({
        success: true,
        message: "Token valid",
        data: userWithoutPassword,
      });
    } catch (error) {
      res.status(500).json({
        success: false,
        message: "Gagal memverifikasi token",
        error: error.message,
      });
    }
  }

  // Get profile
  static async getProfile(req, res) {
    try {
      const { password: _, ...userWithoutPassword } = req.user;

      res.status(200).json({
        success: true,
        message: "Profil berhasil diambil",
        data: userWithoutPassword,
      });
    } catch (error) {
      res.status(500).json({
        success: false,
        message: "Gagal mengambil profil",
        error: error.message,
      });
    }
  }

  // Send OTP to email
  static async sendOtp(req, res) {
    try {
      const { email } = req.body;

      if (!email) {
        return res.status(400).json({
          success: false,
          message: "Email wajib diisi",
        });
      }

      // Check if user exists
      const user = await UserModel.getUserByEmail(email);
      if (!user) {
        return res.status(404).json({
          success: false,
          message: "Email tidak terdaftar dalam sistem",
        });
      }

      // Generate 4-digit OTP
      const otp = String(Math.floor(1000 + Math.random() * 9000));
      const expiresAt = Date.now() + 5 * 60 * 1000; // 5 minutes

      // Store OTP
      otpStore.set(email, { otp, expiresAt });

      console.log(`📧 OTP untuk ${email}: ${otp}`);

      // Try sending email, but don't fail if email config is missing
      let emailSent = false;
      try {
        await sendEmail({
          to: email,
          subject: "Kode OTP Reset Password - SIBK",
          html: `
            <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 480px; margin: 0 auto; background: #f8fafc; border-radius: 16px; overflow: hidden; border: 1px solid #e2e8f0;">
              <div style="background: linear-gradient(135deg, #035b71 0%, #00a2b9 100%); padding: 32px 24px; text-align: center;">
                <h1 style="color: white; margin: 0; font-size: 28px; font-weight: 800; letter-spacing: -0.5px;">SIBK</h1>
                <p style="color: rgba(255,255,255,0.85); margin: 8px 0 0; font-size: 14px;">Sistem Bimbingan Konseling</p>
              </div>
              <div style="padding: 32px 24px; text-align: center;">
                <h2 style="color: #035b71; margin: 0 0 8px; font-size: 20px;">Reset Password</h2>
                <p style="color: #64748b; margin: 0 0 24px; font-size: 14px;">Gunakan kode OTP berikut untuk mereset password Anda:</p>
                <div style="background: linear-gradient(135deg, #035b71, #00a2b9); border-radius: 12px; padding: 20px; margin: 0 auto 24px; display: inline-block;">
                  <span style="color: white; font-size: 36px; font-weight: 800; letter-spacing: 12px; font-family: monospace;">${otp}</span>
                </div>
                <p style="color: #94a3b8; font-size: 13px; margin: 0;">Kode ini berlaku selama <strong>5 menit</strong>.</p>
                <p style="color: #94a3b8; font-size: 13px; margin: 8px 0 0;">Jika Anda tidak meminta reset password, abaikan email ini.</p>
              </div>
            </div>
          `,
        });
        emailSent = true;
        console.log(`✅ Email OTP berhasil dikirim ke ${email}`);
      } catch (emailError) {
        console.warn(`⚠️ Gagal kirim email (${emailError.message}). OTP tetap tersimpan: ${otp}`);
        console.warn(`📋 Gunakan kode OTP ini untuk testing: ${otp}`);
      }

      res.status(200).json({
        success: true,
        message: emailSent
          ? "Kode OTP telah dikirim ke email Anda"
          : `Kode OTP telah dibuat. Cek console server untuk kode OTP (email belum dikonfigurasi)`,
        otp_hint: !emailSent ? otp : undefined, // Only expose OTP if email failed (dev mode)
      });
    } catch (error) {
      console.error("❌ Send OTP error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengirim kode OTP",
        error: error.message,
      });
    }
  }

  // Verify OTP
  static async verifyOtp(req, res) {
    try {
      const { email, otp } = req.body;

      if (!email || !otp) {
        return res.status(400).json({
          success: false,
          message: "Email dan kode OTP wajib diisi",
        });
      }

      const stored = otpStore.get(email);

      if (!stored) {
        return res.status(400).json({
          success: false,
          message: "Kode OTP tidak ditemukan. Silakan minta kode OTP baru.",
        });
      }

      if (Date.now() > stored.expiresAt) {
        otpStore.delete(email);
        return res.status(400).json({
          success: false,
          message: "Kode OTP sudah kedaluwarsa. Silakan minta kode OTP baru.",
        });
      }

      if (stored.otp !== otp) {
        return res.status(400).json({
          success: false,
          message: "Kode OTP tidak valid",
        });
      }

      // OTP valid - delete it (one-time use)
      otpStore.delete(email);

      res.status(200).json({
        success: true,
        message: "Kode OTP valid",
      });
    } catch (error) {
      console.error("❌ Verify OTP error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal memverifikasi kode OTP",
        error: error.message,
      });
    }
  }

  // Reset password
  static async resetPassword(req, res) {
    try {
      const { email, new_password } = req.body;

      if (!email || !new_password) {
        return res.status(400).json({
          success: false,
          message: "Email dan password baru wajib diisi",
        });
      }

      const user = await UserModel.getUserByEmail(email);
      if (!user) {
        return res.status(404).json({
          success: false,
          message: "Pengguna dengan email ini tidak ditemukan",
        });
      }

      const updatedUser = await UserModel.updateUser(user.id_pengguna, {
        password: await bcrypt.hash(new_password, 10),
        updated_at: new Date().toISOString(),
      });

      res.status(200).json({
        success: true,
        message: "Password berhasil diperbarui",
        data: {
          id_pengguna: updatedUser[0].id_pengguna,
          email: updatedUser[0].email,
        },
      });
    } catch (error) {
      console.error("❌ Reset password error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal reset password",
        error: error.message,
      });
    }
  }

  // Refresh token
  static async refreshToken(req, res) {
    try {
      // User sudah di-attach oleh authenticate middleware
      const newToken = generateToken(req.user);

      res.cookie('authToken', newToken, {
        httpOnly: true,
        secure: process.env.NODE_ENV === 'production',
        sameSite: 'lax',
        maxAge: 24 * 60 * 60 * 1000 // 1 hari
      });

      res.status(200).json({
        success: true,
        message: "Token berhasil di-refresh",
        token: newToken,
        expiresIn: jwtConfig.expiresIn,
      });
    } catch (error) {
      console.error("❌ Refresh token error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal refresh token",
        error: error.message,
      });
    }
  }

  // Upload profile photo
  static async uploadProfile(req, res) {
    try {
      const { userId } = req.body;

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File foto tidak ditemukan",
        });
      }

      if (!userId) {
        // Hapus file yang terlanjur terupload jika error
        await fs.unlink(req.file.path).catch(console.error);
        return res.status(400).json({
          success: false,
          message: "User ID harus disertakan",
        });
      }

      // Validasi Magic Number file menggunakan file-type
      const fileTypeResult = await fileTypeFromFile(req.file.path);
      if (!fileTypeResult || (fileTypeResult.mime !== 'image/jpeg' && fileTypeResult.mime !== 'image/png')) {
        // Hapus file palsu/berbahaya
        await fs.unlink(req.file.path).catch(console.error);
        return res.status(400).json({
          success: false,
          message: "Format file tidak valid. Ekstensi atau isi file tidak sesuai.",
        });
      }

      // Build file URL
      const profileUrl = `http://localhost:3000/uploads/profile/${req.file.filename}`;

      // Update user profile in database
      await UserModel.updateUser(userId, {
        profile: profileUrl,
      });

      res.status(200).json({
        success: true,
        message: "Foto profil berhasil diupload",
        data: {
          profileUrl,
          userId,
        },
      });
    } catch (error) {
      console.error("❌ Upload profile error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengupload foto profil",
        error: error.message,
      });
    }
  }
}
