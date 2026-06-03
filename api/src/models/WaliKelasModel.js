import { db, supabase, withRetry } from "../config/database.js";

export class WaliKelasModel {
  // Get all wali kelas
  static async getAllWaliKelas() {
    const { data, error } = await supabase
      .from("wali_kelas")
      .select(`
        id_wali_kelas,
        pengguna_id,
        nama,
        nip,
        jurusan,
        created_at,
        updated_at,
        pengguna:pengguna_id (
          email,
          role,
          is_active,
          profile
        )
      `)
      .order("nama", { ascending: true });

    if (error) {
      throw new Error(`Failed to get all wali kelas: ${error.message}`);
    }

    return data;
  }

  // Get wali kelas by ID
  static async getWaliKelasById(id) {
    const { data, error } = await supabase
      .from("wali_kelas")
      .select(`
        id_wali_kelas,
        pengguna_id,
        nama,
        nip,
        jurusan,
        created_at,
        updated_at,
        pengguna:pengguna_id (
          email,
          role,
          is_active,
          profile
        )
      `)
      .eq("id_wali_kelas", id)
      .maybeSingle();

    if (error) {
      throw new Error(`Failed to get wali kelas by id: ${error.message}`);
    }

    return data;
  }

  // Get wali kelas by pengguna_id
  static async getWaliKelasByPenggunaId(penggunaId) {
    const { data, error } = await withRetry(() =>
      supabase
        .from("wali_kelas")
        .select(`
          id_wali_kelas,
          pengguna_id,
          nama,
          nip,
          jurusan,
          created_at,
          updated_at
        `)
        .eq("pengguna_id", penggunaId)
        .maybeSingle()
    );

    if (error) {
      throw new Error(`Failed to get wali kelas by pengguna id: ${error.message}`);
    }

    return data;
  }

  // Create wali kelas
  static async createWaliKelas(waliKelasData) {
    const { data, error } = await db.insert("wali_kelas", waliKelasData);

    if (error) {
      throw new Error(`Failed to create wali kelas: ${error.message}`);
    }

    return data;
  }

  // Update wali kelas
  static async updateWaliKelas(id, waliKelasData) {
    waliKelasData.updated_at = new Date().toISOString();

    const { data, error } = await db.update("wali_kelas", waliKelasData, {
      id_wali_kelas: id,
    });

    if (error) {
      throw new Error(`Failed to update wali kelas: ${error.message}`);
    }

    return data;
  }

  // Delete wali kelas
  static async deleteWaliKelas(id) {
    const { data, error } = await db.delete("wali_kelas", {
      id_wali_kelas: id,
    });

    if (error) {
      throw new Error(`Failed to delete wali kelas: ${error.message}`);
    }

    return data;
  }
}

export default WaliKelasModel;
