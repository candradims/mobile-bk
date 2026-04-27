import * as XLSX from "xlsx";

export class SiswaParser {
  static async parseFile(file) {
    const fileExtension = file.name.split(".").pop().toLowerCase();

    if (fileExtension === "csv") {
      return await this.parseCSV(file);
    } else if (["xlsx", "xls"].includes(fileExtension)) {
      return await this.parseExcel(file);
    } else {
      throw new Error("Format file tidak didukung");
    }
  }

  static async parseExcel(file) {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();

      reader.onload = (e) => {
        try {
          const data = new Uint8Array(e.target.result);
          const workbook = XLSX.read(data, { type: "array" });
          const firstSheetName = workbook.SheetNames[0];
          const worksheet = workbook.Sheets[firstSheetName];
          const jsonData = XLSX.utils.sheet_to_json(worksheet);

          const mappedData = jsonData.map((row) => {
            const mappedRow = {};

            // Map kolom sesuai dengan struktur tabel siswa
            mappedRow.nis = row.nis || row.NIS || row.Nis || "";
            mappedRow.nama_siswa =
              row.nama_siswa ||
              row.nama ||
              row.Nama ||
              row.nama_lengkap ||
              row["Nama Siswa"] ||
              "";
            mappedRow.tempat_lahir =
              row.tempat_lahir ||
              row.tempatLahir ||
              row["Tempat Lahir"] ||
              row.tempat ||
              "";
            mappedRow.tanggal_lahir =
              row.tanggal_lahir ||
              row.tanggalLahir ||
              row["Tanggal Lahir"] ||
              row.tgl_lahir ||
              "";
            mappedRow.agama = row.agama || row.Agama || "";
            mappedRow.alamat = row.alamat || row.Alamat || row.address || "";
            mappedRow.telepon =
              row.telepon ||
              row.Telepon ||
              row.telp ||
              row.hp ||
              row.no_hp ||
              row["No. Telepon"] ||
              "";
            mappedRow.jurusan =
              row.jurusan || row.Jurusan || row.prodi || row.kelas || "";
            mappedRow.hobi = row.hobi || row.Hobi || null;
            mappedRow.cita_cita =
              row.cita_cita ||
              row.citaCita ||
              row["Cita-cita"] ||
              row.cita ||
              null;

            return mappedRow;
          });

          resolve(mappedData);
        } catch (error) {
          reject(new Error("Gagal memparsing file Excel: " + error.message));
        }
      };

      reader.onerror = () => reject(new Error("Gagal membaca file"));
      reader.readAsArrayBuffer(file);
    });
  }

  static async parseCSV(file) {
    return new Promise((resolve, reject) => {
      const results = [];
      const reader = new FileReader();

      reader.onload = (e) => {
        try {
          const csvText = e.target.result;
          const lines = csvText.split("\n");
          const headers = lines[0]
            .split(",")
            .map((h) => h.trim().toLowerCase());

          for (let i = 1; i < lines.length; i++) {
            if (lines[i].trim() === "") continue;

            const values = lines[i].split(",").map((v) => v.trim());
            const row = {};

            headers.forEach((header, index) => {
              // Map CSV headers to database columns
              switch (header) {
                case "nis":
                  row.nis = values[index] || "";
                  break;
                case "nama_siswa":
                case "nama":
                case "nama lengkap":
                case "nama siswa":
                  row.nama_siswa = values[index] || "";
                  break;
                case "tempat_lahir":
                case "tempat lahir":
                case "tempatlahir":
                  row.tempat_lahir = values[index] || "";
                  break;
                case "tanggal_lahir":
                case "tanggal lahir":
                case "tgl_lahir":
                case "tanggallahir":
                  row.tanggal_lahir = values[index] || "";
                  break;
                case "agama":
                  row.agama = values[index] || "";
                  break;
                case "alamat":
                case "address":
                  row.alamat = values[index] || "";
                  break;
                case "telepon":
                case "telp":
                case "hp":
                case "no_hp":
                case "no telepon":
                case "no. telepon":
                  row.telepon = values[index] || "";
                  break;
                case "jurusan":
                case "prodi":
                case "kelas":
                  row.jurusan = values[index] || "";
                  break;
                case "hobi":
                  row.hobi = values[index] || null;
                  break;
                case "cita_cita":
                case "cita-cita":
                case "citacita":
                case "cita":
                  row.cita_cita = values[index] || null;
                  break;
                default:
                  row[header] = values[index];
              }
            });

            results.push(row);
          }

          resolve(results);
        } catch (error) {
          reject(new Error("Gagal memparsing file CSV: " + error.message));
        }
      };

      reader.onerror = () => reject(new Error("Gagal membaca file"));
      reader.readAsText(file);
    });
  }

  static validateSiswaData(siswaData) {
    const errors = [];

    if (!siswaData.nis || siswaData.nis.trim() === "") {
      errors.push("NIS wajib diisi");
    }

    if (!siswaData.nama_siswa || siswaData.nama_siswa.trim() === "") {
      errors.push("Nama siswa wajib diisi");
    }

    if (!siswaData.tempat_lahir || siswaData.tempat_lahir.trim() === "") {
      errors.push("Tempat lahir wajib diisi");
    }

    if (!siswaData.tanggal_lahir || siswaData.tanggal_lahir.trim() === "") {
      errors.push("Tanggal lahir wajib diisi");
    } else if (!this.isValidDate(siswaData.tanggal_lahir)) {
      errors.push(
        "Format tanggal lahir tidak valid (gunakan format YYYY-MM-DD)"
      );
    }

    if (!siswaData.agama || siswaData.agama.trim() === "") {
      errors.push("Agama wajib diisi");
    }

    if (!siswaData.alamat || siswaData.alamat.trim() === "") {
      errors.push("Alamat wajib diisi");
    }

    if (!siswaData.telepon || siswaData.telepon.trim() === "") {
      errors.push("Telepon wajib diisi");
    }

    if (!siswaData.jurusan || siswaData.jurusan.trim() === "") {
      errors.push("Jurusan wajib diisi");
    }

    return errors;
  }

  static isValidDate(dateString) {
    // Check format YYYY-MM-DD
    const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
    if (!dateRegex.test(dateString)) {
      // Try to parse other formats like DD-MM-YYYY or DD/MM/YYYY
      const altFormats = [/^\d{2}-\d{2}-\d{4}$/, /^\d{2}\/\d{2}\/\d{4}$/];

      for (const format of altFormats) {
        if (format.test(dateString)) {
          return true;
        }
      }
      return false;
    }

    const date = new Date(dateString);
    return date instanceof Date && !isNaN(date);
  }

  static formatDateToISO(dateString) {
    // Convert various date formats to YYYY-MM-DD
    if (!dateString) return null;

    // Already in YYYY-MM-DD format
    if (/^\d{4}-\d{2}-\d{2}$/.test(dateString)) {
      return dateString;
    }

    // DD-MM-YYYY format
    if (/^\d{2}-\d{2}-\d{4}$/.test(dateString)) {
      const [day, month, year] = dateString.split("-");
      return `${year}-${month}-${day}`;
    }

    // DD/MM/YYYY format
    if (/^\d{2}\/\d{2}\/\d{4}$/.test(dateString)) {
      const [day, month, year] = dateString.split("/");
      return `${year}-${month}-${day}`;
    }

    return dateString;
  }
}
