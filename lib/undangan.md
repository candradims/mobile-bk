import React, { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { X, Download, Loader2, Mail, Check } from 'lucide-react';
import jsPDF from 'jspdf';
import logoKop from '../../../assets/kop_logo.jpg';

const TemplateUndangan = ({ isOpen, onClose, data }) => {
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
const nipGuruBK = userData.nip || '.............................';

const generateSuratUndanganPDF = async () => {
if (!data) return;
setGenerating(true);

    try {
      const doc = new jsPDF('p', 'mm', 'a4');
      const pageWidth = doc.internal.pageSize.width;
      const margin = 20;
      let y = 15;

      // Draw Kop Surat Header
      const img = new Image();
      img.src = logoKop;

      await new Promise((resolve) => {
        img.onload = resolve;
        img.onerror = resolve; // Continue even if image fails
      });

      // Add logo on the left
      doc.addImage(img, 'JPEG', 18, 12, 22, 28);

      // Add Text centered
      const centerX = (pageWidth / 2) + 6;

      doc.setFont('times', 'normal');
      doc.setFontSize(13);
      doc.text('PEMERINTAH PROVINSI JAWA TIMUR', centerX, y, { align: 'center' });

      y += 5;
      doc.setFontSize(13);
      doc.text('DINAS PENDIDIKAN', centerX, y, { align: 'center' });

      y += 6;
      doc.setFont('times', 'bold');
      doc.setFontSize(14);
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

      y += 8;

      // Nomor dan Tanggal
      doc.setFont('times', 'normal');
      doc.setFontSize(12);

      const nomorText = 'Nomor : .............................';
      const halText =   'Hal   : UNDANGAN WALI PESERTA DIDIK';

      const now = new Date();
      const bulanIndonesia = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
      const tanggalStr = `Gresik, ....................... ${now.getFullYear()}`; // Kosong karena hari/tanggal dikosongkan

      doc.text(nomorText, margin, y);
      doc.text(tanggalStr, pageWidth - margin - doc.getTextWidth(tanggalStr), y);

      y += 6;
      const halX = margin;
      doc.text('Hal', halX, y); doc.text(': ', halX + 15, y);
      doc.setFont('times', 'bold');
      doc.text('UNDANGAN WALI PESERTA DIDIK', halX + 18, y);

      // Undangan kepada
      y += 15;
      doc.setFont('times', 'normal');
      doc.text('Yth.', margin, y);
      doc.text(': Bapak / Ibu Wali Peserta Didik', margin + 15, y);
      y += 6;
      doc.setFont('times', 'bold');
      doc.text((data.namaSiswa || '-').toUpperCase(), margin + 18, y);
      y += 6;
      doc.setFont('times', 'normal');
      doc.text('Di tempat', margin + 18, y);

      // Isi Surat
      y += 12;
      doc.text('Dengan hormat,', margin, y);
      y += 8;

      const text1 = 'Dengan ini kami mengharap kehadiran Bapak / Ibu untuk memenuhi undangan kami di SMKN 1 Driyorejo - Gresik pada:';
      const splitText1 = doc.splitTextToSize(text1, pageWidth - margin * 2);
      splitText1.forEach(line => {
        doc.text(line, margin, y);
        y += 6;
      });

      // Poin-poin undangan
      const pointMargin = margin + 10;
      const colonX = pointMargin + 30;

      doc.text('hari / tanggal', pointMargin, y); doc.text(': ................................................................', colonX, y); y += 6;
      doc.text('pukul', pointMargin, y); doc.text(': ........................................................ WIB', colonX, y); y += 6;
      doc.text('tempat', pointMargin, y); doc.text(': Kantor BK SMKN 1 Driyorejo – Gresik', colonX, y); y += 6;
      doc.text('keperluan', pointMargin, y); doc.text(': Pembinaan peserta didik bersama orang tua', colonX, y); y += 10;

      doc.text('Untuk kepentingan Putra / Putri Bapak / Ibu yaitu:', margin, y); y += 6;

      doc.text('nama', pointMargin, y); doc.text(': ', colonX, y);
      doc.setFont('times', 'bold');
      doc.text((data.namaSiswa || '-').toUpperCase(), colonX + 3, y);
      doc.setFont('times', 'normal');
      y += 6;

      doc.text('kelas', pointMargin, y); doc.text(`: ${data.jurusan || '-'}`, colonX, y); y += 6;
      doc.text('NISN', pointMargin, y); doc.text(`: ${data.nis || '-'}`, colonX, y); y += 12;

      // Demikian
      const text2 = 'Demikian surat panggilan ini kami buat, atas perhatiannya diucapkan terima kasih.';
      const splitText2 = doc.splitTextToSize(text2, pageWidth - margin * 2);
      splitText2.forEach(line => {
        doc.text(line, margin, y);
        y += 6;
      });

      // Catatan
      y += 4;
      doc.text('Catatan:', margin + 10, y);
      doc.setFont('times', 'bold');
      doc.text('Demi kepentingan peserta didik mohon tidak diwakilkan', margin + 26, y);

      // Underline catatan
      doc.setDrawColor(0, 0, 0);
      doc.setLineWidth(0.3);
      const catatanW = doc.getTextWidth('Demi kepentingan peserta didik mohon tidak diwakilkan');
      doc.line(margin + 26, y + 1.5, margin + 26 + catatanW, y + 1.5);

      y += 20;

      // Signatures
      doc.setFont('times', 'normal');
      const leftSigCenter = margin + 30;
      const rightSigCenter = pageWidth - margin - 30;

      doc.text('Guru BK', leftSigCenter, y, { align: 'center' });
      doc.text('Wali Kelas', rightSigCenter, y, { align: 'center' });

      y += 28;

      // Names
      doc.setFont('times', 'bold');
      doc.text(guruBkName, leftSigCenter, y, { align: 'center' });
      // Underline name
      const namaW = doc.getTextWidth(guruBkName);
      doc.line(leftSigCenter - namaW/2, y+1, leftSigCenter + namaW/2, y+1);

      doc.setFont('times', 'normal');
      doc.text(`NIP ${nipGuruBK}`, leftSigCenter, y + 6, { align: 'center' });


      doc.setFont('times', 'bold');
      const waliKelasName = '...........................................';
      doc.text(waliKelasName, rightSigCenter, y, { align: 'center' });
      // doc.line(rightSigCenter - doc.getTextWidth(waliKelasName)/2, y+1, rightSigCenter + doc.getTextWidth(waliKelasName)/2, y+1);

      doc.setFont('times', 'normal');
      doc.text('NIP .......................................', rightSigCenter, y + 6, { align: 'center' });

      // Save PDF
      const fileName = `Surat_Undangan_${data.nis}_${data.namaSiswa.replace(/\s+/g, '_')}.pdf`;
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
Template Surat Undangan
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
              </div>
            ) : (
              <>
                {/* Info Card */}
                <div style={{ textAlign: 'center', marginBottom: '24px' }}>
                  <span style={{
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: '8px',
                    padding: '10px 24px',
                    borderRadius: '20px',
                    fontSize: '15px',
                    fontWeight: '700',
                    background: 'linear-gradient(135deg, #10b981, #34d399)',
                    color: 'white',
                    boxShadow: '0 4px 12px rgba(0,0,0,0.15)'
                  }}>
                    <Mail size={18} />
                    Undangan Wali Peserta Didik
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
                    { label: 'NIS / NISN', value: data.nis },
                    { label: 'Kelas / Jurusan', value: data.jurusan },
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

                <div style={{
                  padding: '14px 16px',
                  background: 'linear-gradient(135deg, rgba(239, 68, 68, 0.05), rgba(248, 113, 113, 0.05))',
                  borderRadius: '10px',
                  border: `1px solid rgba(239, 68, 68, 0.2)`,
                  marginBottom: '24px'
                }}>
                  <p style={{ fontSize: '12px', color: '#dc2626', margin: '0 0 4px', fontWeight: '600' }}>Catatan:</p>
                  <p style={{ fontSize: '13px', color: '#b91c1c', margin: 0 }}>
                    Kolom Tanggal, Waktu (Pukul), dan Nama/NIP Wali Kelas perlu diisi manual setelah dokumen dicetak.
                  </p>
                </div>

                {/* Generate Button */}
                <motion.button
                  whileHover={{ scale: 1.02, y: -2 }}
                  whileTap={{ scale: 0.98 }}
                  onClick={generateSuratUndanganPDF}
                  disabled={generating}
                  style={{
                    width: '100%',
                    padding: '16px',
                    background: generating
                      ? colors.gray300
                      : `linear-gradient(135deg, ${colors.primary}, ${colors.accent1})`,
                    color: colors.white,
                    border: 'none',
                    borderRadius: '14px',
                    fontSize: '16px',
                    fontWeight: '700',
                    cursor: generating ? 'not-allowed' : 'pointer',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '10px',
                    boxShadow: generating ? 'none' : '0 6px 20px rgba(3, 91, 113, 0.3)',
                    transition: 'all 0.3s ease'
                  }}
                >
                  {generating ? (
                    <>
                      <Loader2 size={20} style={{ animation: 'spin 1s linear infinite' }} />
                      Membuat PDF...
                    </>
                  ) : (
                    <>
                      <Download size={20} />
                      Download Template Undangan (PDF)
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
            <p style={{ fontSize: '16px', color: colors.gray500, marginBottom: '32px' }}>Surat Undangan berhasil disimpan</p>
            <motion.button whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.95 }} onClick={handleCloseSuccessPopup} style={{ padding: '14px 32px', background: `linear-gradient(135deg, ${colors.secondary}, ${colors.tertiary})`, color: colors.white, border: 'none', borderRadius: '12px', fontSize: '15px', fontWeight: '600', cursor: 'pointer', boxShadow: '0 4px 20px rgba(0, 191, 202, 0.3)' }}>OK</motion.button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>

);
};

export default TemplateUndangan;
