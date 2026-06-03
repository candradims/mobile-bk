import { db, supabase, withRetry } from "../config/database.js";

export class DaftarPelanggaranModel {
  // Get all daftar pelanggaran with joins
  static async getAllDaftarPelanggaran() {
    const { data, error } = await supabase
      .from("daftar_pelanggaran")
      .select(`
        id_daftar_pelanggaran,
        siswa_id,
        pelanggaran_id,
        tanggal,
        jumlah_pelanggaran,
        total_skor,
        hukuman_diberikan,
        keterangan,
        status,
        surat_peringatan,
        surat_undangan,
        created_by,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan,
          pengguna:pengguna_id (
            nama
          )
        ),
        pelanggaran:pelanggaran_id (
          id_pelanggaran,
          kode_pelanggaran,
          jenis_pelanggaran,
          point,
          hukuman
        )
      `)
      .order('created_at', { ascending: false });

    if (error) {
      throw new Error(`Failed to get all daftar pelanggaran: ${error.message}`);
    }

    return data;
  }

  static async getAllDaftarPelanggaranByJurusan(jurusan) {
    const { data, error } = await withRetry(() =>
      supabase
        .from("daftar_pelanggaran")
        .select(`
          id_daftar_pelanggaran,
          siswa_id,
          pelanggaran_id,
          tanggal,
          jumlah_pelanggaran,
          total_skor,
          hukuman_diberikan,
          keterangan,
          status,
          surat_peringatan,
          surat_undangan,
          created_by,
          created_at,
          updated_at,
          siswa!inner (
            id_siswa,
            nis,
            nama_siswa,
            jurusan,
            pengguna:pengguna_id (
              nama
            )
          ),
          pelanggaran:pelanggaran_id (
            id_pelanggaran,
            kode_pelanggaran,
            jenis_pelanggaran,
            point,
            hukuman
          )
        `)
        .eq('siswa.jurusan', jurusan)
        .order('created_at', { ascending: false })
    );

    if (error) {
      throw new Error(`Failed to get all daftar pelanggaran by jurusan: ${error.message}`);
    }

    return data;
  }

  // Get daftar pelanggaran by ID
  static async getDaftarPelanggaranById(id) {
    const { data, error } = await db.selectColumns(
      "daftar_pelanggaran",
      `
        id_daftar_pelanggaran,
        siswa_id,
        pelanggaran_id,
        tanggal,
        jumlah_pelanggaran,
        total_skor,
        hukuman_diberikan,
        keterangan,
        status,
        surat_peringatan,
        surat_undangan,
        created_by,
        created_at,
        updated_at,
        siswa:siswa_id (
          id_siswa,
          nis,
          nama_siswa,
          jurusan
        ),
        pelanggaran:pelanggaran_id (
          id_pelanggaran,
          kode_pelanggaran,
          jenis_pelanggaran,
          point,
          hukuman
        )
      `,
      { id_daftar_pelanggaran: id },
    );

    if (error) {
      throw new Error(
        `Failed to get daftar pelanggaran by id: ${error.message}`,
      );
    }

    return data && data.length > 0 ? data[0] : null;
  }

  // Get daftar pelanggaran by siswa ID
  static async getDaftarPelanggaranBySiswaId(siswaId) {
    const { data, error } = await withRetry(() =>
      supabase
        .from("daftar_pelanggaran")
        .select(`
          id_daftar_pelanggaran,
          siswa_id,
          pelanggaran_id,
          tanggal,
          jumlah_pelanggaran,
          total_skor,
          hukuman_diberikan,
          keterangan,
          status,
          surat_peringatan,
          surat_undangan,
          created_by,
          created_at,
          updated_at,
          siswa:siswa_id (
            id_siswa,
            nis,
            nama_siswa,
            jurusan
          ),
          pelanggaran:pelanggaran_id (
            id_pelanggaran,
            kode_pelanggaran,
            jenis_pelanggaran,
            point,
            hukuman
          )
        `)
        .eq('siswa_id', siswaId)
        .order('created_at', { ascending: false })
    );

    if (error) {
      throw new Error(
        `Failed to get daftar pelanggaran by siswa: ${error.message}`,
      );
    }

    return data;
  }

  // Create daftar pelanggaran
  static async createDaftarPelanggaran(daftarPelanggaranData) {
    const { data, error } = await db.insert(
      "daftar_pelanggaran",
      daftarPelanggaranData,
    );

    if (error) {
      throw new Error(`Failed to create daftar pelanggaran: ${error.message}`);
    }

    return data;
  }

  // Update daftar pelanggaran
  static async updateDaftarPelanggaran(id, daftarPelanggaranData) {
    daftarPelanggaranData.updated_at = new Date().toISOString();

    const { data, error } = await db.update(
      "daftar_pelanggaran",
      daftarPelanggaranData,
      { id_daftar_pelanggaran: id },
    );

    if (error) {
      throw new Error(`Failed to update daftar pelanggaran: ${error.message}`);
    }

    return data;
  }

  // Delete daftar pelanggaran
  static async deleteDaftarPelanggaran(id) {
    const { data, error } = await db.delete("daftar_pelanggaran", {
      id_daftar_pelanggaran: id,
    });

    if (error) {
      throw new Error(`Failed to delete daftar pelanggaran: ${error.message}`);
    }

    return data;
  }

  // Delete all daftar pelanggaran by pelanggaran_id
  static async deleteDaftarPelanggaranByPelanggaranId(pelanggaranId) {
    const { data, error } = await db.delete("daftar_pelanggaran", {
      pelanggaran_id: pelanggaranId,
    });

    if (error) {
      throw new Error(
        `Failed to delete daftar pelanggaran by pelanggaran_id: ${error.message}`,
      );
    }

    return data;
  }
}

export default DaftarPelanggaranModel;
