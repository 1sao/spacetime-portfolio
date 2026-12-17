import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/render/shader/image_of_pixels.dart';

void main() {
  testWidgets('reads only the pixels of a view into a larger list', (
    tester,
  ) async {
    final all = Uint32List.fromList([0x11111111, 0x22222222, 0x33333333]);
    final view = Uint32List.sublistView(all, 1);

    final pixels = await tester.runAsync(() async {
      final image = await imageOfPixels(view, width: 2, height: 1);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes!.buffer.asUint32List();
    });

    expect(pixels, [0x22222222, 0x33333333]);
  });

  testWidgets('fails when the size does not match the pixels', (tester) async {
    final error = await tester.runAsync(() async {
      try {
        await imageOfPixels(Uint32List(2), width: 2, height: 2);
      } catch (error) {
        return error;
      }
      return null;
    });

    expect(error, isNotNull);
  });
}
