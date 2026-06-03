class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.appUrl,
    required this.requestPhotosBucket,
    required this.assetFilesBucket,
  });

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String appUrl;
  final String requestPhotosBucket;
  final String assetFilesBucket;

  static AppConfig fromEnvironment() {
    const supabaseUrl = String.fromEnvironment("SUPABASE_URL");
    const supabaseAnonKey = String.fromEnvironment("SUPABASE_ANON_KEY");
    const appUrl = String.fromEnvironment(
      "APP_URL",
      defaultValue: "http://localhost:3000",
    );
    const requestPhotosBucket = String.fromEnvironment(
      "SUPABASE_REQUEST_PHOTOS_BUCKET",
      defaultValue: "maintenance-request-photos",
    );
    const assetFilesBucket = String.fromEnvironment(
      "SUPABASE_ASSET_FILES_BUCKET",
      defaultValue: "unit-asset-files",
    );

    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        "Missing SUPABASE_URL or SUPABASE_ANON_KEY. Pass them with --dart-define or --dart-define-from-file.",
      );
    }

    return const AppConfig(
      supabaseUrl: supabaseUrl,
      supabaseAnonKey: supabaseAnonKey,
      appUrl: appUrl,
      requestPhotosBucket: requestPhotosBucket,
      assetFilesBucket: assetFilesBucket,
    );
  }
}
