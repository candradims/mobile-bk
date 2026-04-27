import express from "express";
import multer from "multer";
import PelanggaranController from "../controllers/PelanggaranController.js";
import { authenticate, adminOnly } from "../middleware/auth.js";
import { heavyOperationLimiter } from "../middleware/rateLimiter.js";

const router = express.Router();

// Configure multer for file uploads
const storage = multer.memoryStorage();
const upload = multer({
  storage: storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB limit
  fileFilter: (req, file, cb) => {
    if (
      file.mimetype ===
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" ||
      file.mimetype === "application/vnd.ms-excel"
    ) {
      cb(null, true);
    } else {
      cb(new Error("Only .xlsx and .xls files are allowed"), false);
    }
  },
});

// Public routes (tetap butuh auth)
router.get("/", authenticate, PelanggaranController.getAll);
router.get("/active", authenticate, PelanggaranController.getActive);
router.get("/jenis/:jenis", authenticate, PelanggaranController.getByJenis);
router.get("/:id", authenticate, PelanggaranController.getById);

// Admin only routes
router.post("/", authenticate, adminOnly, PelanggaranController.create);
router.post(
  "/import",
  authenticate,
  adminOnly,
  heavyOperationLimiter,
  upload.single("file"),
  PelanggaranController.importPelanggaran,
);
router.put("/:id", authenticate, adminOnly, PelanggaranController.update);
router.delete("/:id", authenticate, adminOnly, PelanggaranController.delete);

export default router;
