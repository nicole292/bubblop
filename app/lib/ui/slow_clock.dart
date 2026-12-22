import 'dart:async';

import 'package:flutter/widgets.dart';

/// A looping 0–1 clock for gentle menu movement, 30 times a second instead
/// of on every screen refresh: half the drawing for slow drifting and
/// bobbing, so the phone stays cool. It stops while the app is in the
/// background and while [TickerMode] is off (call [follow] from
/// didChangeDependencies).
class SlowClock extends Animation<double>
    with AnimationEagerListenerMixin, AnimationLocalListenersMixin, AnimationLocalStatusListenersMixin {
  SlowClock(this.period) {
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _hidden = true;
        _update();
      },
      onShow: () {
        _hidden = false;
        _update();
      },
    );
    _update();
  }

  final Duration period;
  static const _step = Duration(milliseconds: 33);

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  var _elapsed = Duration.zero;
  bool _hidden = false;
  bool _enabled = true;

  /// Runs only while animations are on for [context].
  void follow(BuildContext context) {
    _enabled = TickerMode.valuesOf(context).enabled;
    _update();
  }

  void _update() {
    if (_hidden || !_enabled) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(_step, (_) {
      _elapsed += _step;
      if (_elapsed >= period) _elapsed -= period;
      notifyListeners();
    });
  }

  @override
  double get value => _elapsed.inMicroseconds / period.inMicroseconds;

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    clearListeners();
    super.dispose();
  }
}
