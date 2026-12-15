import 'dart:math' as math;
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../../space/camera/camera.dart';
import '../../../space/system/body.dart';
import '../../../space/system/body_look.dart';
import '../../../space/system/turbulence.dart';
import '../hole/lensing_radius.dart';
import '../looks.dart';
import '../shader/checked_uniforms.dart';
import '../shader/uniform_values.dart';
import 'body_light.dart';
import 'gas_textures.dart';

/// The uniforms of `shaders/include/bodies.glsl` and `body_light.glsl`.
class BodyUniforms {
  BodyUniforms(FragmentShader shader, this._look, this._lighting)
    : _sphere = shader.getUniformVec4('uBody'),
      _spinAxis = shader.getUniformVec3('uSpinAxis'),
      _reachInLensingRadius = shader.getSingleUniformFloat(
        'uReachInLensingRadius',
      ),
      _mainLight = shader.getUniformVec4('uMainLight'),
      _nightSideReach = shader.getSingleUniformFloat('uNightSideReach'),
      _fillLightStrength = shader.getSingleUniformFloat('uFillLightStrength'),
      _toFillLight = shader.getUniformVec3('uToFillLight'),
      _lookElements = shader.getUniformVec4List('uLook', _lookSize) {
    shader.setLighting(_lighting);
    _lookElements.setLook(_look);
  }

  final BodyLook _look;
  final Lighting _lighting;

  final UniformVec4Slot _sphere;
  final UniformVec3Slot _spinAxis;

  /// How far the body is drawn from its center if any of it is within the
  /// lensing radius, else 0. Only then does the shader look for the body
  /// along the bent paths inside the lensing sphere.
  final UniformFloatSlot _reachInLensingRadius;
  final UniformVec4Slot _mainLight;
  final UniformFloatSlot _nightSideReach;
  final UniformFloatSlot _fillLightStrength;
  final UniformVec3Slot _toFillLight;
  final List<UniformVec4Slot> _lookElements;

  void set(BodyPose pose, Camera camera) {
    final BodyPose(:sphere, :reach, :spinAxis) = pose;
    _sphere.setSphere(sphere);
    _spinAxis.setVector(spinAxis);
    _reachInLensingRadius.set(sphere.isInLensingRadius(reach) ? reach : 0);
    _lookElements.setTurn(_look, pose);
    final light = BodyLight.of(
      sphere.center,
      cameraPosition: camera.position,
      lighting: _lighting,
    );
    final BodyLight(:mainLightPosition, :mainLightStrength) = light;
    _mainLight.set(
      mainLightPosition.x,
      mainLightPosition.y,
      mainLightPosition.z,
      mainLightStrength,
    );
    _nightSideReach.set(light.nightSideReach);
    _fillLightStrength.set(light.fillLightStrength);
    _toFillLight.setVector(
      (camera.up * _lighting.fillLightHeight - camera.forward).normalized(),
    );
  }
}

extension on Sphere {
  /// Whether a body drawn up to [reach] from this sphere's center comes
  /// within the lensing radius of the hole.
  bool isInLensingRadius(double reach) => center.length - reach < lensingRadius;
}

extension on FragmentShader {
  void setLighting(Lighting lighting) {
    getUniformVec3('uLight').setRgb(lighting.direct);
    getUniformVec3('uAmbient').setRgb(lighting.ambient);
    getSingleUniformFloat('uRim').set(lighting.rim);
    getSingleUniformFloat('uGlintRim').set(lighting.glintRim);
  }
}

/// The vec4s of a body's look, `lookSize` in `shaders/include/bodies.glsl`.
const _lookSize = 12;

/// Sets a body's look into the vec4s of `uLook`, in the order in which
/// `keplerLook` and `ringedLook` in `shaders/include/` read them.
extension _LookElements on List<UniformVec4Slot> {
  void setLook(BodyLook look) {
    final values = switch (look) {
      FlatLook(:final color) => [color.withW(0)],
      RingedLook() => [
        look.base.withW(look.ringOpacity),
        look.wideBand.withW(look.turbulence.flow.shaderValue),
        look.thinBand.withW(look.turbulence.maxBandShift),
        look.darkBand.withW(look.turbulence.contrast),
        look.bandFrequencies,
        // setTurn sets the next two w for each frame.
        look.rim.withW(0),
        look.absorption.withW(0),
        look.ringColor.withW(look.turbulence.maxFlowLength),
        look.ringStripeColor.withW(0),
        look.ringLayout,
        look.ringFrequencies,
        // setTurn sets this one for each frame.
        (0.0, 0.0, 0.0, 0.0),
      ],
      KeplerLook() => [
        look.air.withW(look.seaLevel),
        look.greenLand.withW(look.dryness),
        look.dryLand.withW(0),
        look.polarIce.withW(0),
        look.clouds.withW(0),
        look.glint.withW(0),
        look.oceanReflection.withW(0),
        look.glare.withW(0),
        // The turn, which setTurn sets for each frame.
        (look.seed.$1, look.seed.$2, 0.0, 0.0),
      ],
    };
    for (final (i, value) in values.paddedTo(length).indexed) {
      this[i].setVec4(value);
    }
  }

  /// Sets how far the body with [look] has turned in [pose]. Each value is
  /// wrapped to its period before it goes to the shader's 32-bit floats,
  /// which lose precision as a value grows.
  void setTurn(BodyLook look, BodyPose pose) {
    switch (look) {
      case FlatLook():
        break;
      case RingedLook():
        _setRingedTurn(look, pose);
      case KeplerLook():
        _setKeplerTurn(look, pose);
    }
  }

  /// `gas_flow.glsl` reads the spin in turns.
  void _setRingedTurn(RingedLook look, BodyPose pose) {
    final turns = pose.spinAngle / (2 * math.pi);
    final Turbulence(
      :flowCyclesPerTurn,
      :beltTurnsPerTurn,
      :shadeCycles,
      :shadeCyclesPerTurn,
    ) = look.turbulence;
    final flowPhase = turns * flowCyclesPerTurn % 1;
    this[5].setVec4(look.rim.withW(turns % 1));
    this[6].setVec4(look.absorption.withW(flowPhase));
    this[11].set(
      turns * beltTurnsPerTurn % 1,
      shadeCycles,
      turns * shadeCyclesPerTurn % 1,
      0,
    );
  }

  /// `planet_kepler.glsl` reads the spin in texture units, 4 to a turn. The
  /// clouds repeat after 2 units, because the shader reads their texture at
  /// half scale too.
  void _setKeplerTurn(KeplerLook look, BodyPose pose) {
    final turn = pose.spinAngle * 2 / math.pi;
    final spin = (turn + _keplerStartTurn) % 4;
    final cloudShift = (turn * look.cloudDrift) % 2;
    this[8].set(look.seed.$1, look.seed.$2, spin, cloudShift);
  }
}

/// How far a Kepler planet has turned at spin angle 0, in texture units:
/// the original's start.
const _keplerStartTurn = 0.7;

extension on List<Vec4> {
  /// This list, with vec4s of 0 added up to [length].
  List<Vec4> paddedTo(int length) => [
    ...this,
    ...List.filled(length - this.length, (0.0, 0.0, 0.0, 0.0)),
  ];
}
