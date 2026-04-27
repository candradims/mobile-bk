import WebChatModel from "../models/WebChatModel.js";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

class WebChatController {
  // Get conversations list
  static async getConversations(req, res) {
    try {
      // Get userId from JWT authenticated user
      const userId = req.user?.id_pengguna;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      const conversations = await WebChatModel.getConversations(userId);

      // Group by conversation partner
      const grouped = {};
      conversations.forEach((chat) => {
        const partnerId =
          chat.pengirim_id == userId ? chat.penerima_id : chat.pengirim_id;
        const partner =
          chat.pengirim_id == userId ? chat.penerima : chat.pengirim;

        if (!grouped[partnerId]) {
          grouped[partnerId] = {
            partnerId,
            partner,
            lastMessage: chat.pesan,
            lastMessageTime: chat.created_at,
            unreadCount: 0,
          };
        }

        // Count unread messages from this partner
        if (chat.penerima_id == userId && !chat.is_read) {
          grouped[partnerId].unreadCount++;
        }
      });

      const result = Object.values(grouped).sort(
        (a, b) => new Date(b.lastMessageTime) - new Date(a.lastMessageTime)
      );

      res.json({
        success: true,
        message: "Berhasil mendapatkan daftar percakapan",
        data: result,
      });
    } catch (error) {
      console.error("Get conversations error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mendapatkan daftar percakapan",
        error: error.message,
      });
    }
  }

  // Get messages with a specific user
  static async getMessages(req, res) {
    try {
      const userId = req.user?.id_pengguna;
      const { partnerId } = req.params;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      const messages = await WebChatModel.getMessages(userId, partnerId);

      // Mark messages as read
      await WebChatModel.markAsRead(userId, partnerId);

      res.json({
        success: true,
        message: "Berhasil mendapatkan pesan",
        data: messages,
      });
    } catch (error) {
      console.error("Get messages error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mendapatkan pesan",
        error: error.message,
      });
    }
  }

  // Send a message
  static async sendMessage(req, res) {
    try {
      const userId = req.user?.id_pengguna;
      const { penerima_id, pesan, media_type, media_name } = req.body;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      if (!penerima_id || (!pesan && !media_type)) {
        return res.status(400).json({
          success: false,
          message: "Penerima dan pesan atau media harus diisi",
        });
      }

      const message = await WebChatModel.sendMessage(
        userId,
        penerima_id,
        pesan || "",
        media_type,
        media_name
      );

      res.status(201).json({
        success: true,
        message: "Pesan berhasil dikirim",
        data: message,
      });
    } catch (error) {
      console.error("Send message error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengirim pesan",
        error: error.message,
      });
    }
  }

  // Get unread messages
  static async getUnreadMessages(req, res) {
    try {
      const userId = req.user?.id_pengguna;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      const unreadMessages = await WebChatModel.getUnreadMessages(userId);

      res.json({
        success: true,
        message: "Berhasil mendapatkan pesan belum dibaca",
        data: unreadMessages,
      });
    } catch (error) {
      console.error("Get unread messages error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mendapatkan pesan belum dibaca",
        error: error.message,
      });
    }
  }

  // Get unread count
  static async getUnreadCount(req, res) {
    try {
      const userId = req.user?.id_pengguna;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      const count = await WebChatModel.getUnreadCount(userId);

      res.json({
        success: true,
        message: "Berhasil mendapatkan jumlah pesan belum dibaca",
        data: { count },
      });
    } catch (error) {
      console.error("Get unread count error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mendapatkan jumlah pesan belum dibaca",
        error: error.message,
      });
    }
  }

  // Mark messages as read
  static async markAsRead(req, res) {
    try {
      const userId = req.user?.id_pengguna;
      const { senderId } = req.params;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      await WebChatModel.markAsRead(userId, senderId);

      res.json({
        success: true,
        message: "Pesan ditandai sudah dibaca",
      });
    } catch (error) {
      console.error("Mark as read error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menandai pesan",
        error: error.message,
      });
    }
  }

  // Get available chat partners
  static async getChatPartners(req, res) {
    try {
      const userRole = req.user?.role;

      if (!userRole) {
        return res.status(401).json({
          success: false,
          message: "User role tidak ditemukan",
        });
      }

      const partners = await WebChatModel.getChatPartners(userRole);

      res.json({
        success: true,
        message: "Berhasil mendapatkan daftar partner chat",
        data: partners,
      });
    } catch (error) {
      console.error("Get chat partners error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mendapatkan daftar partner chat",
        error: error.message,
      });
    }
  }

  // Delete a message
  static async deleteMessage(req, res) {
    try {
      const userId = req.user?.id_pengguna;
      const { messageId } = req.params;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      // Get message data first to check if it has media
      const messageData = await WebChatModel.deleteMessage(messageId, userId);

      // If message has media, delete the file
      if (messageData && messageData.media_server_name) {
        const uploadsPath = path.join(
          __dirname,
          "../../uploads/chat",
          messageData.media_server_name
        );

        // Delete file if exists
        if (fs.existsSync(uploadsPath)) {
          fs.unlinkSync(uploadsPath);
          console.log(`Deleted media file: ${messageData.media_server_name}`);
        }
      }

      res.json({
        success: true,
        message: "Pesan berhasil dihapus",
      });
    } catch (error) {
      console.error("Delete message error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal menghapus pesan",
        error: error.message,
      });
    }
  }

  // Upload media and send message
  static async uploadMedia(req, res) {
    try {
      const userId = req.user?.id_pengguna;
      const { penerima_id, pesan } = req.body;

      if (!userId) {
        return res.status(401).json({
          success: false,
          message: "User ID tidak ditemukan",
        });
      }

      if (!penerima_id) {
        return res.status(400).json({
          success: false,
          message: "Penerima harus diisi",
        });
      }

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "File media tidak ditemukan",
        });
      }

      // Get media info
      const mediaType = req.file.mimetype;
      const mediaName = req.file.originalname; // Original filename for display
      const mediaServerName = req.file.filename; // Server filename for file access

      const message = await WebChatModel.sendMessage(
        userId,
        penerima_id,
        pesan || "",
        mediaType,
        mediaName,
        mediaServerName
      );

      res.status(201).json({
        success: true,
        message: "Media berhasil diupload",
        data: message,
      });
    } catch (error) {
      console.error("Upload media error:", error);
      res.status(500).json({
        success: false,
        message: "Gagal mengupload media",
        error: error.message,
      });
    }
  }
}

export default WebChatController;
