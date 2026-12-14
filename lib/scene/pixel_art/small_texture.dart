import 'dart:ui';

extension SmallTexture on Image {
  /// This texture with [columns] by [rows] texels inside its border. Then
  /// disposes this image.
  ///
  /// Each texel is the average of those that it covers. A texture that a shader
  /// bakes at the small size has noise instead, because the shader draws
  /// details that are smaller than a texel.
  ///
  /// The border is one texel copied from the opposite edge, on the left and
  /// right, and with [hasRowBorder] also at the top and bottom.
  Image shrinkAndDispose(
    int columns,
    int rows, {
    bool hasColumnBorder = true,
    bool hasRowBorder = true,
  }) {
    final (borderX, borderY) = (hasColumnBorder ? 1 : 0, hasRowBorder ? 1 : 0);
    final source = Rect.fromLTRB(
      borderX.toDouble(),
      borderY.toDouble(),
      (width - borderX).toDouble(),
      (height - borderY).toDouble(),
    );
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    // Medium quality reads the image's smaller copies, so it averages.
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = false;
    for (var across = -borderX; across <= borderX; across++) {
      for (var down = -borderY; down <= borderY; down++) {
        canvas.drawImageRect(
          this,
          source,
          Rect.fromLTWH(
            (borderX + across * columns).toDouble(),
            (borderY + down * rows).toDouble(),
            columns.toDouble(),
            rows.toDouble(),
          ),
          paint,
        );
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      columns + 2 * borderX,
      rows + 2 * borderY,
    );
    picture.dispose();
    dispose();
    return image;
  }
}
