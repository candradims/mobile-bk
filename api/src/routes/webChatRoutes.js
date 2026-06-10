import express from "express";
import WebChatController from "../controllers/WebChatController.js";
import { authenticate } from "../middleware/auth.js";
import { uploadChatMedia } from "../middleware/upload.js";
import { pollingLimiter, uploadLimiter } from "../middleware/rateLimiter.js";

const router = express.Router();

// All routes require authentication
router.use(authenticate);

// Get available chat partners (Guru BK sees Siswa, Siswa sees Guru BK)
router.get("/partners", WebChatController.getChatPartners);

// Get conversations list
router.get("/conversations", WebChatController.getConversations);

// Get unread messages (with polling rate limiter)
router.get("/unread", pollingLimiter, WebChatController.getUnreadMessages);

// Get unread count (with polling rate limiter)
router.get("/unread/count", pollingLimiter, WebChatController.getUnreadCount);

// Get messages with a specific user
router.get("/messages/:partnerId", WebChatController.getMessages);

// Send a message
router.post("/send", WebChatController.sendMessage);

// Upload media and send message
router.post(
  "/upload",
  uploadLimiter,
  uploadChatMedia.single("media"),
  WebChatController.uploadMedia,
);

// Mark messages as read from a specific sender
router.put("/read/:senderId", WebChatController.markAsRead);

// Delete a message
router.delete("/message/:messageId", WebChatController.deleteMessage);

export default router;
