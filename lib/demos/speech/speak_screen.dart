import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_system_bars.dart';
import 'speech_content.dart';
import 'voice_waveform.dart';

/// The screen on which a person says a phrase, and the phone recognizes it.
class SpeakScreen extends StatelessWidget {
  const SpeakScreen({super.key});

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
        body: const Padding(
          padding: .fromLTRB(20, 18, 20, 44),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _PhraseBubble(),
              SizedBox(height: 16),
              _PhoneSpeechStatus(),
              SizedBox(height: 28),
              VoiceWaveform(),
              Spacer(),
              _TalkButton(),
            ],
          ),
        ),
        bottomNavigationBar: const _NavigationBar(),
      ),
    ),
  );
}

class _PhraseBubble extends StatelessWidget {
  const _PhraseBubble();

  static const _cornerRadius = 30.0;
  static const _tailCornerRadius = 6.0;

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      // Draw the bubble as two shapes, each with four equal corners. Without
      // this, the bubble needs its own GPU program, and the page freezes while
      // that program compiles.
      Positioned.fill(child: _BubbleShape(cornerRadius: _cornerRadius)),
      Positioned(
        left: 0,
        bottom: 0,
        width: 2 * _cornerRadius,
        height: 2 * _cornerRadius,
        child: _BubbleShape(cornerRadius: _tailCornerRadius),
      ),
      Padding(
        padding: .fromLTRB(20, 14, 20, 23),
        child: Text(
          SpeechContent.phrase,
          softWrap: false,
          style: TextStyle(
            fontSize: 63,
            height: 0.98,
            fontWeight: .w800,
            letterSpacing: -3,
          ),
        ),
      ),
    ],
  );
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
  const _PhoneSpeechStatus();

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Row(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          child: const Icon(Icons.volume_up, size: 26),
        ),
        const Text(
          SpeechContent.saidAloud,
          style: TextStyle(fontSize: 18, fontWeight: .w700),
        ),
      ],
    );
  }
}

class _TalkButton extends StatelessWidget {
  const _TalkButton();

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: () {},
    style: FilledButton.styleFrom(
      minimumSize: const .fromHeight(104),
      iconSize: 44,
      textStyle: const TextStyle(fontSize: 22, fontWeight: .w700),
    ),
    icon: const Icon(Icons.mic),
    label: const Text(SpeechContent.tapToTalk),
  );
}

class _NavigationBar extends StatelessWidget {
  const _NavigationBar();

  @override
  Widget build(BuildContext context) => NavigationBar(
    height: 68,
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.graphic_eq),
        label: SpeechContent.speakTab,
      ),
      NavigationDestination(
        icon: Icon(Icons.home),
        label: SpeechContent.smartHomeTab,
      ),
      NavigationDestination(
        icon: Icon(Icons.checklist),
        label: SpeechContent.trainTab,
      ),
    ],
  );
}

@PhoneScreenPreview('SpeakScreen')
Widget speakScreenPreview() => const SpeakScreen();
