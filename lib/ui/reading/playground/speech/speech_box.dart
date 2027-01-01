import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../colors.dart';
import '../../../pixel_panel.dart';
import '../../../type.dart';
import '../key_render_box.dart';
import 'speech_box_painter.dart';

/// A box in which the owner says the [text]. It grows out from behind the
/// portrait's diamond, and then types the text. Place it before the portrait in
/// a [Stack], so that the portrait covers its left end.
class SpeechBox extends HookWidget {
  const SpeechBox({
    super.key,
    required this.diamond,
    required this.text,
    required this.onShapeChange,
    required this.onTyped,
  });

  /// The bounds of the portrait's diamond, in the coordinates of the stack.
  final Rect diamond;

  /// Null closes the box.
  final String? text;

  /// Gets the bounds of the whole box when it opens or changes, and null when
  /// it closes. They are in the coordinates of the stack.
  final ValueChanged<Rect?> onShapeChange;
  final VoidCallback onTyped;

  // Keep the box lower than the diamond's round top and bottom corners. Without
  // this, the left corners of a high box stick out from behind them.
  static const _cornerInset = 8 - SpeechBoxPainter.outlineWidth;

  /// The space that the outline takes around the box. The left needs none,
  /// because the portrait hides that side.
  static const _outlineInsets = EdgeInsets.fromLTRB(
    0,
    SpeechBoxPainter.outlineWidth,
    SpeechBoxPainter.outlineWidth,
    SpeechBoxPainter.outlineWidth,
  );
  static const _maxTextScale = 1.1;
  static const _typingTimePerLetter = Duration(milliseconds: 18);

  /// The space for the largest box. It reaches to the right from the center of
  /// the [diamond], and is not higher than the diamond.
  static Rect spaceBeside(Rect diamond) => .fromLTRB(
    diamond.center.dx,
    diamond.top + _cornerInset,
    diamond.right + _Content.width + _outlineInsets.right,
    diamond.bottom - _cornerInset,
  );

  @override
  Widget build(BuildContext context) {
    final space = spaceBeside(diamond);
    final diamondRadius = diamond.width / 2;
    final boxKey = useMemoized(GlobalKey.new);
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final growth = useAnimationController(
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 160),
    );
    // Let the typing take its time also with reduced motion, when the whole
    // text shows at once. Without this, the box can close before the visitor
    // has read the text.
    final typing = useAnimationController(animationBehavior: .preserve);
    // Keep the box's height while it closes.
    final lastText = useRef('');
    if (text case final text?) lastText.value = text;

    useEffect(() {
      typing.reset();
      if (text case final text?) {
        typing.duration = _typingTimePerLetter * text.length;
        growth
            .animateTo(1, curve: Curves.easeOutCubic)
            .then((_) => typing.forward())
            .then((_) => onTyped());
      } else {
        growth.animateBack(0, curve: Curves.easeOutCubic);
      }
      return null;
    }, [text]);
    useEffect(() {
      // Wait for the layout of the text.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final height = boxKey.renderBox!.size.height + _outlineInsets.vertical;
        onShapeChange(
          text == null
              ? null
              : .fromCenter(
                  center: space.center,
                  width: space.width,
                  height: height,
                ),
        );
      });
      return null;
    }, [text, diamond, textScaler]);

    return Positioned.fromRect(
      rect: space,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: SelectionContainer.disabled(
            child: RepaintBoundary(
              child: Padding(
                padding: _outlineInsets,
                child: Center(
                  child: CustomPaint(
                    key: boxKey,
                    painter: SpeechBoxPainter(
                      growth: growth,
                      diamondRadius: diamondRadius,
                    ),
                    child: Padding(
                      padding: .only(left: diamondRadius),
                      child: AnimatedBuilder(
                        animation: growth,
                        builder: (context, child) => Opacity(
                          opacity: growth.isCompleted ? 1 : 0,
                          child: child,
                        ),
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: _maxTextScale,
                          child: _Content(
                            lastText.value,
                            typing: isMotionReduced
                                ? kAlwaysCompleteAnimation
                                : typing,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name tag and the text. The text shrinks if it does not fit in the height
/// of the box's space.
class _Content extends StatelessWidget {
  const _Content(this.text, {required this.typing});

  final String text;
  final Animation<double> typing;

  static const _textWidth = 360.0;
  static const _padding = EdgeInsets.fromLTRB(20, 27, 24, 21);
  static const _nameTagHeight = 28.0;

  static final width = _padding.horizontal + _textWidth;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: .none,
    children: [
      Padding(
        padding: _padding,
        child: SizedBox(
          width: _textWidth,
          child: FittedBox(
            fit: .scaleDown,
            alignment: .topLeft,
            child: SizedBox(
              width: _textWidth,
              child: _TypedText(text, typing: typing),
            ),
          ),
        ),
      ),
      Positioned(
        left: _padding.left,
        top: -_nameTagHeight / 2,
        height: _nameTagHeight,
        child: const _NameTag(),
      ),
    ],
  );
}

/// Takes the space of the whole [text] from the start, so that no word jumps to
/// the next line while it is typed.
class _TypedText extends StatelessWidget {
  const _TypedText(this.text, {required this.typing});

  final String text;
  final Animation<double> typing;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: typing,
    builder: (context, _) {
      final typedLength = (typing.value * text.length).floor();
      return Text.rich(
        TextSpan(
          text: text.substring(0, typedLength),
          children: [
            TextSpan(
              text: text.substring(typedLength),
              style: const TextStyle(color: Colors.transparent),
            ),
          ],
        ),
        style: context.type.body.copyWith(color: SiteColors.lampWhite),
      );
    },
  );
}

class _NameTag extends StatelessWidget {
  const _NameTag();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _NameTagPainter(),
    child: Padding(
      padding: const .symmetric(horizontal: 10),
      child: Center(
        child: Text(
          'Ihor',
          style: context.type.entryHeading.copyWith(
            fontSize: 16,
            color: SiteColors.panelRim,
          ),
        ),
      ),
    ),
  );
}

class _NameTagPainter extends CustomPainter {
  const _NameTagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final tag = Offset.zero & size;
    canvas
      ..drawWithoutCorners(
        tag.inflate(SpeechBoxPainter.outlineWidth),
        SiteColors.panelOutline,
      )
      ..drawRect(tag, SiteColors.lampWhite.hardEdgedFill);
  }

  @override
  bool shouldRepaint(_NameTagPainter oldDelegate) => false;
}
