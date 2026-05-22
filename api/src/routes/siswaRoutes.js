import express from "express";
import multer from "multer";
import { SiswaController } from "../controllers/SiswaController.js";
import { authenticate, adminOnly } from "../middleware/auth.js";
import { heavyOperationLimiter } from "../middleware/rateLimiter.js";

const router = express.Router();

// Configure multer for file upload
const storage = multer.memoryStorage();
const upload = multer({
  storage: storage,
  fileFilter: (req, file, cb) => {
    if (
      file.mimetype ===
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" ||
      file.mimetype === "application/vnd.ms-excel"
    ) {
      cb(null, true);
    } else {
      cb(new Error("Only Excel files are allowed"), false);
    }
  },
});

// Public routes (bisa diakses siapa saja yang sudah login)
router.get("/", authenticate, SiswaController.getAllSiswa);
router.get("/jurusan-list", authenticate, SiswaController.getDistinctJurusan);
router.get(
  "/jurusan/:jurusan",
  authenticate,
  SiswaController.getSiswaByJurusan,
);
router.get(
  "/pengguna/:penggunaId",
  authenticate,
  SiswaController.getSiswaByPenggunaId,
);
router.get("/:id", authenticate, SiswaController.getSiswaById);

// Protected routes (hanya admin yang bisa akses)
router.post("/", authenticate, adminOnly, SiswaController.createSiswa);
router.post(
  "/import",
  authenticate,
  adminOnly,
  heavyOperationLimiter,
  upload.single("file"),
  SiswaController.importSiswa,
);
router.put("/:id", authenticate, adminOnly, SiswaController.updateSiswa);
router.delete(
  "/jurusan/:jurusan",
  authenticate,
  adminOnly,
  SiswaController.deleteSiswaByJurusan,
);
router.delete("/:id", authenticate, adminOnly, SiswaController.deleteSiswa);

export default router;
