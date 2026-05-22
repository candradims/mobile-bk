import express from "express";
import multer from "multer";
import path from "path";
import { fileURLToPath } from "url";
import { PenggunaController } from "../controllers/PenggunaController.js";
import { authenticate, adminOnly } from "../middleware/auth.js";
import { heavyOperationLimiter } from "../middleware/rateLimiter.js";

const router = express.Router();

// Setup for file upload
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Configure multer for Excel file uploads
const storage = multer.memoryStorage();
const fileFilter = (req, file, cb) => {
  const allowedTypes = [
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    "application/vnd.ms-excel",
  ];
  if (allowedTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(
      new Error(
        "Format file tidak didukung. Harap upload file Excel (.xlsx atau .xls)",
      ),
      false,
    );
  }
};

const upload = multer({
  storage: storage,
  fileFilter: fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB limit
  },
});

// Public routes (atau bisa dijadikan protected sesuai kebutuhan)
router.get("/", authenticate, PenggunaController.getAllUsers);

// Import data from Excel file - MUST be before /:id routes
router.post(
  "/import",
  authenticate,
  adminOnly,
  heavyOperationLimiter,
  upload.single("file"),
  PenggunaController.importUsers,
);

// Routes with dynamic params
router.get("/role/:role", authenticate, PenggunaController.getUsersByRole);
router.get("/:id", authenticate, PenggunaController.getUserById);

// Update notifikasi last read (accessible by the user themselves)
router.put(
  "/:id/notifikasi-read",
  authenticate,
  PenggunaController.updateNotifikasiLastRead,
);

// Protected routes - hanya Admin yang bisa create, update, delete
router.post("/", authenticate, adminOnly, PenggunaController.createUser);
router.put("/:id", authenticate, adminOnly, PenggunaController.updateUser);
router.delete("/:id", authenticate, adminOnly, PenggunaController.deleteUser);

export default router;
