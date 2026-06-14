import jwt from "jsonwebtoken";
import { jwtConfig } from "../config/jwt.js";
import { UserModel } from "../models/UserModel.js";

// ─── In-memory cache for auth user lookups (TTL 60 detik) ────────
const userCache = new Map();
const USER_CACHE_TTL = 60 * 1000; // 60 detik

const getCachedUser = async (userId) => {
  const cached = userCache.get(userId);
  if (cached && Date.now() - cached.timestamp < USER_CACHE_TTL) {
    return cached.data;
  }
  const user = await UserModel.getUserById(userId);
  if (user) {
    userCache.set(userId, { data: user, timestamp: Date.now() });
  }
  // Bersihkan cache lama secara periodik (max 500 entries)
  if (userCache.size > 500) {
    const now = Date.now();
    for (const [key, value] of userCache) {
      if (now - value.timestamp > USER_CACHE_TTL) {
        userCache.delete(key);
      }
    }
  }
  return user;
};

// Middleware untuk autentikasi dengan JWT
export const authenticate = async (req, res, next) => {
  try {
    // Ambil token dari header Authorization atau cookie
    let token = null;
    const authHeader = req.headers.authorization || req.headers.Authorization;

    if (authHeader && authHeader.startsWith("Bearer ")) {
      const extractedToken = authHeader.split(" ")[1];
      if (extractedToken !== "null" && extractedToken !== "undefined") {
        token = extractedToken;
      }
    }
    
    // Fallback ke cookie jika token dari header kosong atau null
    if (!token && req.cookies && req.cookies.authToken) {
      token = req.cookies.authToken;
    }

    if (!token) {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak ditemukan. Silakan login terlebih dahulu.",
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

    // Verify user still exists and is active (with cache)
    const user = await getCachedUser(decoded.id_pengguna);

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
    if (decoded.jurusan) {
      req.user.jurusan = decoded.jurusan;
    }
    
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

// Middleware khusus untuk Guru BK
export const adminOnly = authorize(["Guru BK"]);

// Middleware khusus untuk Siswa
export const siswaOnly = authorize(["Siswa"]);

// Middleware khusus untuk Orang Tua
export const orangTuaOnly = authorize(["Orang Tua"]);

// Middleware untuk Guru BK dan Siswa
export const adminOrSiswa = authorize(["Guru BK", "Siswa"]);

// Middleware untuk Guru BK dan Orang Tua
export const adminOrOrangTua = authorize(["Guru BK", "Orang Tua"]);

// Middleware untuk semua role
export const allRoles = authorize(["Guru BK", "Siswa", "Orang Tua"]);
