import * as XLSX from "xlsx";

export class PelanggaranParser {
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

            // Map kolom sesuai dengan struktur tabel pelanggaran
            mappedRow.tanggal =
              row.tanggal || row.Tanggal || row.date || row.Date || "";
            mappedRow.kode_pelanggaran =
              row.kode_pelanggaran ||
              row.kode ||
              row.Kode ||
              row.kodePelanggaran ||
              row.KodePelanggaran ||
              "";
            mappedRow.jenis_pelanggaran =
              row.jenis_pelanggaran ||
              row.jenis ||
              row.Jenis ||
              row.jenisPelanggaran ||
              row.JenisPelanggaran ||
              "";
            mappedRow.point =
              row.point || row.Point || row.poin || row.Poin || 0;
            mappedRow.hukuman =
              row.hukuman || row.Hukuman || row.sanksi || row.Sanksi || "";

            // Konversi tanggal jika perlu
            if (mappedRow.tanggal) {
              mappedRow.tanggal = this.formatDate(mappedRow.tanggal);
            }

            // Pastikan point adalah number
            mappedRow.point = parseInt(mappedRow.point) || 0;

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
                case "tanggal":
                case "date":
                  row.tanggal = this.formatDate(values[index] || "");
                  break;
                case "kode_pelanggaran":
                case "kode":
                case "kodepelanggaran":
                  row.kode_pelanggaran = values[index] || "";
                  break;
                case "jenis_pelanggaran":
                case "jenis":
                case "jenispelanggaran":
                  row.jenis_pelanggaran = values[index] || "";
                  break;
                case "point":
                case "poin":
                  row.point = parseInt(values[index]) || 0;
                  break;
                case "hukuman":
                case "sanksi":
                  row.hukuman = values[index] || "";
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

  static formatDate(dateValue) {
    if (!dateValue) return "";

    // Jika sudah format YYYY-MM-DD
    if (/^\d{4}-\d{2}-\d{2}$/.test(dateValue)) {
      return dateValue;
    }

    // Jika format DD/MM/YYYY atau DD-MM-YYYY
    if (/^\d{2}[\/\-]\d{2}[\/\-]\d{4}$/.test(dateValue)) {
      const separator = dateValue.includes("/") ? "/" : "-";
      const [day, month, year] = dateValue.split(separator);
      return `${year}-${month.padStart(2, "0")}-${day.padStart(2, "0")}`;
    }

    // Jika Excel serial number (number)
    if (typeof dateValue === "number") {
      const excelDate = new Date((dateValue - 25569) * 86400 * 1000);
      const year = excelDate.getFullYear();
      const month = String(excelDate.getMonth() + 1).padStart(2, "0");
      const day = String(excelDate.getDate()).padStart(2, "0");
      return `${year}-${month}-${day}`;
    }

    // Default: coba parse sebagai Date
    try {
      const date = new Date(dateValue);
      if (!isNaN(date.getTime())) {
        const year = date.getFullYear();
        const month = String(date.getMonth() + 1).padStart(2, "0");
        const day = String(date.getDate()).padStart(2, "0");
        return `${year}-${month}-${day}`;
      }
    } catch (e) {
      // Ignore
    }

    return dateValue;
  }

  static validatePelanggaranData(pelanggaranData) {
    const errors = [];

    if (
      !pelanggaranData.kode_pelanggaran ||
      pelanggaranData.kode_pelanggaran.trim() === ""
    ) {
      errors.push("Kode pelanggaran wajib diisi");
    }

    if (
      !pelanggaranData.jenis_pelanggaran ||
      pelanggaranData.jenis_pelanggaran.trim() === ""
    ) {
      errors.push("Jenis pelanggaran wajib diisi");
    }

    if (!pelanggaranData.point || pelanggaranData.point <= 0) {
      errors.push("Point harus lebih dari 0");
    }

    if (!pelanggaranData.hukuman || pelanggaranData.hukuman.trim() === "") {
      errors.push("Hukuman wajib diisi");
    }

    // Set default tanggal jika kosong
    if (!pelanggaranData.tanggal || pelanggaranData.tanggal.trim() === "") {
      pelanggaranData.tanggal = new Date().toISOString().split("T")[0];
    }

    return errors;
  }
}
