/// Where the leaderboard lives: a Supabase project set up with
/// docs/leaderboard/supabase.sql (see docs/leaderboard/SETUP.md).
///
/// The key is Supabase's public "publishable" key: it is meant to be inside the
/// app. It can only call the leaderboard functions, never read or change
/// the tables directly. Both can also come from
/// --dart-define=POP_BOARD_URL=... --dart-define=POP_BOARD_KEY=...
abstract final class BoardConfig {
  static const url = String.fromEnvironment('POP_BOARD_URL', defaultValue: 'https://jptgbflxjuexswhzdqfs.supabase.co');
  static const key = String.fromEnvironment('POP_BOARD_KEY', defaultValue: 'sb_publishable_PIb-FuCVSoSSPOioaXC0hg_obdjKRMS');

  static bool get ready => url.isNotEmpty && key.isNotEmpty;
}
