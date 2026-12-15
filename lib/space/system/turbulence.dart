/// How a gas flow bends, shades and moves a planet's bands.
///
/// The gas flows for a cycle, then fades out and starts again. Without the
/// restart, the flow would stretch the gas into lines.
class Turbulence {
  const Turbulence({
    required this.flow,
    required this.maxBandShift,
    required this.contrast,
    required this.maxFlowLength,
    required this.flowCyclesPerTurn,
    this.beltTurnsPerTurn = 0,
    this.shadeCycles = 0,
    this.shadeCyclesPerTurn = 0,
  });

  /// No gas, as in the original. The shader ignores [flow].
  static const none = Turbulence(
    flow: GasFlow.streaks,
    maxBandShift: 0,
    contrast: 0,
    maxFlowLength: 0,
    flowCyclesPerTurn: 0,
  );

  final GasFlow flow;

  /// How far the flow can move a band along the planet's axis, in planet
  /// radii.
  final double maxBandShift;

  /// How much lighter and darker the flow makes the gas: 0 is not at all, 1 is
  /// from black to twice as bright.
  final double contrast;

  /// How far the fastest gas flows in a cycle, in planet radii.
  final double maxFlowLength;

  /// How many flow cycles the gas goes through while the planet turns once.
  final double flowCyclesPerTurn;

  /// How far the slowest of the moving belts turn on the planet while it turns
  /// once. The fastest turn twice as far, and some belts stand still. 0 is a
  /// planet that turns as one.
  final double beltTurnsPerTurn;

  /// How many cycles of dark and light replace the range from the middle shade
  /// to the lightest. 0 leaves the shades as they are.
  final double shadeCycles;

  /// How many cycles of dark and light pass each place on the planet while it
  /// turns once. It has no effect if [shadeCycles] is 0.
  final double shadeCyclesPerTurn;
}

/// How the gas of a ringed planet moves. `shaders/gas_textures.frag` draws
/// each flow.
enum GasFlow { streaks, vortices }
