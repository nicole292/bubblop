// Renders a sheet of random built characters to build/avatars.png, to
// review the character art:  flutter test tool/render_avatars_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/ui/avatar_maker.dart';

void main() {
  testWidgets('render avatar sheet', (tester) async {
    await tester.runAsync(() async {
      const cell = 220.0, cols = 5, rows = 4;
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0, 0, cell * cols, cell * rows), Paint()..color = const Color(0xFFFFFFFF));
      final r = math.Random(int.tryParse(Platform.environment['SEED'] ?? '') ?? 5);
      for (var i = 0; i < cols * rows; i++) {
        canvas.save();
        canvas.translate((i % cols) * cell + 10, (i ~/ cols) * cell + 10);
        AvatarArt.paint(canvas, const Size.square(cell - 20), i == 0 ? const AvatarLook() : AvatarLook.random(r));
        canvas.restore();
      }
      final image = await recorder.endRecording().toImage((cell * cols).toInt(), (cell * rows).toInt());
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      File('build/avatars.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
