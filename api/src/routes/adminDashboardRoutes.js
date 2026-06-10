import express from "express";
import { authenticate, authorize } from "../middleware/auth.js";
import { AdminDashboardController } from "../controllers/AdminDashboardController.js";

const router = express.Router();

router.get(
  "/stats",
  authenticate,
  authorize("Guru BK", "Admin"),
  AdminDashboardController.getDashboardStats,
);

export default router;
