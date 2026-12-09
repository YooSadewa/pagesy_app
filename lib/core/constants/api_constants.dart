class ApiConstants {
  /// Mode offline/mock data: jika true, aplikasi tidak akan memanggil API/GraphQL server
  /// dan akan menggunakan data lokal (mock data) sehingga UI bisa diuji tanpa backend.
  static const bool useMockApi = true;

  // Emulator Android: 10.0.2.2 = localhost laptop.
  // HP fisik: ganti dengan IP laptop, mis. http://192.168.1.10:8000/api
  // Bisa dioverride: flutter run --dart-define=BASE_URL=https://api.example.com/api
  static const baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  // Simulator iOS/desktop: 127.0.0.1. Emulator Android: --dart-define=GRAPHQL_URL=http://10.0.2.2:8000/pagesy
  static const graphqlUrl = String.fromEnvironment(
    'GRAPHQL_URL',
    defaultValue: 'http://127.0.0.1:8000/pagesy',
  );

  // Sementara sebelum fitur login: --dart-define=DEV_TOKEN=<sanctum token>
  static const devToken = String.fromEnvironment('DEV_TOKEN');

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 15);
}
