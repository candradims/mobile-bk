import * as XLSX from "xlsx";

export class PenggunaParser {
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

            // Map kolom sesuai dengan struktur tabel pengguna
            mappedRow.nama =
              row.nama || row.name || row.Nama || row.nama_user || "";
            mappedRow.email = row.email || row.Email || row.email_user || "";
            mappedRow.password =
              row.password || row.kata_sandi || row.Password || "default123";
            mappedRow.role = row.role || row.Role || row.role_user || "";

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
                case "nama":
                case "name":
                case "nama_user":
                  row.nama = values[index] || "";
                  break;
                case "email":
                case "email_user":
                  row.email = values[index] || "";
                  break;
                case "password":
                case "kata_sandi":
                  row.password = values[index] || "default123";
                  break;
                case "role":
                case "role_user":
                  row.role = values[index] || "";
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

  static validateUserData(userData) {
    const errors = [];

    if (!userData.nama || userData.nama.trim() === "") {
      errors.push("Nama wajib diisi");
    }

    if (!userData.email || userData.email.trim() === "") {
      errors.push("Email wajib diisi");
    } else if (!this.isValidEmail(userData.email)) {
      errors.push("Format email tidak valid");
    }

    if (!userData.role || userData.role.trim() === "") {
      errors.push("Role wajib diisi");
    } else if (!["Admin", "Siswa", "Orang Tua"].includes(userData.role)) {
      errors.push("Role harus Admin, Siswa, atau Orang Tua");
    }

    if (!userData.password || userData.password.trim() === "") {
      userData.password = "default123";
    }

    return errors;
  }

  static isValidEmail(email) {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return emailRegex.test(email);
  }
}
