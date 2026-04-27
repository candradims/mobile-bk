import rateLimit from "express-rate-limit";

/**
 * Rate Limiter Middleware
 * Melindungi API dari abuse, hemat resource, & anti-down saat traffic spike.
 */

// ─── Global Rate Limiter ────────────────────────────────────────────
// Berlaku untuk SEMUA endpoint: max 100 request per 1 menit per IP
export const globalLimiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 menit
  max: 100,
  standardHeaders: true, // Return rate limit info in `RateLimit-*` headers
  legacyHeaders: false, // Disable `X-RateLimit-*` headers
  message: {
    success: false,
    message: "Terlalu banyak request. Silakan coba lagi setelah 1 menit.",
  },
});

// ─── Auth Rate Limiter ──────────────────────────────────────────────
// Login & reset password: max 20 request per 1 menit per IP
// Mencegah brute-force attack pada endpoint autentikasi
export const authLimiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 menit
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message:
      "Terlalu banyak percobaan login. Silakan coba lagi setelah 1 menit.",
  },
});

// ─── Upload Rate Limiter ────────────────────────────────────────────
// Upload file (chat media, profile photo, dll): max 20 per 1 menit per IP
// Mencegah spam upload yang bisa menghabiskan storage & bandwidth
export const uploadLimiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 menit
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: "Terlalu banyak upload. Silakan coba lagi setelah 1 menit.",
  },
});

// ─── Chat Polling Rate Limiter ──────────────────────────────────────
// Endpoint polling (unread, unread/count): max 60 per 1 menit per IP
// Disesuaikan dengan polling interval 5 detik (12 req/menit normal)
// Beri headroom 5x agar tidak terkena limit saat normal usage
export const pollingLimiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 menit
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: "Terlalu banyak polling request. Silakan coba lagi nanti.",
  },
});

// ─── Data Import/Export Rate Limiter ────────────────────────────────
// Import Excel, export data: max 20 per 1 menit per IP
// Operasi berat yang butuh banyak resource
export const heavyOperationLimiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 menit
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: "Terlalu banyak operasi berat. Silakan coba lagi setelah 1 menit.",
  },
});
