import express from "express";
import { WaliKelasController } from "../controllers/WaliKelasController.js";
import { WaliKelasDashboardController } from "../controllers/WaliKelasDashboardController.js";
import { authenticate, authorize } from "../middleware/auth.js";
import multer from "multer";

const router = express.Router();

// Setup multer for excel upload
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
      cb(new Error("Hanya file Excel yang diperbolehkan!"), false);
    }
  },
});

// All routes require authentication
router.use(authenticate);

// Dashboard Stats — endpoint terdedikasi untuk Wali Kelas
router.get(
  "/dashboard-stats",
  authorize(["Wali Kelas"]),
  WaliKelasDashboardController.getDashboardStats,
);

// Wali Kelas Management Routes
router.get("/", WaliKelasController.getAllWaliKelas);
router.get("/:id", WaliKelasController.getWaliKelasById);
router.post("/", authorize(["Guru BK"]), WaliKelasController.createWaliKelas);
router.put("/:id", authorize(["Guru BK"]), WaliKelasController.updateWaliKelas);
router.delete(
  "/:id",
  authorize(["Guru BK"]),
  WaliKelasController.deleteWaliKelas,
);

// Import route
router.post(
  "/import",
  authorize(["Guru BK"]),
  upload.single("file"),
  WaliKelasController.importWaliKelas,
);

export default router;
