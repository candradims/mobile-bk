import React, { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { Search, Filter, RefreshCw, Activity, Calendar, User, Info, Clock, CheckCircle, AlertTriangle, XCircle, Upload, Download } from 'lucide-react';
import dayjs from 'dayjs';
import 'dayjs/locale/id';
import relativeTime from 'dayjs/plugin/relativeTime';

dayjs.extend(relativeTime);
dayjs.locale('id');

const Index = () => {
const [logs, setLogs] = useState([]);
const [isLoading, setIsLoading] = useState(true);
const [searchTerm, setSearchTerm] = useState('');
const [filterModul, setFilterModul] = useState('');
const [filterJenis, setFilterJenis] = useState('');
const [currentPage, setCurrentPage] = useState(1);
const itemsPerPage = 10;

const colors = {
primary: '#035b71',
secondary: '#00bfca',
tertiary: '#00a2b9',
accent1: '#008bb0',
accent2: '#0090a8',
success: '#3fba8c',
light: '#cbebea',
white: '#ffffff',
gray50: '#f8fafc',
gray100: '#f1f5f9',
gray200: '#e2e8f0',
gray300: '#cbd5e1',
gray400: '#94a3b8',
gray500: '#64748b',
gray600: '#475569',
gray700: '#334155',
gray800: '#1e293b',
gray900: '#0f172a'
};

const getJenisBadgeColor = (jenis) => {
switch (jenis?.toUpperCase()) {
case 'CREATE': return { bg: '#dcfce7', text: '#166534', border: '#bbf7d0', icon: <CheckCircle size={16} color="#166534" /> };
case 'UPDATE': return { bg: '#fef9c3', text: '#854d0e', border: '#fef08a', icon: <AlertTriangle size={16} color="#854d0e" /> };
case 'DELETE': return { bg: '#fee2e2', text: '#991b1b', border: '#fecaca', icon: <XCircle size={16} color="#991b1b" /> };
case 'IMPORT': return { bg: '#e0e7ff', text: '#3730a3', border: '#c7d2fe', icon: <Download size={16} color="#3730a3" /> };
case 'UPLOAD': return { bg: '#f3e8ff', text: '#6b21a8', border: '#e9d5ff', icon: <Upload size={16} color="#6b21a8" /> };
default: return { bg: '#f1f5f9', text: '#475569', border: '#e2e8f0', icon: <Activity size={16} color="#475569" /> };
}
};

const fetchLogs = async () => {
try {
setIsLoading(true);
const response = await fetch(`${import.meta.env.VITE_REACT_APP_BACKEND_BASEURL}/log-aktivitas`, {
method: 'GET',
headers: {
'Content-Type': 'application/json',
'Authorization': `Bearer ${localStorage.getItem('authToken')}`
},
});

      const result = await response.json();

      if (response.ok && result.success) {
        setLogs(result.data);
      }
    } catch (error) {
      console.error('Error fetching logs:', error);
    } finally {
      setIsLoading(false);
    }

};

const handleReset = () => {
setSearchTerm('');
setFilterModul('');
setFilterJenis('');
setCurrentPage(1);
fetchLogs();
};

useEffect(() => {
fetchLogs();
}, []);

// Filter & Search
const filteredLogs = logs.filter(log => {
const matchSearch = searchTerm === '' ||
(log.keterangan && log.keterangan.toLowerCase().includes(searchTerm.toLowerCase())) ||
(log.pengguna?.nama && log.pengguna.nama.toLowerCase().includes(searchTerm.toLowerCase()));
const matchModul = filterModul === '' || log.modul === filterModul;
const matchJenis = filterJenis === '' || log.jenis_aktivitas === filterJenis;

    return matchSearch && matchModul && matchJenis;

});

// Unique moduls & jenis for dropdowns
const uniqueModuls = [...new Set(logs.map(log => log.modul).filter(Boolean))];
const uniqueJenis = [...new Set(logs.map(log => log.jenis_aktivitas).filter(Boolean))];

// Pagination
const totalPages = Math.ceil(filteredLogs.length / itemsPerPage);
const currentData = filteredLogs.slice(
(currentPage - 1) _ itemsPerPage,
currentPage _ itemsPerPage
);

return (
<div style={{
      minHeight: '100vh',
      background: `linear-gradient(135deg, ${colors.gray50} 0%, ${colors.light}30 100%)`,
      padding: '32px 24px',
      fontFamily: "'Open Sans', sans-serif"
    }}>
<div style={{ maxWidth: '1400px', margin: '0 auto' }}>

        {/* Header */}
        <motion.div
          initial={{ opacity: 0, y: -20 }}
          animate={{ opacity: 1, y: 0 }}
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            marginBottom: '32px',
            backgroundColor: colors.white,
            padding: '24px 32px',
            borderRadius: '20px',
            boxShadow: '0 4px 20px rgba(0, 0, 0, 0.05)',
            border: `1px solid ${colors.gray100}`
          }}
        >
          <div>
            <h1 style={{
              color: colors.primary,
              fontSize: '28px',
              fontWeight: '700',
              margin: '0 0 8px 0',
              letterSpacing: '-0.5px'
            }}>Log Aktivitas</h1>
            <p style={{ color: colors.gray500, margin: 0, fontSize: '15px' }}>
              Merekam jejak aktivitas sistem Guru BK
            </p>
          </div>
        </motion.div>

        {/* Filters and Search */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          style={{
            display: 'flex',
            gap: '16px',
            marginBottom: '32px',
            backgroundColor: colors.white,
            padding: '20px',
            borderRadius: '16px',
            boxShadow: '0 4px 20px rgba(0, 0, 0, 0.05)',
            border: `1px solid ${colors.gray100}`,
            flexWrap: 'wrap'
          }}
        >
          {/* Search */}
          <div style={{ flex: '1 1 300px', position: 'relative' }}>
            <Search size={20} color={colors.gray400} style={{ position: 'absolute', left: '16px', top: '50%', transform: 'translateY(-50%)' }} />
            <input
              type="text"
              placeholder="Cari keterangan aktivitas atau nama Guru BK..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              style={{
                width: '100%',
                padding: '14px 16px 14px 48px',
                borderRadius: '12px',
                border: `2px solid ${colors.gray200}`,
                fontSize: '15px',
                outline: 'none',
                transition: 'border-color 0.3s ease',
                boxSizing: 'border-box'
              }}
              onFocus={(e) => e.target.style.borderColor = colors.secondary}
              onBlur={(e) => e.target.style.borderColor = colors.gray200}
            />
          </div>

          {/* Filter Modul */}
          <div style={{ position: 'relative', minWidth: '200px' }}>
            <Filter size={18} color={colors.gray400} style={{ position: 'absolute', left: '16px', top: '50%', transform: 'translateY(-50%)' }} />
            <select
              value={filterModul}
              onChange={(e) => setFilterModul(e.target.value)}
              style={{
                width: '100%',
                padding: '14px 40px 14px 44px',
                borderRadius: '12px',
                border: `2px solid ${colors.gray200}`,
                fontSize: '15px',
                outline: 'none',
                appearance: 'none',
                backgroundColor: colors.white,
                cursor: 'pointer'
              }}
              onFocus={(e) => e.target.style.borderColor = colors.secondary}
              onBlur={(e) => e.target.style.borderColor = colors.gray200}
            >
              <option value="">Semua Modul</option>
              {uniqueModuls.map(modul => (
                <option key={modul} value={modul}>{modul}</option>
              ))}
            </select>
            {/* Custom dropdown arrow */}
            <div style={{ position: 'absolute', right: '16px', top: '50%', transform: 'translateY(-50%)', pointerEvents: 'none' }}>
              <svg width="12" height="8" viewBox="0 0 12 8" fill="none" xmlns="http://www.w3.org/2000/svg">
                <path d="M1 1.5L6 6.5L11 1.5" stroke={colors.gray500} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
              </svg>
            </div>
          </div>

          {/* Filter Jenis */}
          <div style={{ position: 'relative', minWidth: '200px' }}>
            <Activity size={18} color={colors.gray400} style={{ position: 'absolute', left: '16px', top: '50%', transform: 'translateY(-50%)' }} />
            <select
              value={filterJenis}
              onChange={(e) => setFilterJenis(e.target.value)}
              style={{
                width: '100%',
                padding: '14px 40px 14px 44px',
                borderRadius: '12px',
                border: `2px solid ${colors.gray200}`,
                fontSize: '15px',
                outline: 'none',
                appearance: 'none',
                backgroundColor: colors.white,
                cursor: 'pointer'
              }}
              onFocus={(e) => e.target.style.borderColor = colors.secondary}
              onBlur={(e) => e.target.style.borderColor = colors.gray200}
            >
              <option value="">Semua Aksi</option>
              {uniqueJenis.map(jenis => (
                <option key={jenis} value={jenis}>{jenis}</option>
              ))}
            </select>
            <div style={{ position: 'absolute', right: '16px', top: '50%', transform: 'translateY(-50%)', pointerEvents: 'none' }}>
              <svg width="12" height="8" viewBox="0 0 12 8" fill="none" xmlns="http://www.w3.org/2000/svg">
                <path d="M1 1.5L6 6.5L11 1.5" stroke={colors.gray500} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
              </svg>
            </div>
          </div>

          {/* Reset / Muat Ulang Button */}
          <button
            onClick={handleReset}
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '10px',
              padding: '12px 24px',
              backgroundColor: colors.white,
              color: colors.primary,
              border: `2px solid ${colors.gray200}`,
              borderRadius: '12px',
              fontWeight: '600',
              cursor: 'pointer',
              transition: 'all 0.3s ease',
              boxShadow: '0 4px 10px rgba(0, 0, 0, 0.05)',
              minWidth: 'fit-content'
            }}
            onMouseOver={(e) => {
              e.target.style.backgroundColor = colors.gray50;
              e.target.style.borderColor = colors.primary;
            }}
            onMouseOut={(e) => {
              e.target.style.backgroundColor = colors.white;
              e.target.style.borderColor = colors.gray200;
            }}
          >
            <RefreshCw size={18} className={isLoading ? "animate-spin" : ""} />
            Muat Ulang
          </button>
        </motion.div>

        {/* Timeline Table */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          style={{
            backgroundColor: colors.white,
            borderRadius: '20px',
            boxShadow: '0 4px 20px rgba(0, 0, 0, 0.05)',
            border: `1px solid ${colors.gray100}`,
            overflow: 'hidden'
          }}
        >
          {isLoading ? (
            <div style={{ padding: '60px', textAlign: 'center' }}>
              <div style={{
                width: '50px',
                height: '50px',
                border: `4px solid ${colors.gray200}`,
                borderTopColor: colors.secondary,
                borderRadius: '50%',
                animation: 'spin 1s linear infinite',
                margin: '0 auto 20px'
              }} />
              <p style={{ color: colors.gray500, fontSize: '16px' }}>Memuat riwayat aktivitas...</p>
              <style>{`
                @keyframes spin {
                  0% { transform: rotate(0deg); }
                  100% { transform: rotate(360deg); }
                }
              `}</style>
            </div>
          ) : currentData.length === 0 ? (
            <div style={{ padding: '80px 20px', textAlign: 'center' }}>
              <div style={{
                width: '80px',
                height: '80px',
                backgroundColor: colors.gray50,
                borderRadius: '50%',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                margin: '0 auto 20px'
              }}>
                <Info size={40} color={colors.gray400} />
              </div>
              <h3 style={{ color: colors.gray800, fontSize: '20px', fontWeight: '700', marginBottom: '8px' }}>Tidak Ada Data</h3>
              <p style={{ color: colors.gray500 }}>Belum ada riwayat aktivitas yang tercatat atau cocok dengan pencarian.</p>
            </div>
          ) : (
            <div style={{ width: '100%', overflowX: 'auto' }}>
              <table style={{ width: '100%', borderCollapse: 'collapse' }}>
                <thead>
                  <tr style={{ backgroundColor: colors.gray50, borderBottom: `2px solid ${colors.gray200}` }}>
                    <th style={{ padding: '16px 24px', textAlign: 'left', color: colors.gray600, fontWeight: '600', fontSize: '14px', width: '20%' }}>Aksi & Modul</th>
                    <th style={{ padding: '16px 24px', textAlign: 'left', color: colors.gray600, fontWeight: '600', fontSize: '14px', width: '45%' }}>Keterangan</th>
                    <th style={{ padding: '16px 24px', textAlign: 'left', color: colors.gray600, fontWeight: '600', fontSize: '14px', width: '20%' }}>Waktu</th>
                    <th style={{ padding: '16px 24px', textAlign: 'left', color: colors.gray600, fontWeight: '600', fontSize: '14px', width: '15%' }}>Pengguna</th>
                  </tr>
                </thead>
                <tbody>
                  {currentData.map((log, index) => {
                    const badgeStyle = getJenisBadgeColor(log.jenis_aktivitas);
                    const isLast = index === currentData.length - 1;

                    return (
                      <tr
                        key={log.id_log}
                        style={{
                          borderBottom: isLast ? 'none' : `1px solid ${colors.gray100}`,
                          transition: 'background-color 0.2s ease',
                        }}
                        onMouseOver={(e) => e.currentTarget.style.backgroundColor = colors.gray50}
                        onMouseOut={(e) => e.currentTarget.style.backgroundColor = 'transparent'}
                      >
                        {/* Aksi & Modul */}
                        <td style={{ padding: '20px 24px', verticalAlign: 'top' }}>
                          <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
                            <div style={{
                              display: 'inline-flex',
                              alignItems: 'center',
                              gap: '6px',
                              backgroundColor: badgeStyle.bg,
                              color: badgeStyle.text,
                              border: `1px solid ${badgeStyle.border}`,
                              padding: '4px 10px',
                              borderRadius: '8px',
                              fontSize: '12px',
                              fontWeight: '700',
                              letterSpacing: '0.5px',
                              width: 'fit-content'
                            }}>
                              {badgeStyle.icon}
                              {log.jenis_aktivitas}
                            </div>
                            {log.modul && (
                              <span style={{
                                color: colors.gray500,
                                fontSize: '13px',
                                fontWeight: '500',
                                display: 'flex',
                                alignItems: 'center',
                                gap: '6px'
                              }}>
                                <div style={{ width: '4px', height: '4px', borderRadius: '50%', backgroundColor: colors.gray400 }} />
                                {log.modul}
                              </span>
                            )}
                          </div>
                        </td>

                        {/* Keterangan */}
                        <td style={{ padding: '20px 24px', verticalAlign: 'top' }}>
                          <p style={{
                            color: colors.gray800,
                            fontSize: '15px',
                            lineHeight: '1.5',
                            margin: 0,
                            fontWeight: '500'
                          }}>
                            {log.keterangan}
                          </p>
                        </td>

                        {/* Waktu */}
                        <td style={{ padding: '20px 24px', verticalAlign: 'top' }}>
                          <div style={{ display: 'flex', flexDirection: 'column', gap: '4px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '6px', color: colors.gray700, fontWeight: '600', fontSize: '14px' }}>
                              <Clock size={16} color={colors.primary} />
                              {dayjs(log.created_at).fromNow()}
                            </div>
                            <div style={{ color: colors.gray500, fontSize: '13px', marginLeft: '22px' }}>
                              {dayjs(log.created_at).format('DD MMM YYYY, HH:mm')}
                            </div>
                          </div>
                        </td>

                        {/* Pengguna */}
                        <td style={{ padding: '20px 24px', verticalAlign: 'top' }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                            <div style={{
                              width: '32px',
                              height: '32px',
                              borderRadius: '50%',
                              backgroundColor: colors.light,
                              display: 'flex',
                              alignItems: 'center',
                              justifyContent: 'center',
                              color: colors.primary,
                              fontWeight: 'bold',
                              fontSize: '14px'
                            }}>
                              {log.pengguna?.nama ? log.pengguna.nama.charAt(0).toUpperCase() : 'U'}
                            </div>
                            <div style={{ display: 'flex', flexDirection: 'column' }}>
                              <span style={{ color: colors.gray800, fontWeight: '600', fontSize: '14px' }}>
                                {log.pengguna?.nama || 'Unknown User'}
                              </span>
                            </div>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}

          {/* Pagination */}
          {totalPages > 1 && !isLoading && (
            <motion.div
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.3 }}
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                marginTop: '24px',
                paddingTop: '20px',
                paddingBottom: '24px',
                paddingLeft: '32px',
                paddingRight: '32px',
                borderTop: `2px solid ${colors.gray100}`
              }}
            >
              <p style={{
                color: colors.gray600,
                fontSize: '14px',
                fontWeight: '500',
                margin: 0
              }}>
                Menampilkan {(currentPage - 1) * itemsPerPage + 1} - {Math.min(currentPage * itemsPerPage, filteredLogs.length)} dari {filteredLogs.length} data
              </p>
              <div style={{
                display: 'flex',
                gap: '8px',
                alignItems: 'center'
              }}>
                <motion.button
                  onClick={() => setCurrentPage(prev => Math.max(prev - 1, 1))}
                  disabled={currentPage === 1}
                  whileHover={currentPage !== 1 ? { scale: 1.05, x: -2 } : {}}
                  whileTap={currentPage !== 1 ? { scale: 0.95 } : {}}
                  style={{
                    padding: '10px 20px',
                    background: currentPage === 1
                      ? colors.gray300
                      : `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`,
                    color: colors.white,
                    border: 'none',
                    borderRadius: '10px',
                    cursor: currentPage === 1 ? 'not-allowed' : 'pointer',
                    fontSize: '14px',
                    fontWeight: '600',
                    opacity: currentPage === 1 ? 0.5 : 1,
                    boxShadow: currentPage !== 1 ? '0 4px 12px rgba(0, 191, 202, 0.3)' : 'none'
                  }}
                >
                  ← Previous
                </motion.button>

                <div style={{
                  display: 'flex',
                  gap: '6px'
                }}>
                  {Array.from({ length: totalPages }, (_, i) => i + 1).map(page => {
                    // Hanya tampilkan 5 halaman di sekitar current page untuk menghemat ruang
                    if (
                      totalPages > 5 &&
                      page !== 1 &&
                      page !== totalPages &&
                      Math.abs(currentPage - page) > 1
                    ) {
                      if (Math.abs(currentPage - page) === 2) {
                        return <span key={page} style={{ padding: '8px', color: colors.gray400 }}>...</span>;
                      }
                      return null;
                    }

                    return (
                      <motion.button
                        key={page}
                        onClick={() => setCurrentPage(page)}
                        whileHover={{ scale: 1.1, y: -2 }}
                        whileTap={{ scale: 0.9 }}
                        style={{
                          minWidth: '40px',
                          height: '40px',
                          padding: '0 12px',
                          background: currentPage === page
                            ? `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`
                            : colors.white,
                          color: currentPage === page ? colors.white : colors.gray700,
                          border: `2px solid ${currentPage === page ? 'transparent' : colors.gray200}`,
                          borderRadius: '10px',
                          cursor: 'pointer',
                          fontSize: '14px',
                          fontWeight: '600',
                          boxShadow: currentPage === page
                            ? '0 4px 12px rgba(3, 91, 113, 0.3)'
                            : 'none'
                        }}
                      >
                        {page}
                      </motion.button>
                    );
                  })}
                </div>

                <motion.button
                  onClick={() => setCurrentPage(prev => Math.min(prev + 1, totalPages))}
                  disabled={currentPage === totalPages}
                  whileHover={currentPage !== totalPages ? { scale: 1.05, x: 2 } : {}}
                  whileTap={currentPage !== totalPages ? { scale: 0.95 } : {}}
                  style={{
                    padding: '10px 20px',
                    background: currentPage === totalPages
                      ? colors.gray300
                      : `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`,
                    color: colors.white,
                    border: 'none',
                    borderRadius: '10px',
                    cursor: currentPage === totalPages ? 'not-allowed' : 'pointer',
                    fontSize: '14px',
                    fontWeight: '600',
                    opacity: currentPage === totalPages ? 0.5 : 1,
                    boxShadow: currentPage !== totalPages ? '0 4px 12px rgba(0, 191, 202, 0.3)' : 'none'
                  }}
                >
                  Next →
                </motion.button>
              </div>
            </motion.div>
          )}
        </motion.div>
      </div>
    </div>

);
};

export default Index;
