import 'package:supabase_flutter/supabase_flutter.dart';

class LumoraBackend {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  static bool _isLumoraAuthCallback(Uri uri) =>
      uri.scheme == 'io.supabase.lumora' && uri.host == 'login-callback';

  static Future<void> initialize() async {
    if (!isConfigured) return;
    await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
      authOptions: const FlutterAuthClientOptions(
        detectSessionInUriPredicate: _isLumoraAuthCallback,
      ),
    );
  }
}
