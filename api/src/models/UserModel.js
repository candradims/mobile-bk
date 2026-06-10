import { db, supabase, withRetry } from "../config/database.js";

export class UserModel {
  // Get user by email
  static async getUserByEmail(email) {
    try {
      const { data, error } = await withRetry(() =>
        supabase
          .from("pengguna")
          .select(
            "id_pengguna, nama, email, password, role, tanggal_daftar, is_active, profile, notifikasi_last_read, created_at, updated_at",
          )
          .eq("email", email)
          .maybeSingle(),
      );

      if (error) throw error;
      return data;
    } catch (error) {
      console.error("❌ Error getting user by email:", error.message);
      throw error;
    }
  }

  // Get user by ID
  static async getUserById(id) {
    try {
      const { data, error } = await withRetry(() =>
        supabase
          .from("pengguna")
          .select(
            "id_pengguna, nama, email, password, role, tanggal_daftar, is_active, profile, notifikasi_last_read, created_at, updated_at",
          )
          .eq("id_pengguna", id)
          .maybeSingle(),
      );

      if (error) throw error;
      return data;
    } catch (error) {
      console.error("❌ Error getting user by ID:", error.message);
      throw error;
    }
  }

  // Get all users
  static async getAllUsers() {
    try {
      const { data, error } = await db.selectColumns(
        "pengguna",
        "id_pengguna, nama, email, password, role, tanggal_daftar, is_active, profile, notifikasi_last_read, created_at, updated_at",
      );

      if (error) throw error;
      return data || [];
    } catch (error) {
      console.error("❌ Error getting all users:", error.message);
      throw error;
    }
  }

  // Create new user
  static async createUser(userData) {
    try {
      console.log("Creating user with data:", userData);

      const userDataToInsert = {
        nama: userData.nama,
        email: userData.email,
        password: userData.password,
        role: userData.role,
        tanggal_daftar:
          userData.tanggal_daftar || new Date().toISOString().split("T")[0],
        is_active: userData.is_active !== undefined ? userData.is_active : true,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      };

      console.log("Data to insert:", userDataToInsert);

      const { data, error } = await db.insert("pengguna", [userDataToInsert]);

      if (error) {
        console.error("❌ Supabase insert error:", error);
        console.error("Error details:", error.details);
        console.error("Error hint:", error.hint);
        console.error("Error code:", error.code);
        throw new Error(error.message);
      }

      console.log("✅ User created successfully:", data);
      return data;
    } catch (error) {
      console.error("❌ Create user error:", error);
      throw new Error(`Gagal membuat data pengguna: ${error.message}`);
    }
  }

  // Update user
  static async updateUser(id, userData) {
    try {
      console.log("📝 UserModel - Updating user with id:", id);
      console.log("📝 UserModel - Update data:", userData);

      // Validasi ID
      if (!id) {
        throw new Error("User ID tidak boleh kosong");
      }

      // Validasi userData tidak kosong
      if (!userData || Object.keys(userData).length === 0) {
        throw new Error("Data update tidak boleh kosong");
      }

      // Tambahkan updated_at
      const updateData = {
        ...userData,
        updated_at: new Date().toISOString(),
      };

      const { data, error } = await db.update("pengguna", updateData, {
        id_pengguna: id,
      });

      if (error) {
        console.error("❌ Supabase error in updateUser:", error);
        console.error("❌ Error code:", error.code);
        console.error("❌ Error message:", error.message);
        console.error("❌ Error details:", error.details);
        throw new Error(`Supabase error: ${error.message}`);
      }

      if (!data || data.length === 0) {
        console.log("❌ No user found with ID:", id);
        throw new Error("User tidak ditemukan atau tidak ada perubahan");
      }

      console.log("✅ User updated successfully:", data);
      return data;
    } catch (error) {
      console.error("❌ Error in updateUser:", error);
      throw new Error(`Gagal memperbarui data pengguna: ${error.message}`);
    }
  }

  // Delete user
  static async deleteUser(id) {
    try {
      console.log("🗑️ Deleting user with id:", id);

      const { data, error } = await db.delete("pengguna", { id_pengguna: id });

      if (error) {
        console.error("❌ Supabase error in deleteUser:", error);
        throw error;
      }

      console.log("✅ User deleted successfully:", data);
      return data;
    } catch (error) {
      console.error("❌ Error in deleteUser:", error);
      throw new Error(`Gagal menghapus data pengguna: ${error.message}`);
    }
  }

  // Get users by role
  static async getUsersByRole(role) {
    try {
      const { data, error } = await supabase
        .from("pengguna")
        .select(
          "id_pengguna, nama, email, role, tanggal_daftar, is_active, notifikasi_last_read, created_at, updated_at",
        )
        .eq("role", role);

      if (error) throw error;
      return data || [];
    } catch (error) {
      console.error("❌ Error getting users by role:", error.message);
      throw error;
    }
  }

  // Get user by nama and role
  static async getUserByNamaAndRole(nama, role) {
    try {
      const { data, error } = await supabase
        .from("pengguna")
        .select(
          "id_pengguna, nama, email, role, tanggal_daftar, is_active, notifikasi_last_read, created_at, updated_at",
        )
        .ilike("nama", nama)
        .eq("role", role)
        .maybeSingle();

      if (error) throw error;
      return data;
    } catch (error) {
      console.error("❌ Error getting user by nama and role:", error.message);
      throw error;
    }
  }

  // Update notifikasi_last_read
  static async updateNotifikasiLastRead(id) {
    try {
      if (!id) throw new Error("User ID tidak boleh kosong");

      const updateData = {
        notifikasi_last_read: new Date().toISOString(),
      };

      const { data, error } = await db.update("pengguna", updateData, {
        id_pengguna: id,
      });

      if (error) throw error;
      return data;
    } catch (error) {
      console.error("❌ Error updating notifikasi_last_read:", error.message);
      throw error;
    }
  }
}
