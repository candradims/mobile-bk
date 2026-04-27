import React, { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { X, Download, Loader2, FileText, Check } from 'lucide-react';
import jsPDF from 'jspdf';
import logoKop from '../../../assets/kop_logo.jpg';

const TemplateSP = ({ isOpen, onClose, data }) => {
const [orangTuaData, setOrangTuaData] = useState(null);
const [loading, setLoading] = useState(false);
const [generating, setGenerating] = useState(false);
const [showDownloadSuccess, setShowDownloadSuccess] = useState(false);

const colors = {
primary: '#035b71',
secondary: '#00bfca',
tertiary: '#00a2b9',
accent1: '#008bb0',
white: '#ffffff',
gray50: '#f8fafc',
gray100: '#f1f5f9',
gray200: '#e2e8f0',
gray300: '#cbd5e1',
gray400: '#94a3b8',
gray500: '#64748b',
gray700: '#334155'
};

// Get logged in user name (Guru BK)
const userData = JSON.parse(localStorage.getItem('userData') || '{}');
const guruBkName = userData.nama || 'Guru BK';

// Determine SP type based on hukuman
const getSPNumber = (hukuman) => {
if (!hukuman) return 0;
const h = hukuman.toLowerCase();
if (h.includes('surat peringatan 3') || h.includes('sp 3')) return 3;
if (h.includes('surat peringatan 2') || h.includes('sp 2')) return 2;
if (h.includes('surat peringatan 1') || h.includes('sp 1')) return 1;
return 0;
};

// Fetch orang tua data
useEffect(() => {
if (isOpen && data?.siswaId) {
fetchOrangTuaData();
}
}, [isOpen, data]);

const fetchOrangTuaData = async () => {
try {
setLoading(true);
const authHeaders = JSON.parse(localStorage.getItem('authHeaders') || '{}');
const response = await fetch(`http://localhost:3000/api/orang-tua/siswa/${data.siswaId}`, {
headers: {
'Content-Type': 'application/json',
...authHeaders,
},
});
const result = await response.json();
if (response.ok && result.success && result.data) {
setOrangTuaData(result.data);
}
} catch (error) {
console.error('Error fetching orang tua data:', error);
} finally {
setLoading(false);
}
};

const formatDate = (dateString) => {
if (!dateString) return '-';
const date = new Date(dateString);
const day = String(date.getDate()).padStart(2, '0');
const month = String(date.getMonth() + 1).padStart(2, '0');
const year = date.getFullYear();
return `${day}-${month}-${year}`;
};

const generateSuratPeringatanPDF = async () => {
if (!data) return;
setGenerating(true);

    try {
      const doc = new jsPDF('p', 'mm', 'a4');
      const pageWidth = doc.internal.pageSize.width;
      const margin = 25;
      const contentWidth = pageWidth - margin * 2;
      let y = 18;

      // Draw Kop Surat Header
      const img = new Image();
      img.src = logoKop;

      await new Promise((resolve) => {
        img.onload = resolve;
        img.onerror = resolve; // Continue even if image fails
      });

      // Add logo on the left (x, y, width, height)
      doc.addImage(img, 'JPEG', 18, 12, 22, 28);

      // Add Text centered
      const centerX = (pageWidth / 2) + 6;

      doc.setFont('times', 'normal');
      doc.setFontSize(14);
      doc.text('PEMERINTAH PROVINSI JAWA TIMUR', centerX, y, { align: 'center' });

      y += 6;
      doc.setFontSize(14);
      doc.text('DINAS PENDIDIKAN', centerX, y, { align: 'center' });

      y += 6;
      doc.setFont('times', 'bold');
      doc.setFontSize(15);
      doc.text('SMK NEGERI 1 DRIYOREJO', centerX, y, { align: 'center' });

      y += 5;
      doc.setFont('times', 'normal');
      doc.setFontSize(10);
      doc.text('Jalan Mirah Delima Kota Baru Driyorejo (KBD), Kabupaten Gresik, Jawa Timur 61177', centerX, y, { align: 'center' });

      y += 5;
      doc.text('Telepon (031) 7580088', centerX, y, { align: 'center' });

      y += 5;

      // Draw double line separator
      doc.setDrawColor(0, 0, 0);
      doc.setLineWidth(0.8);
      doc.line(15, y, pageWidth - 15, y);
      doc.setLineWidth(0.3);
      doc.line(15, y + 1.2, pageWidth - 15, y + 1.2);

      y += 8; // Gap before SURAT PERNYATAAN title

      // ─── HEADER: SURAT PERNYATAAN SP ───
      doc.setFont('times', 'bold');
      doc.setFontSize(14);
      doc.setTextColor(0, 0, 0);
      const spNumber = getSPNumber(data.hukuman);
      const title = `SURAT PERNYATAAN SP-${spNumber > 0 ? spNumber : ''}`;
      const titleWidth = doc.getTextWidth(title);
      doc.text(title, (pageWidth - titleWidth) / 2, y);

      // Underline the title
      doc.setDrawColor(0, 0, 0);
      doc.setLineWidth(0.5);
      const titleX = (pageWidth - titleWidth) / 2;
      doc.line(titleX, y + 1, titleX + titleWidth, y + 1);

      y += 8;

      // ─── IDENTITAS ───
      doc.setFont('times', 'normal');
      doc.setFontSize(12);

      doc.text('Yang bertanda tangan di bawah ini:', margin, y);
      y += 6;

      const ayah = orangTuaData ? (orangTuaData.nama_ayah || orangTuaData.namaAyah) : '';
      const ibu = orangTuaData ? (orangTuaData.nama_ibu || orangTuaData.namaIbu) : '';
      const namaOrtuText = ayah && ayah.trim() !== '-' ? ayah : (ibu && ibu.trim() !== '-' ? ibu : '............................................................');
      const telpText = orangTuaData ? (orangTuaData.telepon || orangTuaData.no_hp || '............................................................') : '............................................................';
      const alamatText = orangTuaData ? (orangTuaData.alamat || '............................................................') : '............................................................';

      const labelX = margin;
      const colonX = margin + 45;

      doc.text('Nama', labelX, y); doc.text(`: ${data.namaSiswa || '............................................................'}`, colonX, y); y += 6;
      doc.text('Kelas', labelX, y); doc.text(`: ${data.jurusan || '............................................................'}`, colonX, y); y += 6;
      doc.text('Nomor Induk', labelX, y); doc.text(`: ${data.nis || '............................................................'}`, colonX, y); y += 6;
      doc.text('Nama Orang Tua', labelX, y); doc.text(`: ${namaOrtuText}`, colonX, y); y += 6;
      doc.text('Alamat Orang Tua / Telp.', labelX, y); doc.text(`: ${alamatText} / ${telpText}`, colonX, y); y += 8;

      // ─── ISI PELANGGARAN ───
      doc.text('Menyatakan bahwa saya melanggar tata tertib sekolah, yaitu:', margin, y);
      y += 6;

      if (data.pelanggaranList && data.pelanggaranList.length > 0) {
        data.pelanggaranList.forEach((p, idx) => {
          const num = `${idx + 1}.  `;
          const tLines = doc.splitTextToSize(p.jenisPelanggaran || '', contentWidth - 10);
          tLines.forEach((line, lIdx) => {
             const rowText = lIdx === 0 ? num + line : '     ' + line;
             const tw = doc.getTextWidth(rowText);
             const spaceLeft = contentWidth - tw;
             let dots = '';
             if (lIdx === tLines.length - 1 && spaceLeft > 5) {
               while(doc.getTextWidth(dots) < spaceLeft - 3) dots += '.';
             }
             doc.text(rowText + (dots ? ' ' + dots : ''), margin, y);
             y += 6;
          });
        });
      }

      // ─── BAGIAN SANKSI YANG DIKOSONGKAN ───
      doc.text('        Sehubungan dengan pelanggaran tersebut, maka saya bersedia diberikan sanksi berupa:', margin, y);
      y += 6;

      const drawDotsFull = (yPos) => {
        let d = '';
        while(doc.getTextWidth(d) < contentWidth - 10) d += '.';
        doc.text('        ' + d, margin, yPos);
      };

      drawDotsFull(y);
      y += 6;

      const sanggupLines = doc.splitTextToSize('        Bila di kemudian hari saya melanggar tata tertib sekolah, maka saya sanggup menerima sanksi dari sekolah, yaitu:', contentWidth);
      sanggupLines.forEach(l => { doc.text(l, margin, y); y+=6; });

      const drawNumDotsFull = (numStr, yPos) => {
        let d = '';
        const startW = doc.getTextWidth(numStr);
        while(doc.getTextWidth(d) < contentWidth - startW - 2) d += '.';
        doc.text(numStr + ' ' + d, margin, yPos);
      };

      drawNumDotsFull('1.', y); y += 6;
      drawNumDotsFull('2.', y); y += 6;
      drawNumDotsFull('3.', y); y += 6;

      // ─── PENUTUP ───
      const penutupLines = doc.splitTextToSize('        Demikian surat pernyataan ini saya buat tanpa ada paksaan dari pihak manapun dan telah saya pertimbangkan dengan sebaik-baiknya.', contentWidth);
      penutupLines.forEach(l => { doc.text(l, margin, y); y += 6; });
      y += 8;

      // ─── TANGGAL & TTD ───
      const now = new Date();
      const bulanIndonesia = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
      const tanggalStr = `Gresik, ${now.getDate()} ${bulanIndonesia[now.getMonth()]} ${now.getFullYear()}`;

      const col1X = margin;
      const col2X = pageWidth / 2 + 10;

      doc.text('Mengetahui Orang Tua,', col1X, y);
      doc.text(tanggalStr, col2X, y);

      y += 6;
      doc.text('Yang membuat pernyataan,', col2X, y);

      if (spNumber >= 3) {
        doc.setLineWidth(0.2);
        doc.rect(col2X + 2, y + 2, 22, 12);
        doc.setFontSize(9);
        doc.text('Materai', col2X + 13, y + 7, { align: 'center' });
        doc.text('10000', col2X + 13, y + 12, { align: 'center' });
        doc.setFontSize(12);
      }

      y += 24; // space for signature

      doc.setLineWidth(0.3);
      doc.setDrawColor(0, 0, 0);
      doc.line(col1X, y, col1X + 60, y);
      doc.line(col2X, y, col2X + 60, y);

      y += 8;

      doc.text('Mengetahui,', col1X, y);
      y += 5;
      doc.text('Kepala SMKN 1 Driyorejo', col1X, y);
      doc.text('Wali Kelas', col2X, y);

      y += 24; // space for signatures

      const kepsekName = 'NUNUK ISDANTI, S.Pd., M.Pd.';
      doc.setFont('times', 'bold');
      doc.text(kepsekName, col1X, y);

      const kepsekWidth = doc.getTextWidth(kepsekName);
      doc.line(col1X, y + 1, col1X + kepsekWidth, y + 1);

      doc.setFont('times', 'normal');
      doc.text('NIP. 197905242007012010', col1X, y + 6);

      doc.line(col2X, y, col2X + 60, y);
      doc.text('NIP', col2X, y + 6);

      // Save PDF
      const fileName = `Surat_Peringatan_${spNumber}_${data.nis}_${data.namaSiswa.replace(/\s+/g, '_')}.pdf`;
      doc.save(fileName);
      setShowDownloadSuccess(true);
    } catch (err) {
      console.error('PDF generation error:', err);
      alert('Gagal membuat PDF. Silakan coba lagi.');
    } finally {
      setGenerating(false);
    }

};

const handleCloseSuccessPopup = () => {
setShowDownloadSuccess(false);
onClose();
};

if (!isOpen || !data) return null;

const spNumber = getSPNumber(data.hukuman);

return (
<AnimatePresence>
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
          backgroundColor: 'rgba(3, 91, 113, 0.3)',
          backdropFilter: 'blur(4px)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          zIndex: 1000,
          padding: '20px'
        }}
onClick={onClose} >
<motion.div
initial={{ scale: 0.9, opacity: 0, y: 20 }}
animate={{ scale: 1, opacity: 1, y: 0 }}
exit={{ scale: 0.9, opacity: 0, y: 20 }}
transition={{ type: 'spring', damping: 25, stiffness: 300 }}
style={{
            background: colors.white,
            borderRadius: '24px',
            width: '100%',
            maxWidth: '650px',
            overflow: 'hidden',
            boxShadow: '0 25px 50px -12px rgba(0, 0, 0, 0.25)'
          }}
onClick={(e) => e.stopPropagation()} >
{/_ Header _/}
<div style={{
            background: `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`,
            padding: '24px 32px',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center'
          }}>
<div>
<h2 style={{ color: colors.white, fontSize: '20px', fontWeight: '700', margin: 0 }}>
Template Surat Peringatan
</h2>
<p style={{ color: 'rgba(255,255,255,0.8)', fontSize: '14px', margin: '4px 0 0' }}>
{data.namaSiswa} - {data.nis}
</p>
</div>
<motion.button
whileHover={{ scale: 1.1 }}
whileTap={{ scale: 0.9 }}
onClick={onClose}
style={{
                background: 'rgba(255,255,255,0.2)',
                border: 'none',
                borderRadius: '12px',
                padding: '10px',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center'
              }} >
<X size={20} color="white" />
</motion.button>
</div>

          {/* Content */}
          <div style={{ padding: '28px 32px' }}>
            {loading ? (
              <div style={{ textAlign: 'center', padding: '40px' }}>
                <Loader2 size={36} color={colors.secondary} style={{ animation: 'spin 1s linear infinite' }} />
                <p style={{ color: colors.gray500, marginTop: '12px' }}>Memuat data...</p>
                <style>{`@keyframes spin { from { transform: rotate(0deg); } to { transform: rotate(360deg); } }`}</style>
              </div>
            ) : (
              <>
                {/* SP Type Badge */}
                <div style={{ textAlign: 'center', marginBottom: '24px' }}>
                  <span style={{
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: '8px',
                    padding: '10px 24px',
                    borderRadius: '20px',
                    fontSize: '15px',
                    fontWeight: '700',
                    background: spNumber >= 3
                      ? 'linear-gradient(135deg, #ef4444, #f87171)'
                      : spNumber >= 2
                      ? 'linear-gradient(135deg, #f59e0b, #fbbf24)'
                      : 'linear-gradient(135deg, #3b82f6, #60a5fa)',
                    color: 'white',
                    boxShadow: '0 4px 12px rgba(0,0,0,0.15)'
                  }}>
                    <FileText size={18} />
                    {spNumber > 0 ? `Surat Peringatan ke-${spNumber}` : 'Peringatan Lisan'}
                  </span>
                </div>

                {/* Info Grid */}
                <div style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1fr',
                  gap: '12px',
                  marginBottom: '20px'
                }}>
                  {[
                    { label: 'Nama Siswa', value: data.namaSiswa },
                    { label: 'NIS', value: data.nis },
                    { label: 'Jurusan', value: data.jurusan },
                    { label: 'Total Skor', value: data.totalSkor },
                    { label: 'Sanksi', value: data.hukuman, capitalize: true },
                    { label: 'Guru BK', value: guruBkName },
                  ].map((item, idx) => (
                    <div key={idx} style={{
                      padding: '12px 16px',
                      background: colors.gray50,
                      borderRadius: '10px',
                      border: `1px solid ${colors.gray200}`
                    }}>
                      <p style={{ fontSize: '11px', color: colors.gray500, margin: '0 0 4px', fontWeight: '600', textTransform: 'uppercase', letterSpacing: '0.5px' }}>{item.label}</p>
                      <p style={{ fontSize: '14px', color: colors.primary, margin: 0, fontWeight: '600', textTransform: item.capitalize ? 'capitalize' : 'none' }}>{item.value}</p>
                    </div>
                  ))}
                </div>

                {/* Orang Tua Info */}
                {orangTuaData && (
                  <div style={{
                    padding: '14px 16px',
                    background: 'linear-gradient(135deg, rgba(0,191,202,0.05), rgba(3,91,113,0.05))',
                    borderRadius: '10px',
                    border: `1px solid rgba(0,191,202,0.2)`,
                    marginBottom: '20px'
                  }}>
                    <p style={{ fontSize: '11px', color: colors.gray500, margin: '0 0 6px', fontWeight: '600', textTransform: 'uppercase' }}>Data Orang Tua/Wali</p>
                    <p style={{ fontSize: '14px', color: colors.primary, margin: 0, fontWeight: '600' }}>
                      {orangTuaData.nama_ayah || orangTuaData.nama_ibu || '-'} — {orangTuaData.telepon || '-'}
                    </p>
                  </div>
                )}

                {/* Pelanggaran Summary */}
                <div style={{
                  padding: '14px 16px',
                  background: colors.gray50,
                  borderRadius: '10px',
                  border: `1px solid ${colors.gray200}`,
                  marginBottom: '24px',
                  maxHeight: '150px',
                  overflowY: 'auto'
                }}>
                  <p style={{ fontSize: '11px', color: colors.gray500, margin: '0 0 8px', fontWeight: '600', textTransform: 'uppercase' }}>Daftar Pelanggaran ({data.pelanggaranList.length})</p>
                  {data.pelanggaranList.map((p, idx) => (
                    <div key={idx} style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      padding: '6px 0',
                      borderBottom: idx < data.pelanggaranList.length - 1 ? `1px solid ${colors.gray200}` : 'none',
                      fontSize: '13px'
                    }}>
                      <span style={{ color: colors.gray700 }}>{idx + 1}. {p.jenisPelanggaran}</span>
                      <span style={{ color: colors.primary, fontWeight: '600', whiteSpace: 'nowrap' }}>{p.point} × {p.jumlahPelanggaran} = {p.totalSkor}</span>
                    </div>
                  ))}
                </div>

                {/* Generate Button */}
                <motion.button
                  whileHover={{ scale: 1.02, y: -2 }}
                  whileTap={{ scale: 0.98 }}
                  onClick={generateSuratPeringatanPDF}
                  disabled={generating || spNumber === 0}
                  style={{
                    width: '100%',
                    padding: '16px',
                    background: generating || spNumber === 0
                      ? colors.gray300
                      : `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`,
                    color: colors.white,
                    border: 'none',
                    borderRadius: '14px',
                    fontSize: '16px',
                    fontWeight: '700',
                    cursor: generating || spNumber === 0 ? 'not-allowed' : 'pointer',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '10px',
                    boxShadow: generating || spNumber === 0 ? 'none' : '0 6px 20px rgba(3, 91, 113, 0.3)',
                    transition: 'all 0.3s ease'
                  }}
                >
                  {generating ? (
                    <>
                      <Loader2 size={20} style={{ animation: 'spin 1s linear infinite' }} />
                      Membuat PDF...
                    </>
                  ) : spNumber === 0 ? (
                    <>
                      <FileText size={20} />
                      Hanya Peringatan Lisan (Tidak Ada SP)
                    </>
                  ) : (
                    <>
                      <Download size={20} />
                      Download Surat Peringatan ke-{spNumber} (PDF)
                    </>
                  )}
                </motion.button>
              </>
            )}
          </div>
        </motion.div>
      </motion.div>

      {showDownloadSuccess && (
        <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} style={{ position: 'fixed', top: 0, left: 0, right: 0, bottom: 0, backgroundColor: 'rgba(3, 91, 113, 0.3)', backdropFilter: 'blur(2px)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 1100, padding: '20px' }} onClick={handleCloseSuccessPopup}>
          <motion.div initial={{ scale: 0.5, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} exit={{ scale: 0.5, opacity: 0 }} transition={{ type: 'spring', stiffness: 300, damping: 20 }} style={{ background: 'linear-gradient(135deg, #e7f3f5ff 0%, #ffffff 100%)', borderRadius: '32px', padding: '48px', textAlign: 'center', maxWidth: '400px', width: '100%', boxShadow: '0 20px 60px rgba(0, 0, 0, 0.15)' }} onClick={(e) => e.stopPropagation()}>
            <motion.div initial={{ scale: 0 }} animate={{ scale: 1, rotate: 360 }} transition={{ type: 'spring', stiffness: 200, damping: 15, delay: 0.2 }} style={{ width: '100px', height: '100px', borderRadius: '50%', background: 'linear-gradient(135deg, #3fba8c, #50c997)', display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 24px', boxShadow: '0 10px 40px rgba(63, 186, 140, 0.4)' }}><Check size={48} color="white" strokeWidth={3} /></motion.div>
            <h3 style={{ fontSize: '28px', fontWeight: '700', color: colors.primary, marginBottom: '12px' }}>Berhasil!</h3>
            <p style={{ fontSize: '16px', color: colors.gray500, marginBottom: '32px' }}>Surat peringatan berhasil disimpan</p>
            <motion.button whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.95 }} onClick={handleCloseSuccessPopup} style={{ padding: '14px 32px', background: `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`, color: colors.white, border: 'none', borderRadius: '12px', fontSize: '15px', fontWeight: '600', cursor: 'pointer', boxShadow: '0 4px 20px rgba(0, 191, 202, 0.3)' }}>OK</motion.button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>

);
};

export default TemplateSP;
