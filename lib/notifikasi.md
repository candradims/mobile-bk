import React, { useState, useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { Bell, FileText, AlertCircle, CircleAlert, Check } from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';

const Notifikasi = ({ userRole }) => {
const [notifications, setNotifications] = useState([]);
const [unreadCount, setUnreadCount] = useState(0);
const [isOpen, setIsOpen] = useState(false);
const [loading, setLoading] = useState(false);
const [lastRead, setLastRead] = useState(null);
const dropdownRef = useRef(null);
const navigate = useNavigate();

const colors = {
primary: '#035b71',
secondary: '#00bfca',
tertiary: '#00a2b9',
accent1: '#008bb0',
success: '#3fba8c',
warning: '#f59e0b',
danger: '#ef4444',
light: '#cbebea',
white: '#ffffff',
gray50: '#f8fafc',
gray100: '#f1f5f9',
gray200: '#e2e8f0',
gray400: '#94a3b8',
gray500: '#64748b',
gray700: '#334155',
gray800: '#1e293b'
};

// Tutup dropdown jika klik di luar
useEffect(() => {
const handleClickOutside = (event) => {
if (dropdownRef.current && !dropdownRef.current.contains(event.target)) {
setIsOpen(false);
}
};

    document.addEventListener('mousedown', handleClickOutside);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
    };

}, []);

const fetchNotifications = async () => {
try {
setLoading(true);
const userDataStr = localStorage.getItem('userData');
if (!userDataStr) return;

      const userData = JSON.parse(userDataStr);
      const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');
      const penggunaId = userData.id_pengguna;

      if (!['siswa', 'orangtua'].includes(userRole?.toLowerCase())) {
        return; // Hanya siswa dan orang tua
      }

      // 1. Dapatkan notifikasi_last_read dari API pengguna untuk akurasi
      const userRes = await fetch(`http://localhost:3000/api/pengguna/${penggunaId}`, {
        headers: authHeaders
      });
      let currentLastRead = null;
      if (userRes.ok) {
        const userResult = await userRes.json();
        currentLastRead = userResult.data?.notifikasi_last_read;
        setLastRead(currentLastRead);
      }

      // 2. Dapatkan siswa_id
      let siswaId = null;
      if (userRole?.toLowerCase() === 'siswa') {
        const res = await fetch(`http://localhost:3000/api/siswa/pengguna/${penggunaId}`, { headers: authHeaders });
        if (res.ok) {
          const data = await res.json();
          siswaId = data.data?.id_siswa;
        }
      } else {
        const res = await fetch(`http://localhost:3000/api/orang-tua/pengguna/${penggunaId}`, { headers: authHeaders });
        if (res.ok) {
          const data = await res.json();
          siswaId = data.data?.siswa_id;
        }
      }

      if (!siswaId) return;

      // 3. Dapatkan data bimbingan dan pelanggaran
      const notifs = [];

      // Bimbingan
      const bimbinganRes = await fetch(`http://localhost:3000/api/bimbingan/siswa/${siswaId}`, { headers: authHeaders });
      if (bimbinganRes.ok) {
        const bimbinganData = await bimbinganRes.json();
        if (bimbinganData.data) {
          bimbinganData.data.forEach(item => {
            const itemDate = item.updated_at || item.created_at || item.tanggal;

            // Notifikasi Bimbingan Baru
            notifs.push({
              id: `bim_${item.id_bimbingan}`,
              type: 'bimbingan',
              title: 'Data Bimbingan Baru',
              description: `Bimbingan dengan ${item.nama_konselor} (${item.jenis})`,
              date: itemDate,
              path: userRole?.toLowerCase() === 'siswa' ? '/siswa/konseling' : '/orangtua/konseling',
              icon: CircleAlert,
              color: colors.primary
            });

            // Notifikasi Surat Home Visit (jika ada)
            if (item.surat_home_visit) {
              notifs.push({
                id: `bim_doc_${item.id_bimbingan}`,
                type: 'dokumen',
                title: 'Surat Home Visit',
                description: `Surat Home Visit dari konselor telah tersedia`,
                date: itemDate,
                path: userRole?.toLowerCase() === 'siswa' ? '/siswa/konseling' : '/orangtua/konseling',
                icon: FileText,
                color: colors.success
              });
            }
          });
        }
      }

      // Pelanggaran
      const pelanggaranRes = await fetch(`http://localhost:3000/api/daftar-pelanggaran/siswa/${siswaId}`, { headers: authHeaders });
      if (pelanggaranRes.ok) {
        const pelanggaranData = await pelanggaranRes.json();
        if (pelanggaranData.data) {
          pelanggaranData.data.forEach(item => {
            const itemDate = item.updated_at || item.created_at || item.tanggal;

            // Notifikasi Pelanggaran Baru
            notifs.push({
              id: `pel_${item.id_daftar_pelanggaran}`,
              type: 'pelanggaran',
              title: 'Data Pelanggaran Baru',
              description: `Pelanggaran: ${item.pelanggaran?.jenis_pelanggaran || 'Baru'}`,
              date: itemDate,
              path: userRole?.toLowerCase() === 'siswa' ? '/siswa/pelanggaran' : '/orangtua/pelanggaran',
              icon: AlertCircle,
              color: colors.danger
            });

            // Notifikasi Surat Peringatan
            if (item.surat_peringatan) {
              notifs.push({
                id: `pel_sp_${item.id_daftar_pelanggaran}`,
                type: 'dokumen',
                title: 'Surat Peringatan (SP)',
                description: `Dokumen Surat Peringatan telah diterbitkan`,
                date: itemDate,
                path: userRole?.toLowerCase() === 'siswa' ? '/siswa/pelanggaran' : '/orangtua/pelanggaran',
                icon: FileText,
                color: colors.warning
              });
            }

            // Notifikasi Surat Undangan
            if (item.surat_undangan) {
              notifs.push({
                id: `pel_su_${item.id_daftar_pelanggaran}`,
                type: 'dokumen',
                title: 'Surat Panggilan Orang Tua',
                description: `Dokumen Surat Panggilan telah diterbitkan`,
                date: itemDate,
                path: userRole?.toLowerCase() === 'siswa' ? '/siswa/pelanggaran' : '/orangtua/pelanggaran',
                icon: FileText,
                color: colors.secondary
              });
            }
          });
        }
      }

      // Urutkan dari yang terbaru
      notifs.sort((a, b) => new Date(b.date) - new Date(a.date));

      // Limit max 20 notifikasi
      const recentNotifs = notifs.slice(0, 20);
      setNotifications(recentNotifs);

      // Hitung unread (data yang lebih baru dari lastRead)
      if (currentLastRead) {
        const lastReadDate = new Date(currentLastRead);
        const unread = recentNotifs.filter(n => new Date(n.date) > lastReadDate).length;
        setUnreadCount(unread);
      } else {
        // Jika belum pernah baca sama sekali
        setUnreadCount(recentNotifs.length);
      }

    } catch (error) {
      console.error('Error fetching notifications:', error);
    } finally {
      setLoading(false);
    }

};

useEffect(() => {
if (['siswa', 'orangtua'].includes(userRole?.toLowerCase())) {
fetchNotifications();
}

    // Polling setiap 30 detik
    const interval = setInterval(() => {
      if (['siswa', 'orangtua'].includes(userRole?.toLowerCase())) {
        fetchNotifications();
      }
    }, 30000);
    return () => clearInterval(interval);

}, [userRole]);

const handleOpenDropdown = async () => {
setIsOpen(!isOpen);

    // Jika dibuka dan ada unread, update status
    if (!isOpen && unreadCount > 0) {
      try {
        const userDataStr = localStorage.getItem('userData');
        if (!userDataStr) return;

        const userData = JSON.parse(userDataStr);
        const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');
        const penggunaId = userData.id_pengguna;

        // Update ke API
        await fetch(`http://localhost:3000/api/pengguna/${penggunaId}/notifikasi-read`, {
          method: 'PUT',
          headers: authHeaders
        });

        setUnreadCount(0);
        setLastRead(new Date().toISOString());

        // Update local storage userData (opsional, tapi bagus agar sinkron)
        userData.notifikasi_last_read = new Date().toISOString();
        localStorage.setItem('userData', JSON.stringify(userData));

      } catch (error) {
        console.error('Error updating notification status:', error);
      }
    }

};

const handleNotificationClick = (path) => {
setIsOpen(false);
navigate(path);
};

const formatDate = (dateString) => {
if (!dateString) return '';
const date = new Date(dateString);
const now = new Date();

    const diffTime = Math.abs(now - date);
    const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));
    const diffHours = Math.floor(diffTime / (1000 * 60 * 60));
    const diffMinutes = Math.floor(diffTime / (1000 * 60));

    if (diffDays === 0) {
      if (diffHours === 0) {
        if (diffMinutes < 5) return 'Baru saja';
        return `${diffMinutes} mnt lalu`;
      }
      return `${diffHours} jam lalu`;
    } else if (diffDays === 1) {
      return 'Kemarin';
    } else if (diffDays < 7) {
      return `${diffDays} hari lalu`;
    } else {
      return date.toLocaleDateString('id-ID', { day: 'numeric', month: 'short' });
    }

};

// Jangan render jika bukan siswa atau orang tua
if (!['siswa', 'orangtua'].includes(userRole?.toLowerCase())) return null;

return (
<div style={{ position: 'relative' }} ref={dropdownRef}>
{/_ Tombol Lonceng _/}
<motion.button
whileHover={{ scale: 1.05 }}
whileTap={{ scale: 0.95 }}
onClick={handleOpenDropdown}
style={{
          width: '45px',
          height: '45px',
          borderRadius: '50%',
          background: isOpen ? 'rgba(255,255,255,0.2)' : 'rgba(255,255,255,0.12)',
          backdropFilter: 'blur(12px)',
          border: '1px solid rgba(255,255,255,0.25)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          cursor: 'pointer',
          position: 'relative',
          transition: 'all 0.3s ease',
          boxShadow: '0 4px 15px rgba(0,0,0,0.1)'
        }} >
<Bell size={20} color="white" />

        {/* Badge Unread */}
        <AnimatePresence>
          {unreadCount > 0 && (
            <motion.div
              initial={{ scale: 0 }}
              animate={{ scale: 1 }}
              exit={{ scale: 0 }}
              style={{
                position: 'absolute',
                top: '-2px',
                right: '-2px',
                background: colors.danger,
                color: 'white',
                fontSize: '11px',
                fontWeight: 'bold',
                minWidth: '20px',
                height: '20px',
                borderRadius: '10px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                padding: '0 5px',
                border: `2px solid ${colors.primary}`,
                boxShadow: '0 2px 5px rgba(0,0,0,0.2)'
              }}
            >
              {unreadCount > 99 ? '99+' : unreadCount}
            </motion.div>
          )}
        </AnimatePresence>
      </motion.button>

      {/* Dropdown Notifikasi */}
      <AnimatePresence>
        {isOpen && (
          <motion.div
            initial={{ opacity: 0, y: 10, scale: 0.95 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 10, scale: 0.95 }}
            transition={{ duration: 0.2 }}
            style={{
              position: 'absolute',
              top: '60px',
              right: '0',
              width: '350px',
              background: colors.white,
              borderRadius: '20px',
              boxShadow: '0 10px 40px rgba(0,0,0,0.15)',
              overflow: 'hidden',
              zIndex: 1000,
              border: `1px solid ${colors.gray200}`
            }}
          >
            {/* Header Dropdown */}
            <div style={{
              padding: '16px 20px',
              borderBottom: `1px solid ${colors.gray100}`,
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              background: colors.gray50
            }}>
              <h3 style={{ margin: 0, fontSize: '16px', fontWeight: '700', color: colors.gray800 }}>Notifikasi</h3>
              {unreadCount > 0 && (
                <span style={{ fontSize: '12px', color: colors.secondary, fontWeight: '600', display: 'flex', alignItems: 'center', gap: '4px' }}>
                  <Check size={14} /> Tandai dibaca
                </span>
              )}
            </div>

            {/* List Notifikasi */}
            <div style={{ maxHeight: '400px', overflowY: 'auto' }}>
              {loading && notifications.length === 0 ? (
                <div style={{ padding: '40px', textAlign: 'center', color: colors.gray500 }}>
                  Memuat notifikasi...
                </div>
              ) : notifications.length === 0 ? (
                <div style={{ padding: '40px 20px', textAlign: 'center' }}>
                  <div style={{ width: '60px', height: '60px', borderRadius: '50%', background: colors.gray50, display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 12px' }}>
                    <Bell size={24} color={colors.gray400} />
                  </div>
                  <p style={{ margin: 0, color: colors.gray500, fontSize: '14px' }}>Belum ada notifikasi baru</p>
                </div>
              ) : (
                notifications.map((notif, idx) => {
                  const isUnread = lastRead ? new Date(notif.date) > new Date(lastRead) : true;

                  return (
                    <motion.div
                      key={notif.id}
                      whileHover={{ backgroundColor: colors.gray50 }}
                      onClick={() => handleNotificationClick(notif.path)}
                      style={{
                        padding: '16px 20px',
                        borderBottom: idx < notifications.length - 1 ? `1px solid ${colors.gray100}` : 'none',
                        display: 'flex',
                        gap: '16px',
                        cursor: 'pointer',
                        background: isUnread ? '#f0fdfa' : 'transparent',
                        transition: 'background-color 0.2s ease',
                        position: 'relative'
                      }}
                    >
                      {/* Unread indicator */}
                      {isUnread && (
                        <div style={{
                          position: 'absolute',
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: '4px',
                          background: colors.secondary
                        }} />
                      )}

                      <div style={{
                        width: '40px',
                        height: '40px',
                        borderRadius: '50%',
                        background: `${notif.color}15`,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        flexShrink: 0
                      }}>
                        <notif.icon size={20} color={notif.color} />
                      </div>

                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '4px' }}>
                          <h4 style={{ margin: 0, fontSize: '14px', fontWeight: isUnread ? '700' : '600', color: colors.gray800 }}>
                            {notif.title}
                          </h4>
                          <span style={{ fontSize: '11px', color: colors.gray500, whiteSpace: 'nowrap', marginLeft: '8px' }}>
                            {formatDate(notif.date)}
                          </span>
                        </div>
                        <p style={{ margin: 0, fontSize: '13px', color: colors.gray600, lineHeight: '1.4' }}>
                          {notif.description}
                        </p>
                      </div>
                    </motion.div>
                  );
                })
              )}
            </div>

            {/* Footer */}
            {notifications.length > 0 && (
              <div style={{
                padding: '12px',
                textAlign: 'center',
                borderTop: `1px solid ${colors.gray100}`,
                background: colors.gray50
              }}>
                <span style={{ fontSize: '12px', color: colors.gray500 }}>
                  Menampilkan {notifications.length} notifikasi terbaru
                </span>
              </div>
            )}
          </motion.div>
        )}
      </AnimatePresence>
    </div>

);
};

export default Notifikasi;
