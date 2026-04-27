import { Router } from "express";
import multer from "multer";
import path from "path";
import { fileURLToPath } from "url";
import { BimbinganController } from "../controllers/BimbinganController.js";
import { authenticate, adminOnly } from "../middleware/auth.js";

const router = Router();

// Setup multer for file upload
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const storageVisit = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, path.join(__dirname, "../../uploads/surat-home-visit"));
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, `shv-${uniqueSuffix}${path.extname(file.originalname)}`);
  },
});

const fileFilter = (req, file, cb) => {
  if (file.mimetype === "application/pdf") {
    cb(null, true);
  } else {
    cb(new Error("Hanya file PDF yang diperbolehkan"), false);
  }
};

const uploadVisit = multer({
  storage: storageVisit,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB
});

// Upload surat home visit (Bimbingan)
router.post(
  "/upload-visit",
  authenticate,
  uploadVisit.single("file"),
  BimbinganController.uploadSuratHomeVisit,
);

// Public routes (tetap butuh auth)
router.get("/", authenticate, BimbinganController.getAll);
router.get("/top5", authenticate, BimbinganController.getTop5Bimbingan);
router.get("/jenis/:jenis", authenticate, BimbinganController.getByJenis);
router.get("/siswa/:siswaId", authenticate, BimbinganController.getBySiswaId);
router.get(
  "/konselor/:konselorId",
  authenticate,
  BimbinganController.getByKonselorId,
);
router.get("/:id", authenticate, BimbinganController.getById);

// Admin only routes
router.post("/", authenticate, adminOnly, BimbinganController.create);
router.put("/:id", authenticate, adminOnly, BimbinganController.update);
router.delete("/:id", authenticate, adminOnly, BimbinganController.delete);

export default router;
