import express from "express";
import cors from "cors";
import compression from "compression";
import helmet from "helmet";
import cookieParser from "cookie-parser";
import dotenv from "dotenv";
import path from "path";
import { fileURLToPath } from "url";
import authRoutes from "./src/routes/authRoutes.js";
import penggunaRoutes from "./src/routes/penggunaRoutes.js";
import siswaRoutes from "./src/routes/siswaRoutes.js";
import orangTuaRoutes from "./src/routes/orangTuaRoutes.js";
import pelanggaranRoutes from "./src/routes/pelanggaranRoutes.js";
import bimbinganRoutes from "./src/routes/bimbinganRoutes.js";
import daftarPelanggaranRoutes from "./src/routes/daftarPelanggaranRoutes.js";
import webChatRoutes from "./src/routes/webChatRoutes.js";
import waliKelasRoutes from "./src/routes/waliKelasRoutes.js";
import adminDashboardRoutes from "./src/routes/adminDashboardRoutes.js";
import logAktivitasRoutes from "./src/routes/logAktivitasRoutes.js";
import { AuthController } from "./src/controllers/AuthController.js";
import { testConnection } from "./src/config/database.js";
import { globalLimiter, authLimiter } from "./src/middleware/rateLimiter.js";

// Get __dirname equivalent for ES modules
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Load environment variables
dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(helmet({
  crossOriginResourcePolicy: false, // Allow serving static uploads
}));
app.use(cors({
  origin: ['http://localhost:5173', 'http://localhost:3000'],
  credentials: true
}));
app.use(cookieParser());
app.use(compression()); // Kompresi response (gzip) — mengurangi ukuran transfer 70-80%
app.use(express.json({ limit: '2mb' })); // Reduced payload limit from 10mb to 2mb
app.use(express.urlencoded({ extended: true, limit: '2mb' }));

// Rate Limiting - perlindungan global dari abuse & traffic spike
app.use(globalLimiter);

// Request timeout middleware — 30 detik per request
app.use((req, res, next) => {
  const timeout = setTimeout(() => {
    if (!res.headersSent) {
      console.error(`⏰ Request timeout: ${req.method} ${req.path}`);
      res.status(408).json({
        success: false,
        message: 'Request timeout. Server terlalu lama memproses permintaan.',
      });
    }
  }, 30000);

  // Bersihkan timeout saat response selesai
  res.on('finish', () => clearTimeout(timeout));
  res.on('close', () => clearTimeout(timeout));
  next();
});

// Serve static files for uploads
app.use("/uploads", express.static(path.join(__dirname, "uploads")));

// Request logging middleware
app.use((req, res, next) => {
  console.log(`📨 ${req.method} ${req.path}`);
  next();
});

// Health check endpoint
app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "Server API BK sedang berjalan!",
    version: "1.0.0",
    timestamp: new Date().toISOString(),
  });
});

// Direct auth endpoints for backward compatibility (with auth rate limiter)
app.post("/api/auth/login", authLimiter, AuthController.login);
app.post("/api/auth/reset-password", authLimiter, AuthController.resetPassword);
app.post("/api/auth/send-otp", authLimiter, AuthController.sendOtp);
app.post("/api/auth/verify-otp", authLimiter, AuthController.verifyOtp);

// Mount auth routes (includes all auth endpoints + profile)
app.use("/api/auth", authRoutes);

// Mount pengguna routes
app.use("/api/pengguna", penggunaRoutes);

// Mount siswa routes
app.use("/api/siswa", siswaRoutes);

// Mount wali kelas routes
app.use("/api/wali-kelas", waliKelasRoutes);

// Mount orang tua routes
app.use("/api/orang-tua", orangTuaRoutes);

// Mount pelanggaran routes
app.use("/api/pelanggaran", pelanggaranRoutes);

// Mount bimbingan routes
app.use("/api/bimbingan", bimbinganRoutes);

// Mount daftar pelanggaran routes
app.use("/api/daftar-pelanggaran", daftarPelanggaranRoutes);

// Mount web chat routes
app.use("/api/web-chat", webChatRoutes);

// Mount admin dashboard routes
app.use("/api/admin-dashboard", adminDashboardRoutes);

// Mount log aktivitas routes
app.use("/api/log-aktivitas", logAktivitasRoutes);

// Test database connection endpoint
app.get("/api/test-connection", async (req, res) => {
  try {
    const result = await testConnection();
    res.json({
      success: true,
      message: "Database connection successful",
      result,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Database connection failed",
      error: error.message,
    });
  }
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error("❌ Server error:", err);
  res.status(err.status || 500).json({
    success: false,
    message: err.message || "Terjadi kesalahan server",
    error: process.env.NODE_ENV === "development" ? err : undefined,
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: "Endpoint tidak ditemukan",
    path: req.path,
  });
});

// Start server
app.listen(PORT, async () => {
  console.log("==========================================");
  console.log(`🚀 API BK Server berjalan di port ${PORT}`);
  console.log(`🌍 URL: http://localhost:${PORT}`);
  console.log("==========================================");

  // Test database connection on startup
  try {
    console.log("🔍 Testing database connection...");
    await testConnection();
    console.log("✅ Database connected successfully");
  } catch (error) {
    console.error("❌ Database connection failed:", error.message);
    console.error("⚠️  Server started but database is not accessible");
  }
  console.log("==========================================\n");
});

export default app;
