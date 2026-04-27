import jwt from "jsonwebtoken";
import { jwtConfig } from "../config/jwt.js";
import { UserModel } from "../models/UserModel.js";

// Middleware untuk autentikasi dengan JWT
export const authenticate = async (req, res, next) => {
  try {
    // Ambil token dari header Authorization
    const authHeader = req.headers.authorization || req.headers.Authorization;

    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message:
          "Token autentikasi tidak ditemukan. Silakan login terlebih dahulu.",
      });
    }

    // Extract token dari "Bearer <token>"
    const token = authHeader.split(" ")[1];

    if (!token) {
      return res.status(401).json({
        success: false,
        message: "Format token tidak valid",
      });
    }

    // Verify token
    let decoded;
    try {
      decoded = jwt.verify(token, jwtConfig.secret);
    } catch (jwtError) {
      if (jwtError.name === "TokenExpiredError") {
        return res.status(401).json({
          success: false,
          message: "Token telah kadaluarsa. Silakan login kembali.",
          code: "TOKEN_EXPIRED",
        });
      }
      if (jwtError.name === "JsonWebTokenError") {
        return res.status(401).json({
          success: false,
          message: "Token tidak valid",
          code: "TOKEN_INVALID",
        });
      }
      throw jwtError;
    }

    // Verify user still exists and is active
    const user = await UserModel.getUserById(decoded.id_pengguna);

    if (!user) {
      return res.status(401).json({
        success: false,
        message: "User tidak ditemukan",
      });
    }

    if (!user.is_active) {
      return res.status(403).json({
        success: false,
        message: "Akun tidak aktif",
      });
    }

    // Verify role hasn't changed
    if (user.role !== decoded.role) {
      return res.status(401).json({
        success: false,
        message: "Role user telah berubah. Silakan login kembali.",
      });
    }

    // Attach user to request
    req.user = user;
    next();
  } catch (error) {
    console.error("❌ Authentication error:", error);
    return res.status(500).json({
      success: false,
      message: "Kesalahan autentikasi",
      error: error.message,
    });
  }
};

// Middleware untuk otorisasi role
export const authorize = (allowedRoles) => {
  return (req, res, next) => {
    try {
      if (!req.user) {
        return res.status(401).json({
          success: false,
          message: "Pengguna belum terotentikasi",
        });
      }

      if (!allowedRoles.includes(req.user.role)) {
        return res.status(403).json({
          success: false,
          message: "Akses ditolak. Hak akses tidak mencukupi.",
          required_roles: allowedRoles,
          user_role: req.user.role,
        });
      }

      next();
    } catch (error) {
      return res.status(500).json({
        success: false,
        message: "Kesalahan otorisasi",
        error: error.message,
      });
    }
  };
};

// Middleware khusus untuk Admin
export const adminOnly = authorize(["Admin"]);

// Middleware khusus untuk Siswa
export const siswaOnly = authorize(["Siswa"]);

// Middleware khusus untuk Orang Tua
export const orangTuaOnly = authorize(["Orang Tua"]);

// Middleware untuk Admin dan Siswa
export const adminOrSiswa = authorize(["Admin", "Siswa"]);

// Middleware untuk Admin dan Orang Tua
export const adminOrOrangTua = authorize(["Admin", "Orang Tua"]);

// Middleware untuk semua role
export const allRoles = authorize(["Admin", "Siswa", "Orang Tua"]);
