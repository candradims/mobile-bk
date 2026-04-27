import { db } from "../config/database.js";

const PelanggaranModel = {
  // Get all pelanggaran
  async getAllPelanggaran() {
    const result = await db
      .selectColumns("pelanggaran", "*")
      .order("created_at", { ascending: false });

    return result;
  },

  // Get pelanggaran by ID
  async getPelanggaranById(id) {
    const result = await db
      .selectColumns("pelanggaran", "*")
      .eq("id_pelanggaran", id)
      .maybeSingle();

    return result;
  },

  // Get pelanggaran by kode
  async getPelanggaranByKode(kode) {
    const result = await db
      .selectColumns("pelanggaran", "*")
      .eq("kode_pelanggaran", kode)
      .maybeSingle();

    return result;
  },

  // Get pelanggaran by jenis
  async getPelanggaranByJenis(jenis) {
    const result = await db
      .selectColumns("pelanggaran", "*")
      .ilike("jenis_pelanggaran", `%${jenis}%`)
      .order("created_at", { ascending: false });

    return result;
  },

  // Get active pelanggaran only
  async getActivePelanggaran() {
    const result = await db
      .selectColumns("pelanggaran", "*")
      .eq("is_active", true)
      .order("created_at", { ascending: false });

    return result;
  },

  // Create pelanggaran
  async createPelanggaran(data) {
    const result = await db.insert("pelanggaran", {
      tanggal: data.tanggal || new Date().toISOString().split("T")[0],
      kode_pelanggaran: data.kode_pelanggaran,
      jenis_pelanggaran: data.jenis_pelanggaran,
      point: data.point,
      hukuman: data.hukuman,
      is_active: data.is_active !== undefined ? data.is_active : true,
    });

    return result;
  },

  // Update pelanggaran
  async updatePelanggaran(id, data) {
    const updateData = {
      updated_at: new Date().toISOString(),
    };

    if (data.tanggal !== undefined) updateData.tanggal = data.tanggal;
    if (data.kode_pelanggaran !== undefined)
      updateData.kode_pelanggaran = data.kode_pelanggaran;
    if (data.jenis_pelanggaran !== undefined)
      updateData.jenis_pelanggaran = data.jenis_pelanggaran;
    if (data.point !== undefined) updateData.point = data.point;
    if (data.hukuman !== undefined) updateData.hukuman = data.hukuman;
    if (data.is_active !== undefined) updateData.is_active = data.is_active;

    const result = await db.update("pelanggaran", updateData, {
      id_pelanggaran: id,
    });

    return result;
  },

  // Delete pelanggaran
  async deletePelanggaran(id) {
    const result = await db.delete("pelanggaran", { id_pelanggaran: id });

    return result;
  },

  // Check if kode already exists (for validation)
  async checkKodeExists(kode, excludeId = null) {
    let query = db
      .selectColumns("pelanggaran", "id_pelanggaran")
      .eq("kode_pelanggaran", kode);

    if (excludeId) {
      query = query.neq("id_pelanggaran", excludeId);
    }

    const result = await query.maybeSingle();
    return result;
  },
};

export default PelanggaranModel;
