import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/lupa_password_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/OrangTua/dashboard_orangtua_screen.dart';
import '../screens/OrangTua/histori_konseling_screen.dart';
import '../screens/OrangTua/histori_pelanggaran_screen.dart';
import '../screens/siswa/dashboard_siswa_screen.dart';
import '../screens/siswa/histori_konseling_siswa_screen.dart';
import '../screens/siswa/histori_pelanggaran_siswa_screen.dart';
import '../screens/siswa/webchat/webchat_screen.dart';
import '../screens/admin/dashboard_admin_screen.dart';
import '../screens/admin/DataPengguna/data_pengguna_screen.dart';
import '../screens/admin/DataSiswa/data_siswa_screen.dart';
import '../screens/admin/DataWaliKelas/data_walikelas_screen.dart';
import '../screens/admin/DataOrangTua/data_orangtua_screen.dart';
import '../screens/admin/DataPelanggaran/data_pelanggaran_screen.dart';
import '../screens/admin/DataBimbingan/data_bimbingan_screen.dart';
import '../screens/admin/LaporanBimbingan/laporan_bimbingan_screen.dart';
import '../screens/admin/DaftarPelanggaran/daftar_pelanggaran_screen.dart';
import '../screens/admin/LaporanPelanggaran/laporan_pelanggaran_screen.dart';
import '../screens/admin/LogAktivitas/log_aktivitas_screen.dart';
import '../screens/admin/webchat/webchat_screen.dart';
import '../screens/walikelas/dashboard_walikelas_screen.dart';
import '../screens/walikelas/laporan_bimbingan_screen.dart';
import '../screens/walikelas/laporan_pelanggaran_screen.dart';

import '../screens/splash_screen.dart';

class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String lupaPassword = '/lupa-password';

  // Dashboard routes
  static const String adminDashboard = '/admin/dashboard';
  static const String siswaDashboard = '/siswa/dashboard';
  static const String orangtuaDashboard = '/orangtua/dashboard';
  static const String walikelasDashboard = '/walikelas/dashboard';

  // Admin routes
  static const String dataPengguna = '/admin/data-pengguna';
  static const String dataSiswa = '/admin/data-siswa';
  static const String dataWaliKelas = '/admin/data-walikelas';
  static const String dataOrangtua = '/admin/data-orangtua';
  static const String dataPelanggaran = '/admin/data-pelanggaran';
  static const String dataBimbingan = '/admin/data-bimbingan';
  static const String laporanBimbingan = '/admin/laporan-bimbingan';
  static const String daftarPelanggaran = '/admin/daftar-pelanggaran';
  static const String laporanBk = '/admin/laporan-bk';
  static const String laporanPelanggaran = '/admin/laporan-pelanggaran';
  static const String adminLogAktivitas = '/admin/log-aktivitas';
  static const String adminWebchat = '/admin/webchat';

  // Siswa routes
  static const String siswaPelanggaran = '/siswa/pelanggaran';
  static const String siswaKonseling = '/siswa/konseling';
  static const String siswaWebchat = '/siswa/webchat';

  // Orang tua routes
  static const String orangtuaPelanggaran = '/orangtua/pelanggaran';
  static const String orangtuaKonseling = '/orangtua/konseling';

  // Walikelas routes
  static const String walikelasPelanggaran = '/walikelas/pelanggaran';
  static const String walikelasBimbingan = '/walikelas/bimbingan';

  // Profile
  static const String profile = '/profile';

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      splash: (context) => const SplashScreen(),
      login: (context) => const LoginScreen(),
      lupaPassword: (context) => const LupaPasswordScreen(),
      // Admin routes
      adminDashboard: (context) => const DashboardAdminScreen(),
      dataPengguna: (context) => const DataPenggunaScreen(),
      dataSiswa: (context) => const DataSiswaScreen(),
      dataWaliKelas: (context) => const DataWaliKelasScreen(),
      dataOrangtua: (context) => const DataOrangTuaScreen(),
      dataPelanggaran: (context) => const DataPelanggaranScreen(),
      dataBimbingan: (context) => const DataBimbinganScreen(),
      laporanBimbingan: (context) => const LaporanBimbinganScreen(),
      laporanBk: (context) => const LaporanBimbinganScreen(),
      daftarPelanggaran: (context) => const DaftarPelanggaranScreen(),
      laporanPelanggaran: (context) => const LaporanPelanggaranScreen(),
      adminLogAktivitas: (context) => const LogAktivitasScreen(),
      adminWebchat: (context) => const AdminWebchatScreen(),
      // Siswa routes
      siswaDashboard: (context) => const DashboardSiswaScreen(),
      siswaPelanggaran: (context) => const HistoriPelanggaranSiswaScreen(),
      siswaKonseling: (context) => const HistoriKonselingSiswaScreen(),
      siswaWebchat: (context) => const WebchatScreen(),
      // Orang Tua routes
      orangtuaDashboard: (context) => const DashboardOrangTuaScreen(),
      orangtuaPelanggaran: (context) => const HistoriPelanggaranScreen(),
      orangtuaKonseling: (context) => const HistoriKonselingScreen(),
      // Walikelas routes
      walikelasDashboard: (context) => const DashboardWalikelasScreen(),
      walikelasPelanggaran: (context) => const LaporanPelanggaranWalikelasScreen(),
      walikelasBimbingan: (context) => const LaporanBimbinganWalikelasScreen(),
      // Profile
      profile: (context) => const ProfileScreen(),
    };
  }

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case lupaPassword:
        return MaterialPageRoute(builder: (_) => const LupaPasswordScreen());
      case adminDashboard:
        return MaterialPageRoute(builder: (_) => const DashboardAdminScreen());
      case dataPengguna:
        return MaterialPageRoute(builder: (_) => const DataPenggunaScreen());
      case dataSiswa:
        return MaterialPageRoute(builder: (_) => const DataSiswaScreen());
      case dataWaliKelas:
        return MaterialPageRoute(builder: (_) => const DataWaliKelasScreen());
      case dataOrangtua:
        return MaterialPageRoute(builder: (_) => const DataOrangTuaScreen());
      case dataPelanggaran:
        return MaterialPageRoute(builder: (_) => const DataPelanggaranScreen());
      case dataBimbingan:
        return MaterialPageRoute(builder: (_) => const DataBimbinganScreen());
      case laporanBimbingan:
        return MaterialPageRoute(
          builder: (_) => const LaporanBimbinganScreen(),
        );
      case laporanBk:
        return MaterialPageRoute(
          builder: (_) => const LaporanBimbinganScreen(),
        );
      case daftarPelanggaran:
        return MaterialPageRoute(
          builder: (_) => const DaftarPelanggaranScreen(),
        );
      case laporanPelanggaran:
        return MaterialPageRoute(
          builder: (_) => const LaporanPelanggaranScreen(),
        );
      case adminLogAktivitas:
        return MaterialPageRoute(builder: (_) => const LogAktivitasScreen());
      case adminWebchat:
        return MaterialPageRoute(builder: (_) => const AdminWebchatScreen());
      case siswaDashboard:
        return MaterialPageRoute(builder: (_) => const DashboardSiswaScreen());
      case siswaPelanggaran:
        return MaterialPageRoute(
          builder: (_) => const HistoriPelanggaranSiswaScreen(),
        );
      case siswaKonseling:
        return MaterialPageRoute(
          builder: (_) => const HistoriKonselingSiswaScreen(),
        );
      case siswaWebchat:
        return MaterialPageRoute(builder: (_) => const WebchatScreen());
      case orangtuaDashboard:
        return MaterialPageRoute(
          builder: (_) => const DashboardOrangTuaScreen(),
        );
      case orangtuaPelanggaran:
        return MaterialPageRoute(
          builder: (_) => const HistoriPelanggaranScreen(),
        );
      case orangtuaKonseling:
        return MaterialPageRoute(
          builder: (_) => const HistoriKonselingScreen(),
        );
      case walikelasDashboard:
        return MaterialPageRoute(builder: (_) => const DashboardWalikelasScreen());
      case walikelasPelanggaran:
        return MaterialPageRoute(
          builder: (_) => const LaporanPelanggaranWalikelasScreen(),
        );
      case walikelasBimbingan:
        return MaterialPageRoute(
          builder: (_) => const LaporanBimbinganWalikelasScreen(),
        );
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      default:
        return null;
    }
  }
}
