import express from 'express';
import { LogAktivitasController } from '../controllers/LogAktivitasController.js';
import { authenticate, authorize } from '../middleware/auth.js';

const router = express.Router();

// Hanya Guru BK yang bisa mengakses log
router.get('/', authenticate, authorize(['Guru BK', 'Admin']), LogAktivitasController.getLogs);

export default router;
