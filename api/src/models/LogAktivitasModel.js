import { db } from '../config/database.js';

export const LogAktivitasModel = {
  createLog: async (data) => {
    return await db.insert('log_aktivitas', data);
  },

  getAllLogs: async (filters = {}) => {
    // We will use standard select but order by created_at DESC
    // For pagination and detailed search, it's better to implement in Controller using supabase client directly
    // since we might want to join with `pengguna` table to get the name.
    return await db.select('log_aktivitas');
  }
};
