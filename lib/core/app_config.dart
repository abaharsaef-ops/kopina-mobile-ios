
class AppConfig {
  AppConfig._();

  static const String appName = 'KOPINA Mobile';
  static const String appVersion = '1.0.0';

  // Mode simulasi selama pengembangan.
  static const bool mockMode = false;

  // Endpoint produksi belum diaktifkan.
  static const String apiBaseUrl = 'https://script.google.com/macros/s/AKfycbzCRNspw4uxpzMw1K-U2yNVy1RA8iywh8en-vwaoGVyrSMm8qqC1DxXK9L24pRD18u-Gw/exec';

  static const String apiVersion = '1';

  static const int connectionTimeoutSeconds = 15;
  static const int cacheSeconds = 120;
  static const int pageSize = 20;
  static const double simpananPokok = 500000;
  static const double simpananWajibMin = 50000;

  static const bool enableBiometric = false;
}

