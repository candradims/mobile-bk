import supabase from "../config/database.js";

class WebChatModel {
  // Get all conversations for a user (grouped by conversation partner)
  static async getConversations(userId) {
    // Get unique conversation partners
    const { data, error } = await supabase
      .from("web_chat")
      .select(
        `
        id_chat,
        pengirim_id,
        penerima_id,
        pesan,
        is_read,
        created_at,
        pengirim:pengguna!web_chat_pengirim_id_fkey(id_pengguna, nama, email, role, profile),
        penerima:pengguna!web_chat_penerima_id_fkey(id_pengguna, nama, email, role, profile)
      `,
      )
      .or(`pengirim_id.eq.${userId},penerima_id.eq.${userId}`)
      .order("created_at", { ascending: false });

    if (error) throw error;
    return data;
  }

  // Get chat messages between two users
  static async getMessages(userId1, userId2) {
    const { data, error } = await supabase
      .from("web_chat")
      .select(
        `
        id_chat,
        pengirim_id,
        penerima_id,
        pesan,
        is_read,
        read_at,
        media_type,
        media_name,
        media_server_name,
        created_at,
        pengirim:pengguna!web_chat_pengirim_id_fkey(id_pengguna, nama, email, role, profile),
        penerima:pengguna!web_chat_penerima_id_fkey(id_pengguna, nama, email, role, profile)
      `,
      )
      .or(
        `and(pengirim_id.eq.${userId1},penerima_id.eq.${userId2}),and(pengirim_id.eq.${userId2},penerima_id.eq.${userId1})`,
      )
      .order("created_at", { ascending: true });

    if (error) throw error;
    return data;
  }

  // Send a new message
  static async sendMessage(
    pengirimId,
    penerimaId,
    pesan,
    mediaType = null,
    mediaName = null,
    mediaServerName = null,
  ) {
    const { data, error } = await supabase
      .from("web_chat")
      .insert([
        {
          pengirim_id: pengirimId,
          penerima_id: penerimaId,
          pesan: pesan,
          media_type: mediaType,
          media_name: mediaName,
          media_server_name: mediaServerName,
        },
      ])
      .select(
        `
        id_chat,
        pengirim_id,
        penerima_id,
        pesan,
        is_read,
        media_type,
        media_name,
        media_server_name,
        created_at,
        pengirim:pengguna!web_chat_pengirim_id_fkey(id_pengguna, nama, email, role, profile),
        penerima:pengguna!web_chat_penerima_id_fkey(id_pengguna, nama, email, role, profile)
      `,
      )
      .single();

    if (error) throw error;
    return data;
  }

  // Mark messages as read
  static async markAsRead(receiverId, senderId) {
    const { data, error } = await supabase
      .from("web_chat")
      .update({
        is_read: true,
        read_at: new Date().toISOString(),
      })
      .eq("penerima_id", receiverId)
      .eq("pengirim_id", senderId)
      .eq("is_read", false)
      .select();

    if (error) throw error;
    return data;
  }

  // Get unread message count for a user
  static async getUnreadCount(userId) {
    const { data, error, count } = await supabase
      .from("web_chat")
      .select("*", { count: "exact", head: true })
      .eq("penerima_id", userId)
      .eq("is_read", false);

    if (error) throw error;
    return count;
  }

  // Get unread messages for a user
  static async getUnreadMessages(userId) {
    const { data, error } = await supabase
      .from("web_chat")
      .select(
        `
        id_chat,
        pengirim_id,
        penerima_id,
        pesan,
        is_read,
        media_type,
        media_name,
        media_server_name,
        created_at,
        pengirim:pengguna!web_chat_pengirim_id_fkey(id_pengguna, nama, email, role, profile)
      `,
      )
      .eq("penerima_id", userId)
      .eq("is_read", false)
      .order("created_at", { ascending: false });

    if (error) throw error;
    return data;
  }

  // Get available chat partners (Guru BK gets Siswa list, Siswa gets Guru BK list)
  static async getChatPartners(role) {
    let targetRole;
    if (role.toLowerCase() === "guru bk") {
      targetRole = "Siswa";
    } else if (role.toLowerCase() === "siswa") {
      targetRole = "Guru BK";
    } else {
      return [];
    }

    const { data, error } = await supabase
      .from("pengguna")
      .select("id_pengguna, nama, email, role, profile")
      .ilike("role", targetRole)
      .eq("is_active", true);

    if (error) throw error;

    if (targetRole === "Siswa" && data && data.length > 0) {
      // Fetch all siswa to match by pengguna_id or name (fallback)
      const { data: siswaList, error: siswaError } = await supabase
        .from("siswa")
        .select("pengguna_id, nama_siswa, jurusan");

      if (!siswaError && siswaList) {
        const jurusanMapById = {};
        const jurusanMapByName = {};
        siswaList.forEach((s) => {
          if (s.pengguna_id) {
            jurusanMapById[s.pengguna_id] = s.jurusan;
          }
          if (s.nama_siswa) {
            jurusanMapByName[s.nama_siswa.toLowerCase().trim()] = s.jurusan;
          }
        });

        return data.map((partner) => {
          let jurusan = "-";
          if (jurusanMapById[partner.id_pengguna]) {
            jurusan = jurusanMapById[partner.id_pengguna];
          } else if (
            partner.nama &&
            jurusanMapByName[partner.nama.toLowerCase().trim()]
          ) {
            jurusan = jurusanMapByName[partner.nama.toLowerCase().trim()];
          }
          return {
            ...partner,
            jurusan: jurusan,
          };
        });
      }
    }

    return data;
  }

  // Delete a message
  static async deleteMessage(messageId, userId) {
    const { data, error } = await supabase
      .from("web_chat")
      .delete()
      .eq("id_chat", messageId)
      .eq("pengirim_id", userId)
      .select("id_chat, media_type, media_server_name")
      .single();

    if (error) throw error;
    return data;
  }
}

export default WebChatModel;
