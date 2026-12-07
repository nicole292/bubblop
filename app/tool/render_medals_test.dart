// Renders every medal in every tier to build/medals.png, to review the
// medal art:  flutter test tool/render_medals_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/progress/medals.dart';
import 'package:project_pop/ui/medal_badge.dart';

void main() {
  testWidgets('render medal sheet', (tester) async {
    await tester.runAsync(() async {
      const cell = 130.0;
      final cols = MedalTier.values.length, rows = MedalKind.values.length;
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(Rect.fromLTWH(0, 0, cell * cols, cell * rows), Paint()..color = const Color(0xFFFFFFFF));
      for (final k in MedalKind.values) {
        for (final t in MedalTier.values) {
          canvas.save();
          canvas.translate(t.index * cell + 15, k.index * cell + 5);
          MedalPainter(k, t).paint(canvas, const Size(100, 118));
          canvas.restore();
        }
      }
      final image = await recorder.endRecording().toImage((cell * cols).toInt(), (cell * rows).toInt());
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      File('build/medals.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
