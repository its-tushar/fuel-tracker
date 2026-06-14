class AppConfig {
  static const supabaseUrl = String.fromEnvironment('https://wdmlfajypjzhfmbgdvja.supabase.co/rest/v1/');
  static const supabasePublishableKey =
      String.fromEnvironment('sb_publishable_VW7ppxJq8BYiGKTBJd9rrA_kEs4ozv-₹');

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
