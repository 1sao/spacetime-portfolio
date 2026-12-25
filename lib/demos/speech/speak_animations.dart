import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'speech_content.dart';

/// The animations of the Speak screen, in which the phone listens to the phrase
/// and then says it aloud.
class SpeakAnimations {
  /// [timeline] runs from 0 to 1 in [duration], or stays at 1 to show the end.
  SpeakAnimations(Animation<double> timeline)
    : isListening = timeline.drive(
        .fromCallback((time) => time < _listening.end),
      ),
      heardBarCount = timeline.drive(
        StepTween(
          begin: 0,
          end: SpeechContent.phrase.barHeights.length,
        ).chain(CurveTween(curve: _listening)),
      ),
      wordOpacities = [
        for (var index = 0; index < SpeechContent.phrase.length; index++)
          timeline.drive(CurveTween(curve: _fadeOfWord(index))),
      ],
      isSpeaking = timeline.drive(
        .fromCallback(
          (time) => time >= _speaking.begin && time < _speaking.end,
        ),
      ),
      bubbleScale = timeline.drive(
        CurveTween(curve: const Cubic(0.3, 1.4, 0.5, 1))
            .chain(CurveTween(curve: _bubbleAndStatusEntrance)),
      ),
      statusOpacity = timeline.drive(
        CurveTween(curve: _bubbleAndStatusEntrance),
      ),
      speakerIconScale = timeline.drive(
        const Animatable.fromCallback(_pulse)
            .chain(CurveTween(curve: _speaking)),
      );

  final Animation<bool> isListening;
  final Animation<int> heardBarCount;
  final List<Animation<double>> wordOpacities;
  final Animation<bool> isSpeaking;
  final Animation<double> bubbleScale;
  final Animation<double> statusOpacity;
  final Animation<double> speakerIconScale;

  static const duration = Duration(milliseconds: _totalMilliseconds);
  static const _totalMilliseconds = 3600;

  static const _listening = Interval(0, 2100 / _totalMilliseconds);
  static const _wordDelay = 100 / _totalMilliseconds;
  static const _wordFadeTime = 180 / _totalMilliseconds;
  static const _speechStart = 2300 / _totalMilliseconds;
  static const _speaking = Interval(_speechStart, 3500 / _totalMilliseconds);
  static const _bubbleAndStatusEntrance = Interval(
    _speechStart,
    2640 / _totalMilliseconds,
  );
  static const _iconPulseCount = 4;

  static Interval _fadeOfWord(int index) {
    final heardPart =
        SpeechContent.phrase.take(index + 1).barHeights.length /
        SpeechContent.phrase.barHeights.length;
    final fadeStart = heardPart * _listening.end + _wordDelay;
    return Interval(fadeStart, fadeStart + _wordFadeTime);
  }

  static double _pulse(double speakingProgress) =>
      1 + 0.2 * math.sin(_iconPulseCount * math.pi * speakingProgress).abs();
}
