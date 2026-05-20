import { db, supabase } from "../config/database.js";

const OrangTuaModel = {
  // Get all orang tua with siswa data
  async getAllOrangTua() {
    const { data, error } = await supabase
      .from("orang_tua")
      .select(
        `
        *,
        siswa:siswa_id (
          nis,
          nama_siswa,
          jurusan
        )
      `,
      )
      .order("created_at", { ascending: false });

    return { data, error };
  },

  // Get orang tua by ID
  async getOrangTuaById(id) {
    const { data, error } = await supabase
      .from("orang_tua")
      .select(
        `
        *,
        siswa:siswa_id (
          nis,
          nama_siswa,
          jurusan
        )
      `,
      )
      .eq("id_orangtua", id)
      .maybeSingle();

    return { data, error };
  },

  // Get orang tua by siswa_id
  async getOrangTuaBySiswaId(siswaId) {
    const { data, error } = await supabase
      .from("orang_tua")
      .select(
        `
        *,
        siswa:siswa_id (
          nis,
          nama_siswa,
          jurusan
        )
      `,
      )
      .eq("siswa_id", siswaId)
      .maybeSingle();

    return { data, error };
  },

  // Create orang tua
  async createOrangTua(data) {
    const result = await db.insert("orang_tua", {
      siswa_id: data.siswa_id,
      nama_ayah: data.nama_ayah,
      tempat_lahir_ayah: data.tempat_lahir_ayah || null,
      tanggal_lahir_ayah: data.tanggal_lahir_ayah || null,
      nama_ibu: data.nama_ibu,
      tempat_lahir_ibu: data.tempat_lahir_ibu || null,
      tanggal_lahir_ibu: data.tanggal_lahir_ibu || null,
      alamat: data.alamat,
      telepon: data.telepon,
      status: data.status,
      pengguna_id: data.pengguna_id || null,
    });

    return result;
  },

  // Update orang tua
  async updateOrangTua(id, data) {
    const updateData = {
      updated_at: new Date().toISOString(),
    };

    if (data.siswa_id !== undefined) updateData.siswa_id = data.siswa_id;
    if (data.nama_ayah !== undefined) updateData.nama_ayah = data.nama_ayah;
    if (data.tempat_lahir_ayah !== undefined)
      updateData.tempat_lahir_ayah = data.tempat_lahir_ayah;
    if (data.tanggal_lahir_ayah !== undefined)
      updateData.tanggal_lahir_ayah = data.tanggal_lahir_ayah;
    if (data.nama_ibu !== undefined) updateData.nama_ibu = data.nama_ibu;
    if (data.tempat_lahir_ibu !== undefined)
      updateData.tempat_lahir_ibu = data.tempat_lahir_ibu;
    if (data.tanggal_lahir_ibu !== undefined)
      updateData.tanggal_lahir_ibu = data.tanggal_lahir_ibu;
    if (data.alamat !== undefined) updateData.alamat = data.alamat;
    if (data.telepon !== undefined) updateData.telepon = data.telepon;
    if (data.status !== undefined) updateData.status = data.status;
    if (data.pengguna_id !== undefined)
      updateData.pengguna_id = data.pengguna_id;

    const result = await db.update("orang_tua", updateData, {
      id_orangtua: id,
    });

    return result;
  },

  // Delete orang tua
  async deleteOrangTua(id) {
    const result = await db.delete("orang_tua", { id_orangtua: id });

    return result;
  },

  // Delete orang tua by siswa_id
  async deleteOrangTuaBySiswaId(siswaId) {
    const result = await db.delete("orang_tua", { siswa_id: siswaId });

    return result;
  },

  // Check if siswa already has orang tua
  async checkSiswaHasOrangTua(siswaId, excludeId = null) {
    let query = supabase
      .from("orang_tua")
      .select("id_orangtua")
      .eq("siswa_id", siswaId);

    if (excludeId) {
      query = query.neq("id_orangtua", excludeId);
    }

    const result = await query.maybeSingle();
    return result;
  },

  // Get orang tua by pengguna_id (for logged-in orang tua user)
  async getOrangTuaByPenggunaId(penggunaId) {
    const { data, error } = await supabase
      .from("orang_tua")
      .select(
        `
        *,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `,
      )
      .eq("pengguna_id", penggunaId)
      .maybeSingle();

    return { data, error };
  },

  // Get orang tua by nama ayah atau ibu (for fallback search)
  async getOrangTuaByNama(nama) {
    // First try nama_ayah
    let { data, error } = await supabase
      .from("orang_tua")
      .select(
        `
        *,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `,
      )
      .ilike("nama_ayah", `%${nama}%`)
      .maybeSingle();

    // If not found, try nama_ibu
    if (!data) {
      const result2 = await supabase
        .from("orang_tua")
        .select(
          `
          *,
          siswa:siswa_id (
            id_siswa,
            nis,
            nama_siswa,
            jurusan
          )
        `,
        )
        .ilike("nama_ibu", `%${nama}%`)
        .maybeSingle();
      data = result2.data;
      error = result2.error;
    }

    return { data, error };
  },
};

export default OrangTuaModel;
