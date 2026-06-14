-- Tabel Pengguna
CREATE TABLE pengguna (
id_pengguna BIGSERIAL PRIMARY KEY,
nama VARCHAR(100) NOT NULL,
email VARCHAR(100) UNIQUE NOT NULL,
password VARCHAR(255) NOT NULL,
role VARCHAR(20) NOT NULL CHECK (role IN ('Guru BK', 'Siswa', 'Orang Tua')),
tanggal_daftar DATE NOT NULL DEFAULT CURRENT_DATE,
is_active BOOLEAN DEFAULT TRUE,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_pengguna_email ON pengguna(email);
CREATE INDEX idx_pengguna_role ON pengguna(role);

-- Tabel Siswa
CREATE TABLE siswa (
id_siswa BIGSERIAL PRIMARY KEY,
nis VARCHAR(20) UNIQUE NOT NULL,
nama_siswa VARCHAR(100) NOT NULL,
tempat_lahir VARCHAR(100) NOT NULL,
tanggal_lahir DATE NOT NULL,
agama VARCHAR(20) NOT NULL,
alamat TEXT NOT NULL,
telepon VARCHAR(20) NOT NULL,
jurusan VARCHAR(20) NOT NULL,
hobi VARCHAR(255),
cita_cita VARCHAR(255),
pengguna_id BIGINT REFERENCES pengguna(id_pengguna) ON DELETE SET NULL,
is_active BOOLEAN DEFAULT TRUE,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_siswa_nis ON siswa(nis);
CREATE INDEX idx_siswa_nama ON siswa(nama_siswa);
CREATE INDEX idx_siswa_jurusan ON siswa(jurusan);

-- Tabel Orang Tua
CREATE TABLE orang_tua (
id_orangtua BIGSERIAL PRIMARY KEY,
siswa_id BIGINT NOT NULL REFERENCES siswa(id_siswa) ON DELETE CASCADE,
nama_ayah VARCHAR(100) NOT NULL,
tempat_lahir_ayah VARCHAR(100),
tanggal_lahir_ayah DATE,
nama_ibu VARCHAR(100) NOT NULL,
tempat_lahir_ibu VARCHAR(100),
tanggal_lahir_ibu DATE,
alamat TEXT NOT NULL,
telepon VARCHAR(20) NOT NULL,
status VARCHAR(20) NOT NULL CHECK (status IN ('Kawin', 'Cerai')),
pengguna_id BIGINT REFERENCES pengguna(id_pengguna) ON DELETE SET NULL,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
UNIQUE(siswa_id)
);

CREATE INDEX idx_orang_tua_siswa_id ON orang_tua(siswa_id);

-- Tabel Pelanggaran
CREATE TABLE pelanggaran (
id_pelanggaran BIGSERIAL PRIMARY KEY,
tanggal DATE NOT NULL DEFAULT CURRENT_DATE,
kode_pelanggaran VARCHAR(20) UNIQUE NOT NULL,
jenis_pelanggaran VARCHAR(50) NOT NULL,
point INTEGER NOT NULL CHECK (point > 0),
hukuman VARCHAR(255) NOT NULL,
is_active BOOLEAN DEFAULT TRUE,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_pelanggaran_kode ON pelanggaran(kode_pelanggaran);
CREATE INDEX idx_pelanggaran_jenis ON pelanggaran(jenis_pelanggaran);

-- Tabel Daftar Pelanggaran
CREATE TABLE daftar_pelanggaran (
id_daftar_pelanggaran BIGSERIAL PRIMARY KEY,
siswa_id BIGINT NOT NULL REFERENCES siswa(id_siswa) ON DELETE CASCADE,
pelanggaran_id BIGINT NOT NULL REFERENCES pelanggaran(id_pelanggaran) ON DELETE RESTRICT,
tanggal DATE NOT NULL DEFAULT CURRENT_DATE,
jumlah_pelanggaran INTEGER NOT NULL DEFAULT 1 CHECK (jumlah_pelanggaran > 0),
total_skor INTEGER NOT NULL,
hukuman_diberikan VARCHAR(255),
keterangan TEXT,
status VARCHAR(20) DEFAULT 'Aktif' CHECK (status IN ('Aktif', 'Selesai')),
created_by BIGINT REFERENCES pengguna(id_pengguna) ON DELETE SET NULL,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_daftar_pelanggaran_siswa ON daftar_pelanggaran(siswa_id);
CREATE INDEX idx_daftar_pelanggaran_tanggal ON daftar_pelanggaran(tanggal);
CREATE INDEX idx_daftar_pelanggaran_status ON daftar_pelanggaran(status);

-- Tabel Bimbingan
CREATE TABLE bimbingan (
id_bimbingan BIGSERIAL PRIMARY KEY,
siswa_id BIGINT NOT NULL REFERENCES siswa(id_siswa) ON DELETE CASCADE,
tanggal DATE NOT NULL DEFAULT CURRENT_DATE,
nama_konselor VARCHAR(100) NOT NULL,
konselor_id BIGINT REFERENCES pengguna(id_pengguna) ON DELETE SET NULL,
jenis VARCHAR(50) NOT NULL,
isi TEXT NOT NULL,
tindakan TEXT NOT NULL,
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_bimbingan_siswa ON bimbingan(siswa_id);
CREATE INDEX idx_bimbingan_konselor ON bimbingan(konselor_id);
CREATE INDEX idx_bimbingan_tanggal ON bimbingan(tanggal);
CREATE INDEX idx_bimbingan_jenis ON bimbingan(jenis);

-- Tabel Web Chat
CREATE TABLE web_chat (
id_chat BIGSERIAL PRIMARY KEY,
pengirim_id BIGINT NOT NULL REFERENCES pengguna(id_pengguna) ON DELETE CASCADE,
penerima_id BIGINT NOT NULL REFERENCES pengguna(id_pengguna) ON DELETE CASCADE,
pesan TEXT NOT NULL,
is_read BOOLEAN DEFAULT FALSE,
read_at TIMESTAMP WITH TIME ZONE,
attachment_url TEXT,
attachment_type VARCHAR(50),
created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_chat_pengirim ON web_chat(pengirim_id);
CREATE INDEX idx_chat_penerima ON web_chat(penerima_id);
CREATE INDEX idx_chat_created ON web_chat(created_at);

-- ============================================
-- MIGRATION: Tambah kolom surat_peringatan
-- ============================================
-- Kolom untuk menyimpan URL/path file PDF surat peringatan yang diupload admin
ALTER TABLE daftar_pelanggaran
ADD COLUMN surat_peringatan TEXT;

-- ============================================
-- MIGRATION: Tambah kolom profile pada pengguna
-- ============================================
-- Kolom untuk menyimpan URL/path file foto profil pengguna (format JPG/JPEG)
ALTER TABLE pengguna
ADD COLUMN profile TEXT;

-- ============================================
-- MIGRATION: Tambah kolom media pada web_chat
-- ============================================

-- Kolom untuk menyimpan tipe/jenis file media
-- Nilai yang diizinkan: 'image/jpeg', 'image/jpg', 'application/pdf'
ALTER TABLE web_chat
ADD COLUMN media_type VARCHAR(50);

-- Kolom untuk menyimpan nama file asli yang diupload (untuk display)
ALTER TABLE web_chat
ADD COLUMN media_name VARCHAR(255);

-- Kolom untuk menyimpan nama file di server (untuk akses file)
ALTER TABLE web_chat
ADD COLUMN media_server_name VARCHAR(255);

-- ============================================
-- MIGRATION: Hapus kolom attachment lama pada web_chat
-- ============================================
-- Kolom attachment_url dan attachment_type sudah digantikan oleh
-- media_type, media_name, dan media_server_name

ALTER TABLE web_chat
DROP COLUMN IF EXISTS attachment_url;

ALTER TABLE web_chat
DROP COLUMN IF EXISTS attachment_type;

-- Kolom untuk menyimpan URL/path file PDF surat undangan yang diupload admin
ALTER TABLE daftar_pelanggaran
ADD COLUMN surat_undangan TEXT;

-- ============================================
-- MIGRATION: Tambah kolom notifikasi_last_read pada pengguna
-- ============================================
-- Kolom untuk menyimpan timestamp terakhir kali user membuka menu notifikasi
-- Digunakan untuk menghitung badge unread notifikasi
ALTER TABLE pengguna
ADD COLUMN notifikasi_last_read TIMESTAMP WITH TIME ZONE DEFAULT NOW();


-- ============================================
-- MIGRATION: Tambah tabel log_aktivitas
-- ============================================
CREATE TABLE log_aktivitas (
  id_log BIGSERIAL PRIMARY KEY,
  pengguna_id BIGINT NOT NULL REFERENCES pengguna(id_pengguna) ON DELETE CASCADE,
  jenis_aktivitas VARCHAR(50) NOT NULL,
  modul VARCHAR(50),
  keterangan TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_log_pengguna ON log_aktivitas(pengguna_id);
CREATE INDEX idx_log_created ON log_aktivitas(created_at);
