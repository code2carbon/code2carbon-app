/// API & Independent Mobile App Supabase Connection Constants
/// Configured independently for `mobile_app` (overridable via `--dart-define`).
/// NOTE: Only the public Project URL and publishable key belong here; never put
/// the `service_role` / secret key in Flutter source code.
class ApiConstants {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://fggmzmhznyruueiouhvz.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_N8Vz2cICuvNovpPAn-b2oA_uyr178H3',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  // Independent Mobile App Edge Functions (configure in mobile_app's Supabase project)
  static const String generateInsightsFunction =
      String.fromEnvironment('SUPABASE_INSIGHTS_FUNCTION');

  // Independent Mobile App Database Tables
  static const String emissionsSubmissionsTable =
      String.fromEnvironment('SUPABASE_SUBMISSIONS_TABLE');

  // Peer Benchmarks (tCO2e per year standard)
  static const Map<String, ({String name, double value})> peerBenchmarks = {
    'tech-office': (name: 'Tech Office', value: 35.00),
    'university': (name: 'University Campus', value: 120.00),
    'manufacturing': (name: 'Manufacturing', value: 450.00),
    'retail': (name: 'Retail Store', value: 25.00),
  };
}
