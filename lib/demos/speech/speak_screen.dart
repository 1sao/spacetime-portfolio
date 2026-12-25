import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_navigation_tab.dart';
import '../android/android_system_bars.dart';
import 'speak_animations.dart';
import 'speech_content.dart';
import 'voice_waveform.dart';

/// The screen on which a person says a phrase, and the phone recognizes it.
class SpeakScreen extends StatelessWidget {
  const SpeakScreen({super.key, required this.hasBeenSeen});

  final bool hasBeenSeen;

  static const _ink = Color(0xFF1B1033);
  static const _lilac = Color(0xFFC8B6FF);

  static final _theme = ThemeData(
    platform: .android,
    colorScheme: const .light(
      primary: _ink,
      onPrimary: _lilac,
      secondaryContainer: _ink,
      onSecondaryContainer: _lilac,
      surface: _lilac,
      onSurface: _ink,
      onSurfaceVariant: _ink,
    ),
    // Show a press with only a light ripple, which shows on both the dark pill
    // and the lilac bar. Flutter's default gray makes the icons hard to read.
    splashColor: Colors.white24,
    highlightColor: Colors.transparent,
    textTheme: const TextTheme(
      labelMedium: TextStyle(fontSize: 13, fontWeight: .w700),
    ),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme,
    child: AndroidSystemBars(
      isInAirplaneMode: true,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 44,
          titleSpacing: 24,
          title: const Text(
            SpeechContent.title,
            style: TextStyle(
              fontSize: 26,
              fontWeight: .w800,
              letterSpacing: -0.5,
            ),
          ),
          actionsPadding: const .only(right: 20),
          actions: const [
            Icon(Icons.history, size: 26),
            SizedBox(width: 12),
            Icon(Icons.settings, size: 26),
          ],
        ),
        body: Padding(
          padding: const .fromLTRB(20, 18, 20, 44),
          child: _TalkArea(hasAnimationStarted: hasBeenSeen),
        ),
        bottomNavigationBar: const _NavigationBar(),
      ),
    ),
  );
}

/// Once [hasAnimationStarted] is true, plays the animation in which the phone
/// hears the phrase and says it aloud. A tap on the button plays it again. With
/// reduced motion, always shows the end of the animation.
class _TalkArea extends HookWidget {
  const _TalkArea({required this.hasAnimationStarted});

  final bool hasAnimationStarted;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: SpeakAnimations.duration,
    );
    useEffect(() {
      if (hasAnimationStarted) controller.forward();
      return null;
    }, [hasAnimationStarted]);
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final animations = useMemoized(
      () => SpeakAnimations(
        isMotionReduced ? kAlwaysCompleteAnimation : controller,
      ),
      [controller, isMotionReduced],
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _PhraseBubble(animations),
        const SizedBox(height: 16),
        _PhoneSpeechStatus(animations),
        const SizedBox(height: 28),
        ValueListenableBuilder(
          valueListenable: animations.heardBarCount,
          builder: (context, heardBarCount, child) =>
              VoiceWaveform(heardBarCount: heardBarCount),
        ),
        const Spacer(),
        _TalkButton(animations, onPressed: () => controller.forward(from: 0)),
      ],
    );
  }
}

class _PhraseBubble extends StatelessWidget {
  const _PhraseBubble(this.animations);

  final SpeakAnimations animations;

  static const _cornerRadius = 30.0;
  static const _tailCornerRadius = 6.0;

  @override
  Widget build(BuildContext context) {
    final ink = ColorScheme.of(context).onSurface;
    return Stack(
      children: [
        Positioned.fill(
          child: ScaleTransition(
            scale: animations.bubbleScale,
            alignment: .bottomLeft,
            // Draw the bubble as two shapes, each with four equal corners.
            // Without this, the bubble needs its own GPU program, and the page
            // freezes while that program compiles.
            child: const Stack(
              children: [
                Positioned.fill(
                  child: _BubbleShape(cornerRadius: _cornerRadius),
                ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  width: 2 * _cornerRadius,
                  height: 2 * _cornerRadius,
                  child: _BubbleShape(cornerRadius: _tailCornerRadius),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const .fromLTRB(20, 14, 20, 23),
          child: AnimatedBuilder(
            animation: Listenable.merge(animations.wordOpacities),
            builder: (context, child) => Text.rich(
              TextSpan(
                children: [
                  for (final (index, word) in SpeechContent.phrase.indexed)
                    TextSpan(
                      text: word.text,
                      style: TextStyle(
                        color: ink.withValues(
                          alpha: animations.wordOpacities[index].value,
                        ),
                      ),
                    ),
                ],
              ),
              softWrap: false,
              style: const TextStyle(
                fontSize: 63,
                height: 0.98,
                fontWeight: .w800,
                letterSpacing: -3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BubbleShape extends StatelessWidget {
  const _BubbleShape({required this.cornerRadius});

  final double cornerRadius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: .circular(cornerRadius),
    ),
  );
}

class _PhoneSpeechStatus extends StatelessWidget {
  const _PhoneSpeechStatus(this.animations);

  final SpeakAnimations animations;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return FadeTransition(
      opacity: animations.statusOpacity,
      child: Row(
        spacing: 12,
        children: [
          ScaleTransition(
            scale: animations.speakerIconScale,
            child: CircleAvatar(
              radius: 24,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              child: const Icon(Icons.volume_up, size: 26),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: animations.isSpeaking,
            builder: (context, isSpeaking, child) => Text(
              isSpeaking
                  ? SpeechContent.speakingAloud
                  : SpeechContent.saidAloud,
              style: const TextStyle(fontSize: 18, fontWeight: .w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _TalkButton extends StatelessWidget {
  const _TalkButton(this.animations, {required this.onPressed});

  final SpeakAnimations animations;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      // Show no shadow under the mouse. Without this, the shadow needs its own
      // GPU program, and the page freezes while that program compiles.
      elevation: 0,
      minimumSize: const .fromHeight(104),
      iconSize: 44,
      textStyle: const TextStyle(fontSize: 22, fontWeight: .w700),
    ),
    icon: const Icon(Icons.mic),
    label: ValueListenableBuilder(
      valueListenable: animations.isListening,
      builder: (context, isListening, child) =>
          Text(isListening ? SpeechContent.listening : SpeechContent.tapToTalk),
    ),
  );
}

class _NavigationBar extends StatelessWidget {
  const _NavigationBar();

  @override
  Widget build(BuildContext context) => NavigationBar(
    height: 72,
    destinations: const [
      AndroidNavigationTab(
        label: SpeechContent.speakTab,
        icon: Icons.graphic_eq,
        isSelected: true,
      ),
      AndroidNavigationTab(label: SpeechContent.smartHomeTab, icon: Icons.home),
      AndroidNavigationTab(
        label: SpeechContent.trainTab,
        icon: Icons.checklist,
      ),
    ],
  );
}

@PhoneScreenPreview('SpeakScreen')
Widget speakScreenPreview() => const SpeakScreen(hasBeenSeen: true);
