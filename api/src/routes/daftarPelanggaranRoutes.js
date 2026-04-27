import express from "express";
import multer from "multer";
import path from "path";
import { fileURLToPath } from "url";
import { DaftarPelanggaranController } from "../controllers/DaftarPelanggaranController.js";
import { authenticate } from "../middleware/auth.js";

const router = express.Router();

// Setup multer for file upload
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, path.join(__dirname, "../../uploads/surat-peringatan"));
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, `sp-${uniqueSuffix}${path.extname(file.originalname)}`);
  },
});

const fileFilter = (req, file, cb) => {
  if (file.mimetype === "application/pdf") {
    cb(null, true);
  } else {
    cb(new Error("Hanya file PDF yang diperbolehkan"), false);
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB
});

const storageUndangan = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, path.join(__dirname, "../../uploads/surat-undangan"));
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, `su-${uniqueSuffix}${path.extname(file.originalname)}`);
  },
});

const uploadUndangan = multer({
  storage: storageUndangan,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB
});

// Get all daftar pelanggaran
router.get("/", authenticate, DaftarPelanggaranController.getAll);

// Get top 5 jenis pelanggaran by frequency
router.get(
  "/top5",
  authenticate,
  DaftarPelanggaranController.getTop5Pelanggaran,
);

// Get summary per siswa (total skor kumulatif)
router.get(
  "/summary",
  authenticate,
  DaftarPelanggaranController.getSummaryBySiswa,
);

// Get daftar pelanggaran by siswa ID (must be before /:id to avoid route conflict)
router.get(
  "/siswa/:siswaId",
  authenticate,
  DaftarPelanggaranController.getBySiswaId,
);

// Get daftar pelanggaran by ID
router.get("/:id", authenticate, DaftarPelanggaranController.getById);

// Create daftar pelanggaran
router.post("/", authenticate, DaftarPelanggaranController.create);

// Upload surat peringatan
router.post(
  "/upload-sp",
  authenticate,
  upload.single("file"),
  DaftarPelanggaranController.uploadSuratPeringatan,
);

// Upload surat undangan
router.post(
  "/upload-undangan",
  authenticate,
  uploadUndangan.single("file"),
  DaftarPelanggaranController.uploadSuratUndangan,
);

// Update daftar pelanggaran
router.put("/:id", authenticate, DaftarPelanggaranController.update);

// Delete daftar pelanggaran
router.delete("/:id", authenticate, DaftarPelanggaranController.delete);

export default router;
