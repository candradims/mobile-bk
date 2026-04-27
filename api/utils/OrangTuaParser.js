import * as XLSX from "xlsx";

export class OrangTuaParser {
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

            // Map kolom sesuai dengan struktur tabel orang_tua
            mappedRow.nis = row.nis || row.NIS || row.Nis || "";
            mappedRow.nama_ayah =
              row.nama_ayah ||
              row.namaAyah ||
              row["Nama Ayah"] ||
              row.ayah ||
              row.Ayah ||
              "";
            mappedRow.tempat_lahir_ayah =
              row.tempat_lahir_ayah ||
              row.tempatLahirAyah ||
              row["Tempat Lahir Ayah"] ||
              "";
            mappedRow.tanggal_lahir_ayah =
              row.tanggal_lahir_ayah ||
              row.tanggalLahirAyah ||
              row["Tanggal Lahir Ayah"] ||
              row.tgl_lahir_ayah ||
              "";
            mappedRow.nama_ibu =
              row.nama_ibu ||
              row.namaIbu ||
              row["Nama Ibu"] ||
              row.ibu ||
              row.Ibu ||
              "";
            mappedRow.tempat_lahir_ibu =
              row.tempat_lahir_ibu ||
              row.tempatLahirIbu ||
              row["Tempat Lahir Ibu"] ||
              "";
            mappedRow.tanggal_lahir_ibu =
              row.tanggal_lahir_ibu ||
              row.tanggalLahirIbu ||
              row["Tanggal Lahir Ibu"] ||
              row.tgl_lahir_ibu ||
              "";
            mappedRow.alamat = row.alamat || row.Alamat || row.address || "";
            mappedRow.telepon =
              row.telepon ||
              row.Telepon ||
              row.telp ||
              row.hp ||
              row.no_hp ||
              row["No. Telepon"] ||
              "";
            mappedRow.status =
              row.status ||
              row.Status ||
              row.status_pernikahan ||
              row["Status Pernikahan"] ||
              "Kawin";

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
                case "nama_ayah":
                case "nama ayah":
                case "namaayah":
                case "ayah":
                  row.nama_ayah = values[index] || "";
                  break;
                case "tempat_lahir_ayah":
                case "tempat lahir ayah":
                case "tempatlahirayah":
                  row.tempat_lahir_ayah = values[index] || "";
                  break;
                case "tanggal_lahir_ayah":
                case "tanggal lahir ayah":
                case "tgl_lahir_ayah":
                case "tanggallahirayah":
                  row.tanggal_lahir_ayah = values[index] || "";
                  break;
                case "nama_ibu":
                case "nama ibu":
                case "namaibu":
                case "ibu":
                  row.nama_ibu = values[index] || "";
                  break;
                case "tempat_lahir_ibu":
                case "tempat lahir ibu":
                case "tempatlahiribu":
                  row.tempat_lahir_ibu = values[index] || "";
                  break;
                case "tanggal_lahir_ibu":
                case "tanggal lahir ibu":
                case "tgl_lahir_ibu":
                case "tanggallahiribu":
                  row.tanggal_lahir_ibu = values[index] || "";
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
                case "status":
                case "status_pernikahan":
                case "status pernikahan":
                  row.status = values[index] || "Kawin";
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

  static validateOrangTuaData(orangTuaData) {
    const errors = [];

    if (!orangTuaData.nis || orangTuaData.nis.trim() === "") {
      errors.push("NIS siswa wajib diisi");
    }

    if (!orangTuaData.nama_ayah || orangTuaData.nama_ayah.trim() === "") {
      errors.push("Nama ayah wajib diisi");
    }

    if (!orangTuaData.nama_ibu || orangTuaData.nama_ibu.trim() === "") {
      errors.push("Nama ibu wajib diisi");
    }

    if (!orangTuaData.alamat || orangTuaData.alamat.trim() === "") {
      errors.push("Alamat wajib diisi");
    }

    if (!orangTuaData.telepon || orangTuaData.telepon.trim() === "") {
      errors.push("Telepon wajib diisi");
    }

    if (!orangTuaData.status || orangTuaData.status.trim() === "") {
      errors.push("Status wajib diisi");
    } else if (!["Kawin", "Cerai"].includes(orangTuaData.status)) {
      errors.push("Status harus 'Kawin' atau 'Cerai'");
    }

    // Validasi tanggal jika ada
    if (
      orangTuaData.tanggal_lahir_ayah &&
      orangTuaData.tanggal_lahir_ayah.trim() !== "" &&
      !this.isValidDate(orangTuaData.tanggal_lahir_ayah)
    ) {
      errors.push(
        "Format tanggal lahir ayah tidak valid (gunakan format YYYY-MM-DD)"
      );
    }

    if (
      orangTuaData.tanggal_lahir_ibu &&
      orangTuaData.tanggal_lahir_ibu.trim() !== "" &&
      !this.isValidDate(orangTuaData.tanggal_lahir_ibu)
    ) {
      errors.push(
        "Format tanggal lahir ibu tidak valid (gunakan format YYYY-MM-DD)"
      );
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
