import express from "express";
import multer from "multer";
import OrangTuaController from "../controllers/OrangTuaController.js";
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

// Public routes (tetap butuh auth)
router.get("/", authenticate, OrangTuaController.getAll);
router.get("/siswa/:siswaId", authenticate, OrangTuaController.getBySiswaId);
router.get(
  "/pengguna/:penggunaId",
  authenticate,
  OrangTuaController.getByPenggunaId,
);
router.get("/:id", authenticate, OrangTuaController.getById);

// Admin only routes
router.post("/", authenticate, adminOnly, OrangTuaController.create);
router.post(
  "/import",
  authenticate,
  adminOnly,
  heavyOperationLimiter,
  upload.single("file"),
  OrangTuaController.importOrangTua,
);
router.put("/:id", authenticate, adminOnly, OrangTuaController.update);
router.delete("/:id", authenticate, adminOnly, OrangTuaController.delete);

export default router;
