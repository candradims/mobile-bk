import React, { useState, useRef, useEffect } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { X, Send, Paperclip, Smile, User, Loader2, FileText, Image, Trash2 } from 'lucide-react';
import EmojiPicker from 'emoji-picker-react';

const Chat = ({ siswa, onClose, onSendMessage }) => {
const messagesEndRef = useRef(null);
const fileInputRef = useRef(null);
const [newMessage, setNewMessage] = useState('');
const [messages, setMessages] = useState([]);
const [loading, setLoading] = useState(true);
const [sending, setSending] = useState(false);
const [showEmojiPicker, setShowEmojiPicker] = useState(false);
const [showMediaPicker, setShowMediaPicker] = useState(false);
const [selectedFile, setSelectedFile] = useState(null);
const [filePreview, setFilePreview] = useState(null);
const [uploading, setUploading] = useState(false);
const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
const [messageToDelete, setMessageToDelete] = useState(null);

const colors = {
primary: '#035b71',
secondary: '#00bfca',
tertiary: '#00a2b9',
accent1: '#008bb0',
light: '#cbebea',
white: '#ffffff',
gray50: '#f8fafc',
gray100: '#f1f5f9',
gray200: '#e2e8f0',
gray300: '#cbd5e1',
gray400: '#94a3b8',
gray500: '#64748b',
gray700: '#334155',
success: '#22c55e',
danger: '#ef4444'
};

// Format time helper
const formatTime = (dateString) => {
const date = new Date(dateString);
return date.toLocaleTimeString('id-ID', { hour: '2-digit', minute: '2-digit' });
};

// Fetch messages from API
const fetchMessages = async () => {
try {
setLoading(true);
const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');

      const response = await fetch(`http://localhost:3000/api/web-chat/messages/${siswa.id}`, {
        headers: { 'Content-Type': 'application/json', ...authHeaders },
      });

      const result = await response.json();

      if (response.ok && result.success) {
        // Get current user ID from userData
        const userData = JSON.parse(localStorage.getItem('userData') || '{}');
        const currentUserId = userData.id_pengguna;

        const transformedMessages = result.data.map((msg) => ({
          id: msg.id_chat,
          sender: msg.pengirim_id == currentUserId ? 'admin' : 'siswa',
          text: msg.pesan,
          media_type: msg.media_type,
          media_name: msg.media_name,
          media_server_name: msg.media_server_name,
          time: formatTime(msg.created_at),
          date: new Date(msg.created_at).toLocaleDateString('id-ID')
        }));
        setMessages(transformedMessages);
      }
    } catch (error) {
      console.error('Error fetching messages:', error);
    } finally {
      setLoading(false);
    }

};

useEffect(() => {
fetchMessages();
}, [siswa.id]);

// Scroll to bottom when messages change
useEffect(() => {
messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
}, [messages]);

const handleSendMessage = async () => {
if (newMessage.trim() === '' || sending) return;

    try {
      setSending(true);
      const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');

      const response = await fetch('http://localhost:3000/api/web-chat/send', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', ...authHeaders },
        body: JSON.stringify({
          penerima_id: siswa.id,
          pesan: newMessage
        })
      });

      const result = await response.json();

      if (response.ok && result.success) {
        const newMsg = {
          id: result.data.id_chat,
          sender: 'admin',
          text: newMessage,
          time: formatTime(result.data.created_at),
          date: new Date(result.data.created_at).toLocaleDateString('id-ID')
        };

        setMessages([...messages, newMsg]);
        setNewMessage('');

        // Panggil callback untuk menghapus pesan dari daftar belum dibaca
        if (onSendMessage) {
          onSendMessage();
        }
      }
    } catch (error) {
      console.error('Error sending message:', error);
    } finally {
      setSending(false);
    }

};

const handleKeyPress = (e) => {
if (e.key === 'Enter' && !e.shiftKey) {
e.preventDefault();
if (selectedFile) {
handleUploadMedia();
} else {
handleSendMessage();
}
}
};

const handleEmojiClick = (emojiData) => {
setNewMessage(prev => prev + emojiData.emoji);
setShowEmojiPicker(false);
};

// Handle file selection
const handleFileSelect = (e) => {
const file = e.target.files[0];
if (!file) return;

    // Validate file type
    const allowedTypes = ['image/jpeg', 'image/jpg', 'application/pdf'];
    if (!allowedTypes.includes(file.type)) {
      alert('Tipe file tidak diizinkan. Hanya JPG, JPEG, dan PDF yang diperbolehkan.');
      return;
    }

    // Validate file size (max 5MB)
    if (file.size > 5 * 1024 * 1024) {
      alert('Ukuran file maksimal 5MB.');
      return;
    }

    setSelectedFile(file);
    setShowMediaPicker(false);

    // Create preview for images
    if (file.type.startsWith('image/')) {
      const reader = new FileReader();
      reader.onload = (e) => setFilePreview(e.target.result);
      reader.readAsDataURL(file);
    } else {
      setFilePreview(null);
    }

};

// Handle upload media
const handleUploadMedia = async () => {
if (!selectedFile || uploading) return;

    try {
      setUploading(true);
      const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');

      const formData = new FormData();
      formData.append('media', selectedFile);
      formData.append('penerima_id', siswa.id);
      formData.append('pesan', newMessage);

      const response = await fetch('http://localhost:3000/api/web-chat/upload', {
        method: 'POST',
        headers: { ...authHeaders },
        body: formData
      });

      const result = await response.json();

      if (response.ok && result.success) {
        const newMsg = {
          id: result.data.id_chat,
          sender: 'admin',
          text: newMessage,
          media_type: result.data.media_type,
          media_name: result.data.media_name,
          media_server_name: result.data.media_server_name,
          time: formatTime(result.data.created_at),
          date: new Date(result.data.created_at).toLocaleDateString('id-ID')
        };

        setMessages([...messages, newMsg]);
        setNewMessage('');
        setSelectedFile(null);
        setFilePreview(null);

        if (onSendMessage) {
          onSendMessage();
        }
      } else {
        alert(result.message || 'Gagal mengupload media');
      }
    } catch (error) {
      console.error('Error uploading media:', error);
      alert('Gagal mengupload media');
    } finally {
      setUploading(false);
    }

};

// Cancel file selection
const handleCancelFile = () => {
setSelectedFile(null);
setFilePreview(null);
};

// Delete message
const handleDeleteMessage = async (messageId) => {
setMessageToDelete(messageId);
setShowDeleteConfirm(true);
};

const confirmDelete = async () => {
if (!messageToDelete) return;

    try {
      const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');

      const response = await fetch(`http://localhost:3000/api/web-chat/message/${messageToDelete}`, {
        method: 'DELETE',
        headers: { ...authHeaders }
      });

      const result = await response.json();

      if (response.ok && result.success) {
        // Remove message from state
        setMessages(messages.filter(msg => msg.id !== messageToDelete));
      } else {
        alert(result.message || 'Gagal menghapus pesan');
      }
    } catch (error) {
      console.error('Error deleting message:', error);
      alert('Terjadi kesalahan saat menghapus pesan');
    } finally {
      setShowDeleteConfirm(false);
      setMessageToDelete(null);
    }

};

return (
<motion.div
initial={{ opacity: 0 }}
animate={{ opacity: 1 }}
exit={{ opacity: 0 }}
style={{
        position: 'fixed',
        top: 0,
        left: 0,
        right: 0,
        bottom: 0,
        background: 'rgba(0, 0, 0, 0.5)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 1000,
        padding: '20px'
      }}
onClick={onClose} >
<motion.div
initial={{ opacity: 0, scale: 0.9, y: 20 }}
animate={{ opacity: 1, scale: 1, y: 0 }}
exit={{ opacity: 0, scale: 0.9, y: 20 }}
transition={{ duration: 0.3 }}
style={{
          background: colors.white,
          borderRadius: '24px',
          boxShadow: '0 25px 50px rgba(0,0,0,0.15)',
          overflow: 'hidden',
          maxWidth: '600px',
          width: '100%',
          height: '80vh',
          maxHeight: '700px',
          display: 'flex',
          flexDirection: 'column'
        }}
onClick={(e) => e.stopPropagation()} >
{/_ Header _/}
<div style={{
          padding: '16px 20px',
          background: `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`,
          color: colors.white,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between'
        }}>
<div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
<div style={{ position: 'relative' }}>
<div style={{
                width: '44px',
                height: '44px',
                borderRadius: '50%',
                padding: '2px',
                background: `conic-gradient(${colors.secondary}, ${colors.success}, ${colors.tertiary}, ${colors.secondary})`,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center'
              }}>
{siswa.profile ? (
<img
src={siswa.profile}
alt={siswa.nama}
style={{
                      width: '100%',
                      height: '100%',
                      borderRadius: '50%',
                      objectFit: 'cover'
                    }}
/>
) : (
<div style={{
                    width: '100%',
                    height: '100%',
                    borderRadius: '50%',
                    background: 'rgba(255,255,255,0.2)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontSize: '16px',
                    fontWeight: '700',
                    color: colors.white
                  }}>
{siswa.nama.charAt(0).toUpperCase()}
</div>
)}
</div>
<div style={{
                position: 'absolute',
                bottom: '0',
                right: '0',
                width: '12px',
                height: '12px',
                borderRadius: '50%',
                background: colors.success,
                border: `2px solid ${colors.primary}`
              }} />
</div>
<div>
<h3 style={{ margin: 0, fontSize: '15px', fontWeight: '700' }}>{siswa.nama}</h3>
<p style={{ margin: '2px 0 0', fontSize: '12px', opacity: 0.9, display: 'flex', alignItems: 'center', gap: '4px' }}>
<span style={{ width: '6px', height: '6px', borderRadius: '50%', background: colors.success }} />
Online
</p>
</div>
</div>

          <motion.button
            whileHover={{ scale: 1.1 }}
            whileTap={{ scale: 0.9 }}
            onClick={onClose}
            style={{
              width: '36px',
              height: '36px',
              borderRadius: '50%',
              background: 'rgba(255,255,255,0.2)',
              border: 'none',
              cursor: 'pointer',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              color: colors.white
            }}
          >
            <X size={20} />
          </motion.button>
        </div>

        {/* Messages Area */}
        <div style={{
          flex: 1,
          overflowY: 'auto',
          padding: '20px',
          display: 'flex',
          flexDirection: 'column',
          gap: '12px',
          background: `linear-gradient(135deg, ${colors.gray50} 0%, ${colors.light} 100%)`
        }}>
          <AnimatePresence>
            {messages.map((msg, idx) => {
              const showDate = idx === 0 || msg.date !== messages[idx - 1].date;
              return (
              <React.Fragment key={msg.id}>
                {showDate && (
                  <div style={{ display: 'flex', justifyContent: 'center', margin: '16px 0' }}>
                    <span style={{
                      background: colors.white,
                      padding: '4px 12px',
                      borderRadius: '12px',
                      fontSize: '12px',
                      color: colors.gray600,
                      boxShadow: '0 1px 4px rgba(0,0,0,0.05)',
                      border: `1px solid ${colors.gray200}`,
                      fontWeight: '500'
                    }}>
                      {msg.date}
                    </span>
                  </div>
                )}
                <motion.div
                  initial={{ opacity: 0, y: 10, scale: 0.95 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={{ duration: 0.2, delay: idx * 0.03 }}
                style={{
                  display: 'flex',
                  justifyContent: msg.sender === 'admin' ? 'flex-end' : 'flex-start'
                }}
              >
                <div style={{
                  maxWidth: '75%',
                  display: 'flex',
                  flexDirection: msg.sender === 'admin' ? 'row-reverse' : 'row',
                  gap: '8px',
                  alignItems: 'flex-end'
                }}>
                  {msg.sender === 'siswa' && (
                    <div style={{
                      width: '30px',
                      height: '30px',
                      borderRadius: '50%',
                      padding: '2px',
                      background: `conic-gradient(${colors.secondary}, ${colors.success}, ${colors.tertiary}, ${colors.secondary})`,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      flexShrink: 0
                    }}>
                      {siswa.profile ? (
                        <img
                          src={siswa.profile}
                          alt={siswa.nama}
                          style={{
                            width: '100%',
                            height: '100%',
                            borderRadius: '50%',
                            objectFit: 'cover'
                          }}
                        />
                      ) : (
                        <div style={{
                          width: '100%',
                          height: '100%',
                          borderRadius: '50%',
                          background: `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`,
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          color: colors.white,
                          fontSize: '11px',
                          fontWeight: '600'
                        }}>
                          {siswa.nama.charAt(0).toUpperCase()}
                        </div>
                      )}
                    </div>
                  )}

                  <div style={{
                    background: msg.sender === 'admin'
                      ? `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`
                      : colors.white,
                    color: msg.sender === 'admin' ? colors.white : colors.gray700,
                    padding: '12px 16px',
                    borderRadius: msg.sender === 'admin'
                      ? '18px 18px 4px 18px'
                      : '18px 18px 18px 4px',
                    boxShadow: '0 2px 8px rgba(0,0,0,0.08)',
                    fontSize: '14px',
                    lineHeight: 1.5,
                    maxWidth: '100%'
                  }}>
                    {/* Media Content */}
                    {msg.media_server_name && msg.media_type && (
                      <div style={{ marginBottom: msg.text ? '8px' : '0' }}>
                        {msg.media_type.startsWith('image/') ? (
                          <img
                            src={`http://localhost:3000/uploads/chat/${msg.media_server_name}`}
                            alt="Media"
                            style={{
                              maxWidth: '200px',
                              maxHeight: '200px',
                              borderRadius: '12px',
                              cursor: 'pointer',
                              objectFit: 'cover'
                            }}
                            onClick={() => window.open(`http://localhost:3000/uploads/chat/${msg.media_server_name}`, '_blank')}
                          />
                        ) : msg.media_type === 'application/pdf' ? (
                          <a
                            href={`http://localhost:3000/uploads/chat/${msg.media_server_name}`}
                            target="_blank"
                            rel="noopener noreferrer"
                            style={{
                              display: 'flex',
                              alignItems: 'center',
                              gap: '8px',
                              padding: '10px 14px',
                              background: msg.sender === 'admin' ? 'rgba(255,255,255,0.15)' : colors.gray100,
                              borderRadius: '10px',
                              textDecoration: 'none',
                              color: msg.sender === 'admin' ? colors.white : colors.gray700
                            }}
                          >
                            <FileText size={20} />
                            <span style={{ fontSize: '13px', fontWeight: '500', maxWidth: '150px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                              {msg.media_name || 'Dokumen PDF'}
                            </span>
                          </a>
                        ) : null}
                      </div>
                    )}
                    {/* Text Content */}
                    {msg.text && <div>{msg.text}</div>}
                    <div style={{
                      fontSize: '10px',
                      opacity: 0.7,
                      marginTop: '6px',
                      textAlign: 'right'
                    }}>
                      {msg.time}
                    </div>
                  </div>

                  {msg.sender === 'admin' && (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexShrink: 0 }}>
                      <div style={{
                        width: '30px',
                        height: '30px',
                        borderRadius: '50%',
                        background: `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        color: colors.white
                      }}>
                        <User size={14} />
                      </div>
                      <button
                        onClick={() => handleDeleteMessage(msg.id)}
                        style={{
                          width: '30px',
                          height: '30px',
                          borderRadius: '50%',
                          background: colors.danger,
                          border: 'none',
                          cursor: 'pointer',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          transition: 'transform 0.2s, box-shadow 0.2s',
                          boxShadow: '0 2px 8px rgba(239, 68, 68, 0.3)'
                        }}
                        onMouseEnter={(e) => {
                          e.currentTarget.style.transform = 'scale(1.1)';
                          e.currentTarget.style.boxShadow = '0 4px 12px rgba(239, 68, 68, 0.4)';
                        }}
                        onMouseLeave={(e) => {
                          e.currentTarget.style.transform = 'scale(1)';
                          e.currentTarget.style.boxShadow = '0 2px 8px rgba(239, 68, 68, 0.3)';
                        }}
                        title="Hapus pesan"
                      >
                        <Trash2 size={14} color={colors.white} />
                      </button>
                    </div>
                  )}
                </div>
              </motion.div>
              </React.Fragment>
            )})}
          </AnimatePresence>
          <div ref={messagesEndRef} />
        </div>

        {/* File Input Hidden */}
        <input
          type="file"
          ref={fileInputRef}
          onChange={handleFileSelect}
          accept=".jpg,.jpeg,.pdf"
          style={{ display: 'none' }}
        />

        {/* File Preview */}
        {selectedFile && (
          <div style={{
            padding: '12px 20px',
            borderTop: `1px solid ${colors.gray200}`,
            background: colors.gray50,
            display: 'flex',
            alignItems: 'center',
            gap: '12px'
          }}>
            {filePreview ? (
              <img
                src={filePreview}
                alt="Preview"
                style={{
                  width: '60px',
                  height: '60px',
                  borderRadius: '8px',
                  objectFit: 'cover'
                }}
              />
            ) : (
              <div style={{
                width: '60px',
                height: '60px',
                borderRadius: '8px',
                background: colors.primary,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center'
              }}>
                <FileText size={24} color={colors.white} />
              </div>
            )}
            <div style={{ flex: 1 }}>
              <p style={{ margin: 0, fontSize: '14px', fontWeight: '500', color: colors.gray700 }}>
                {selectedFile.name}
              </p>
              <p style={{ margin: '4px 0 0', fontSize: '12px', color: colors.gray500 }}>
                {(selectedFile.size / 1024).toFixed(1)} KB
              </p>
            </div>
            <button
              onClick={handleCancelFile}
              style={{
                width: '32px',
                height: '32px',
                borderRadius: '50%',
                background: colors.danger,
                border: 'none',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center'
              }}
            >
              <X size={16} color={colors.white} />
            </button>
          </div>
        )}

        {/* Input Area */}
        <div style={{
          padding: '16px 20px',
          borderTop: `2px solid ${colors.gray100}`,
          display: 'flex',
          alignItems: 'center',
          gap: '10px',
          background: colors.white
        }}>
          <div style={{ position: 'relative' }}>
            <button
              onClick={() => setShowMediaPicker(!showMediaPicker)}
              style={{
                width: '40px',
                height: '40px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: showMediaPicker ? colors.secondary : colors.gray50,
                border: 'none',
                borderRadius: '10px',
                cursor: 'pointer',
                color: showMediaPicker ? colors.white : colors.gray500,
                transition: 'all 0.2s ease'
              }}
            >
              <Paperclip size={18} />
            </button>

            {/* Media Picker Popup */}
            <AnimatePresence>
              {showMediaPicker && (
                <motion.div
                  initial={{ opacity: 0, y: 10, scale: 0.95 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={{ opacity: 0, y: 10, scale: 0.95 }}
                  transition={{ duration: 0.2 }}
                  style={{
                    position: 'absolute',
                    bottom: '100%',
                    left: '0',
                    marginBottom: '10px',
                    background: colors.white,
                    borderRadius: '12px',
                    boxShadow: '0 10px 40px rgba(0,0,0,0.15)',
                    border: `1px solid ${colors.gray200}`,
                    padding: '8px',
                    minWidth: '180px',
                    zIndex: 100
                  }}
                >
                  <button
                    onClick={() => {
                      fileInputRef.current.accept = '.jpg,.jpeg';
                      fileInputRef.current.click();
                    }}
                    style={{
                      width: '100%',
                      padding: '12px 16px',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '12px',
                      background: 'transparent',
                      border: 'none',
                      borderRadius: '8px',
                      cursor: 'pointer',
                      fontSize: '14px',
                      color: colors.gray700,
                      transition: 'all 0.2s ease'
                    }}
                    onMouseOver={(e) => e.currentTarget.style.background = colors.gray100}
                    onMouseOut={(e) => e.currentTarget.style.background = 'transparent'}
                  >
                    <Image size={20} color={colors.secondary} />
                    Foto (JPG/JPEG)
                  </button>
                  <button
                    onClick={() => {
                      fileInputRef.current.accept = '.pdf';
                      fileInputRef.current.click();
                    }}
                    style={{
                      width: '100%',
                      padding: '12px 16px',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '12px',
                      background: 'transparent',
                      border: 'none',
                      borderRadius: '8px',
                      cursor: 'pointer',
                      fontSize: '14px',
                      color: colors.gray700,
                      transition: 'all 0.2s ease'
                    }}
                    onMouseOver={(e) => e.currentTarget.style.background = colors.gray100}
                    onMouseOut={(e) => e.currentTarget.style.background = 'transparent'}
                  >
                    <FileText size={20} color={colors.danger} />
                    Dokumen (PDF)
                  </button>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          <div style={{ flex: 1, position: 'relative' }}>
            <input
              type="text"
              value={newMessage}
              onChange={(e) => setNewMessage(e.target.value)}
              onKeyPress={handleKeyPress}
              placeholder="Ketik pesan..."
              style={{
                width: '100%',
                padding: '12px 44px 12px 16px',
                border: `2px solid ${colors.gray200}`,
                borderRadius: '14px',
                fontSize: '14px',
                outline: 'none',
                transition: 'all 0.3s ease',
                background: colors.gray50
              }}
              onFocus={(e) => { e.target.style.borderColor = colors.secondary; e.target.style.background = colors.white; }}
              onBlur={(e) => { e.target.style.borderColor = colors.gray200; e.target.style.background = colors.gray50; }}
            />
            <button
              onClick={() => setShowEmojiPicker(!showEmojiPicker)}
              style={{
                position: 'absolute',
                right: '10px',
                top: '50%',
                transform: 'translateY(-50%)',
                width: '28px',
                height: '28px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: showEmojiPicker ? colors.secondary : 'transparent',
                border: 'none',
                borderRadius: '8px',
                cursor: 'pointer',
                color: showEmojiPicker ? colors.white : colors.gray400,
                transition: 'all 0.2s ease'
              }}
            >
              <Smile size={18} />
            </button>

            {/* Emoji Picker Popup */}
            <AnimatePresence>
              {showEmojiPicker && (
                <motion.div
                  initial={{ opacity: 0, y: 10, scale: 0.95 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={{ opacity: 0, y: 10, scale: 0.95 }}
                  transition={{ duration: 0.2 }}
                  style={{
                    position: 'absolute',
                    bottom: '100%',
                    right: '0',
                    marginBottom: '10px',
                    zIndex: 100,
                    boxShadow: '0 10px 40px rgba(0,0,0,0.15)',
                    borderRadius: '8px',
                    overflow: 'hidden'
                  }}
                >
                  <EmojiPicker
                    onEmojiClick={handleEmojiClick}
                    searchDisabled={false}
                    skinTonesDisabled={true}
                    width={320}
                    height={400}
                  />
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          <motion.button
            whileHover={{ scale: 1.05, y: -2 }}
            whileTap={{ scale: 0.95 }}
            onClick={selectedFile ? handleUploadMedia : handleSendMessage}
            disabled={(newMessage.trim() === '' && !selectedFile) || sending || uploading}
            style={{
              width: '44px',
              height: '44px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              background: (newMessage.trim() === '' && !selectedFile) || sending || uploading
                ? colors.gray200
                : `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`,
              border: 'none',
              borderRadius: '14px',
              cursor: (newMessage.trim() === '' && !selectedFile) || sending || uploading ? 'not-allowed' : 'pointer',
              color: (newMessage.trim() === '' && !selectedFile) || sending || uploading ? colors.gray400 : colors.white,
              boxShadow: (newMessage.trim() === '' && !selectedFile) || sending || uploading ? 'none' : '0 4px 12px rgba(0,191,202,0.3)',
              transition: 'all 0.3s ease'
            }}
          >
            {(sending || uploading) ? <Loader2 size={18} style={{ animation: 'spin 1s linear infinite' }} /> : <Send size={18} />}
          </motion.button>
        </div>
      </motion.div>

      {/* Delete Confirmation Modal */}
      <AnimatePresence>
        {showDeleteConfirm && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            style={{
              position: 'fixed',
              top: 0,
              left: 0,
              right: 0,
              bottom: 0,
              background: 'rgba(0, 0, 0, 0.6)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              zIndex: 2000
            }}
            onClick={() => setShowDeleteConfirm(false)}
          >
            <motion.div
              initial={{ scale: 0.9, opacity: 0, y: 20 }}
              animate={{ scale: 1, opacity: 1, y: 0 }}
              exit={{ scale: 0.9, opacity: 0, y: 20 }}
              style={{
                background: colors.white,
                borderRadius: '20px',
                padding: '24px',
                maxWidth: '400px',
                width: '90%',
                boxShadow: '0 20px 60px rgba(0,0,0,0.3)'
              }}
              onClick={(e) => e.stopPropagation()}
            >
              <div style={{ textAlign: 'center', marginBottom: '20px' }}>
                <div style={{
                  width: '56px',
                  height: '56px',
                  borderRadius: '50%',
                  background: `linear-gradient(135deg, ${colors.danger}, #ff6b6b)`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  margin: '0 auto 16px',
                  boxShadow: '0 8px 20px rgba(239, 68, 68, 0.3)'
                }}>
                  <Trash2 size={28} color={colors.white} />
                </div>
                <h3 style={{
                  margin: '0 0 8px',
                  fontSize: '20px',
                  fontWeight: '700',
                  color: colors.gray700
                }}>
                  Hapus Pesan
                </h3>
                <p style={{
                  margin: 0,
                  fontSize: '14px',
                  color: colors.gray500,
                  lineHeight: 1.5
                }}>
                  Apakah Anda yakin ingin menghapus pesan ini? Tindakan ini tidak dapat dibatalkan.
                </p>
              </div>
              <div style={{ display: 'flex', gap: '12px' }}>
                <button
                  onClick={() => setShowDeleteConfirm(false)}
                  style={{
                    flex: 1,
                    padding: '12px',
                    borderRadius: '12px',
                    border: `2px solid ${colors.gray200}`,
                    background: colors.white,
                    color: colors.gray700,
                    fontSize: '14px',
                    fontWeight: '600',
                    cursor: 'pointer',
                    transition: 'all 0.2s'
                  }}
                  onMouseEnter={(e) => {
                    e.currentTarget.style.background = colors.gray50;
                    e.currentTarget.style.borderColor = colors.gray300;
                  }}
                  onMouseLeave={(e) => {
                    e.currentTarget.style.background = colors.white;
                    e.currentTarget.style.borderColor = colors.gray200;
                  }}
                >
                  Batal
                </button>
                <button
                  onClick={confirmDelete}
                  style={{
                    flex: 1,
                    padding: '12px',
                    borderRadius: '12px',
                    border: 'none',
                    background: `linear-gradient(135deg, ${colors.danger}, #ff6b6b)`,
                    color: colors.white,
                    fontSize: '14px',
                    fontWeight: '600',
                    cursor: 'pointer',
                    boxShadow: '0 4px 12px rgba(239, 68, 68, 0.3)',
                    transition: 'all 0.2s'
                  }}
                  onMouseEnter={(e) => {
                    e.currentTarget.style.transform = 'translateY(-2px)';
                    e.currentTarget.style.boxShadow = '0 6px 16px rgba(239, 68, 68, 0.4)';
                  }}
                  onMouseLeave={(e) => {
                    e.currentTarget.style.transform = 'translateY(0)';
                    e.currentTarget.style.boxShadow = '0 4px 12px rgba(239, 68, 68, 0.3)';
                  }}
                >
                  Ya, Hapus
                </button>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </motion.div>

);
};

export default Chat;
