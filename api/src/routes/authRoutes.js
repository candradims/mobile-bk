import express from "express";
import multer from "multer";
import path from "path";
import { fileURLToPath } from "url";
import { AuthController } from "../controllers/AuthController.js";
import { authenticate } from "../middleware/auth.js";
import { authLimiter, uploadLimiter } from "../middleware/rateLimiter.js";

const router = express.Router();

// Get __dirname equivalent for ES modules
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Configure multer for profile photo uploads
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, path.join(__dirname, "../../uploads/profile"));
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, "profile-" + uniqueSuffix + path.extname(file.originalname));
  },
});

const fileFilter = (req, file, cb) => {
  // Only allow JPG/JPEG
  if (file.mimetype === "image/jpeg" || file.mimetype === "image/jpg") {
    cb(null, true);
  } else {
    cb(new Error("Hanya file JPG/JPEG yang diperbolehkan"), false);
  }
};

const upload = multer({
  storage: storage,
  fileFilter: fileFilter,
  limits: {
    fileSize: 2 * 1024 * 1024, // 2MB max
  },
});

// Public routes (with auth rate limiter)
router.post("/login", authLimiter, AuthController.login);
router.post("/reset-password", authLimiter, AuthController.resetPassword);
router.post("/send-otp", authLimiter, AuthController.sendOtp);
router.post("/verify-otp", authLimiter, AuthController.verifyOtp);

// Protected routes
router.get("/profile", authenticate, AuthController.getProfile);
router.get("/verify", authenticate, AuthController.verifyToken);
router.post("/refresh", authenticate, AuthController.refreshToken);
router.post(
  "/upload-profile",
  authenticate,
  uploadLimiter,
  upload.single("profile"),
  AuthController.uploadProfile,
);

export default router;
