import { db, supabase, withRetry } from "../config/database.js";

export class BimbinganModel {
  static async getAllBimbingan() {
    const { data, error } = await db.selectColumns(
      "bimbingan",
      `
        id_bimbingan,
        siswa_id,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
        surat_home_visit,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `
    );

    if (error) {
      throw new Error(`Failed to get bimbingan: ${error.message}`);
    }

    return data;
  }

  static async getAllBimbinganByJurusan(jurusan) {
    const { data, error } = await withRetry(() =>
      supabase
        .from("bimbingan")
        .select(`
          id_bimbingan,
          siswa_id,
          tanggal,
          nama_konselor,
          konselor_id,
          jenis,
          isi,
          tindakan,
          surat_home_visit,
          created_at,
          updated_at,
          siswa!inner (
            id_siswa,
            nis,
            nama_siswa,
            jurusan
          )
        `)
        .eq("siswa.jurusan", jurusan)
    );

    if (error) {
      throw new Error(`Failed to get bimbingan by jurusan: ${error.message}`);
    }

    return data;
  }

  static async getBimbinganById(id) {
    const { data, error } = await supabase
      .from("bimbingan")
      .select(`
        id_bimbingan,
        siswa_id,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
        surat_home_visit,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `)
      .eq("id_bimbingan", id)
      .maybeSingle();

    if (error) {
      throw new Error(`Failed to get bimbingan: ${error.message}`);
    }

    return data;
  }

  static async getBimbinganBySiswaId(siswaId) {
    const { data, error } = await supabase
      .from("bimbingan")
      .select(`
        id_bimbingan,
        siswa_id,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
        surat_home_visit,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `)
      .eq("siswa_id", siswaId)
      .order("created_at", { ascending: false });

    if (error) {
      throw new Error(`Failed to get bimbingan by siswa: ${error.message}`);
    }

    return data;
  }

  static async getBimbinganByJenis(jenis) {
    const { data, error } = await supabase
      .from("bimbingan")
      .select(`
        id_bimbingan,
        siswa_id,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
        surat_home_visit,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `)
      .eq("jenis", jenis);

    if (error) {
      throw new Error(`Failed to get bimbingan by jenis: ${error.message}`);
    }

    return data;
  }

  static async getBimbinganByKonselorId(konselorId) {
    const { data, error } = await supabase
      .from("bimbingan")
      .select(`
        id_bimbingan,
        siswa_id,
        tanggal,
        nama_konselor,
        konselor_id,
        jenis,
        isi,
        tindakan,
        surat_home_visit,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        )
      `)
      .eq("konselor_id", konselorId);

    if (error) {
      throw new Error(`Failed to get bimbingan by konselor: ${error.message}`);
    }

    return data;
  }

  static async createBimbingan(bimbinganData) {
    const { data, error } = await db.insert("bimbingan", {
      siswa_id: bimbinganData.siswa_id,
      tanggal: bimbinganData.tanggal || new Date().toISOString().split("T")[0],
      nama_konselor: bimbinganData.nama_konselor,
      konselor_id: bimbinganData.konselor_id || null,
      jenis: bimbinganData.jenis,
      isi: bimbinganData.isi,
      tindakan: bimbinganData.tindakan,
    });

    if (error) {
      throw new Error(`Failed to create bimbingan: ${error.message}`);
    }

    return data;
  }

  static async updateBimbingan(id, bimbinganData) {
    const updateData = {};

    if (bimbinganData.siswa_id !== undefined)
      updateData.siswa_id = bimbinganData.siswa_id;
    if (bimbinganData.tanggal !== undefined)
      updateData.tanggal = bimbinganData.tanggal;
    if (bimbinganData.nama_konselor !== undefined)
      updateData.nama_konselor = bimbinganData.nama_konselor;
    if (bimbinganData.konselor_id !== undefined)
      updateData.konselor_id = bimbinganData.konselor_id;
    if (bimbinganData.jenis !== undefined)
      updateData.jenis = bimbinganData.jenis;
    if (bimbinganData.isi !== undefined) updateData.isi = bimbinganData.isi;
    if (bimbinganData.tindakan !== undefined)
      updateData.tindakan = bimbinganData.tindakan;
    if (bimbinganData.surat_home_visit !== undefined)
      updateData.surat_home_visit = bimbinganData.surat_home_visit;

    updateData.updated_at = new Date().toISOString();

    const { data, error } = await db.update("bimbingan", updateData, {
      id_bimbingan: id,
    });

    if (error) {
      throw new Error(`Failed to update bimbingan: ${error.message}`);
    }

    return data;
  }

  static async deleteBimbingan(id) {
    const { data, error } = await db.delete("bimbingan", { id_bimbingan: id });

    if (error) {
      throw new Error(`Failed to delete bimbingan: ${error.message}`);
    }

    return data;
  }

  // Get siswa by NIS untuk lookup
  static async getSiswaByNis(nis) {
    const { data, error } = await supabase
      .from("siswa")
      .select("id_siswa, nis, nama_siswa")
      .eq("nis", nis)
      .maybeSingle();

    if (error) {
      throw new Error(`Failed to get siswa: ${error.message}`);
    }

    return data;
  }

  // Get orang tua by siswa_id untuk notifikasi
  static async getOrangTuaBySiswaId(siswaId) {
    const { data, error } = await supabase
      .from("orang_tua")
      .select(`
        id_orangtua,
        siswa_id,
        pengguna_id,
        pengguna:pengguna_id (
          id_pengguna,
          nama,
          email
        )
      `)
      .eq("siswa_id", siswaId)
      .maybeSingle();

    if (error) {
      throw new Error(`Failed to get orang tua: ${error.message}`);
    }

    return data;
  }

  // Get pengguna siswa untuk notifikasi
  static async getPenggunaSiswaById(siswaId) {
    const { data, error } = await supabase
      .from("siswa")
      .select(`
        id_siswa,
        nis,
        nama_siswa,
        pengguna_id,
        pengguna:pengguna_id (
          id_pengguna,
          nama,
          email
        )
      `)
      .eq("id_siswa", siswaId)
      .maybeSingle();

    if (error) {
      throw new Error(`Failed to get pengguna siswa: ${error.message}`);
    }

    return data;
  }
}
