import { db, supabase } from "../config/database.js";

export class SiswaModel {
  // Get all siswa
  static async getAllSiswa() {
    try {
      const { data, error } = await db.selectColumns(
        "siswa",
        "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
      );

      if (error) throw error;

      console.log("✅ Get all siswa successful");
      return data;
    } catch (error) {
      console.error("❌ Get all siswa error:", error);
      throw error;
    }
  }

  // Get siswa by ID
  static async getSiswaById(id) {
    try {
      const { data, error } = await supabase
        .from("siswa")
        .select(
          "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
        )
        .eq("id_siswa", id)
        .maybeSingle();

      if (error) throw error;

      console.log(`✅ Get siswa by ID ${id} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Get siswa by ID ${id} error:`, error);
      throw error;
    }
  }

  // Get siswa by NIS
  static async getSiswaByNIS(nis) {
    try {
      const { data, error } = await supabase
        .from("siswa")
        .select(
          "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
        )
        .eq("nis", nis)
        .maybeSingle();

      if (error) throw error;

      console.log(`✅ Get siswa by NIS ${nis} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Get siswa by NIS ${nis} error:`, error);
      throw error;
    }
  }

  // Get siswa by jurusan
  static async getSiswaByJurusan(jurusan) {
    try {
      const { data, error } = await supabase
        .from("siswa")
        .select(
          "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
        )
        .eq("jurusan", jurusan);

      if (error) throw error;

      console.log(`✅ Get siswa by jurusan ${jurusan} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Get siswa by jurusan ${jurusan} error:`, error);
      throw error;
    }
  }

  // Create siswa
  static async createSiswa(siswaData) {
    try {
      const data = {
        nis: siswaData.nis,
        nama_siswa: siswaData.nama_siswa,
        tempat_lahir: siswaData.tempat_lahir,
        tanggal_lahir: siswaData.tanggal_lahir,
        agama: siswaData.agama,
        alamat: siswaData.alamat,
        telepon: siswaData.telepon,
        jurusan: siswaData.jurusan,
        hobi: siswaData.hobi || null,
        cita_cita: siswaData.cita_cita || null,
        pengguna_id: siswaData.pengguna_id || null,
        is_active:
          siswaData.is_active !== undefined ? siswaData.is_active : true,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      };

      const { data: result, error } = await db.insert("siswa", data);

      if (error) throw error;

      console.log("✅ Create siswa successful:", result);
      return result[0];
    } catch (error) {
      console.error("❌ Create siswa error:", error);
      throw error;
    }
  }

  // Update siswa
  static async updateSiswa(id, siswaData) {
    try {
      const data = {
        ...siswaData,
        updated_at: new Date().toISOString(),
      };

      const { data: result, error } = await db.update("siswa", data, {
        id_siswa: id,
      });

      if (error) throw error;

      console.log(`✅ Update siswa ${id} successful:`, result);
      return result[0];
    } catch (error) {
      console.error(`❌ Update siswa ${id} error:`, error);
      throw error;
    }
  }

  // Delete siswa
  static async deleteSiswa(id) {
    try {
      const { data, error } = await db.delete("siswa", { id_siswa: id });

      if (error) throw error;

      console.log(`✅ Delete siswa ${id} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Delete siswa ${id} error:`, error);
      throw error;
    }
  }

  // Get siswa by pengguna_id (for logged-in siswa user)
  static async getSiswaByPenggunaId(penggunaId) {
    try {
      const { data, error } = await supabase
        .from("siswa")
        .select(
          "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
        )
        .eq("pengguna_id", penggunaId)
        .maybeSingle();

      if (error) throw error;

      console.log(`✅ Get siswa by pengguna_id ${penggunaId} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Get siswa by pengguna_id ${penggunaId} error:`, error);
      throw error;
    }
  }

  // Get siswa by nama (for fallback search)
  static async getSiswaByNama(nama) {
    try {
      const { data, error } = await supabase
        .from("siswa")
        .select(
          "id_siswa, nis, nama_siswa, tempat_lahir, tanggal_lahir, agama, alamat, telepon, jurusan, hobi, cita_cita, pengguna_id, is_active, created_at, updated_at",
        )
        .ilike("nama_siswa", `%${nama}%`)
        .maybeSingle();

      if (error) throw error;

      console.log(`✅ Get siswa by nama ${nama} successful`);
      return data;
    } catch (error) {
      console.error(`❌ Get siswa by nama ${nama} error:`, error);
      throw error;
    }
  }

  // Get distinct jurusan
  static async getDistinctJurusan() {
    try {
      const { data, error } = await db.selectColumns("siswa", "jurusan");

      if (error) throw error;

      // Extract unique jurusan values
      const uniqueJurusan = [
        ...new Set(data.map((item) => item.jurusan).filter(Boolean)),
      ];

      console.log("✅ Get distinct jurusan successful:", uniqueJurusan);
      return uniqueJurusan.sort();
    } catch (error) {
      console.error("❌ Get distinct jurusan error:", error);
      throw error;
    }
  }

  // Delete siswa by jurusan (bulk delete)
  static async deleteSiswaByJurusan(jurusan) {
    try {
      // First get all siswa IDs with this jurusan
      const { data: siswaList, error: fetchError } = await db
        .selectColumns("siswa", "id_siswa, pengguna_id")
        .eq("jurusan", jurusan);

      if (fetchError) throw fetchError;

      if (!siswaList || siswaList.length === 0) {
        console.log(`No siswa found with jurusan ${jurusan}`);
        return { deletedCount: 0, siswaIds: [], penggunaIds: [] };
      }

      const siswaIds = siswaList.map((s) => s.id_siswa);
      const penggunaIds = siswaList.map((s) => s.pengguna_id).filter(Boolean);

      // Delete each siswa one by one using the existing delete method
      for (const siswaId of siswaIds) {
        const { error: deleteError } = await db.delete("siswa", {
          id_siswa: siswaId,
        });
        if (deleteError) {
          console.error(`Failed to delete siswa ${siswaId}:`, deleteError);
        }
      }

      console.log(
        `✅ Delete siswa by jurusan ${jurusan} successful: ${siswaIds.length} records`,
      );
      return {
        deletedCount: siswaIds.length,
        siswaIds,
        penggunaIds,
      };
    } catch (error) {
      console.error(`❌ Delete siswa by jurusan ${jurusan} error:`, error);
      throw error;
    }
  }
}
