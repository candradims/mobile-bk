class ApiConfig {
  static String get baseUrl {
    return 'https://bkskandri.my.id';
  }

  static String fixUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    // If the database has old localhost paths, map them to production
    return url.replaceAll('http://localhost:3000', baseUrl);
  }
}
