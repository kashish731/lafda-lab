import 'dart:math' as math;

/// Full circle in radians (`2π`).
const double fullCircleRadians = 2 * math.pi;

/// Pure-Dart geometry helpers for the circular Spin-the-Bottle arena.
///
/// Convention:
/// - `0` radians points straight up (12 o'clock).
/// - Positive angles increase clockwise, matching Flutter's `Transform.rotate`.
/// - Player `0` sits at 12 o'clock, and subsequent players are evenly spaced
///   clockwise around the ring.
abstract final class BottleSpinMath {
  /// Returns the clockwise angle in `[0, 2π)` for player [index] out of
  /// [playerCount].
  static double playerAngleForIndex(int index, int playerCount) {
    assert(playerCount >= 1);
    assert(index >= 0 && index < playerCount);
    return (fullCircleRadians * index) / playerCount;
  }

  /// Normalises any angle in radians into `[0, 2π)`.
  static double normaliseAngle(double radians) {
    final mod = radians % fullCircleRadians;
    return mod < 0 ? mod + fullCircleRadians : mod;
  }

  /// Computes the exact clockwise target angle so the bottle performs
  /// [fullRotations] complete turns from [currentAngle] and stops pointing
  /// precisely at [targetPlayerIndex].
  static double computeTargetAngle({
    required double currentAngle,
    required int targetPlayerIndex,
    required int playerCount,
    int fullRotations = 5,
  }) {
    assert(playerCount >= 1);
    assert(targetPlayerIndex >= 0 && targetPlayerIndex < playerCount);
    assert(fullRotations >= 1);

    final desiredRemainder = playerAngleForIndex(
      targetPlayerIndex,
      playerCount,
    );
    final currentRemainder = normaliseAngle(currentAngle);
    var forwardDelta = desiredRemainder - currentRemainder;
    if (forwardDelta < 0) {
      forwardDelta += fullCircleRadians;
    }
    return currentAngle + (fullRotations * fullCircleRadians) + forwardDelta;
  }

  /// Returns the player index whose circular sector contains [angle].
  static int pointedPlayerIndex(double angle, int playerCount) {
    assert(playerCount >= 1);
    final sectorSize = fullCircleRadians / playerCount;
    final shifted = normaliseAngle(angle + sectorSize / 2);
    return (shifted ~/ sectorSize) % playerCount;
  }
}
