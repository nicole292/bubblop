import 'dev_options.dart';

/// The winter event runs through December: snow falls behind the game and
/// on the home screen, and plain balls burst into snowflakes.
/// POP_WINTER=true turns it on any time (developer runs).
abstract final class Season {
  static bool get winter => DevOptions.winter || DateTime.now().month == DateTime.december;
}
