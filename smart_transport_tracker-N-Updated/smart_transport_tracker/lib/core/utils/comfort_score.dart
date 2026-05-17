import '../../models/delay_prediction.dart';
import '../../models/vehicle.dart';

int computeComfortScore(
  Vehicle? vehicle, {
  DelayPrediction? delay,
}) {
  var score = vehicle == null ? 68 : 86;
  if (vehicle != null) {
    switch (vehicle.occupancy) {
      case Occupancy.high:
        score -= 26;
        break;
      case Occupancy.medium:
        score -= 12;
        break;
      case Occupancy.low:
        break;
    }
  }
  if (delay != null) {
    switch (delay.level) {
      case DelayLevel.severe:
        score -= 24;
        break;
      case DelayLevel.moderate:
        score -= 14;
        break;
      case DelayLevel.minor:
        score -= 8;
        break;
      case DelayLevel.onTime:
        break;
    }
  }
  return score.clamp(0, 100);
}

String comfortLabel(int score) {
  if (score >= 82) return 'Comfortable';
  if (score >= 64) return 'Fair';
  if (score >= 45) return 'Tight';
  return 'Stressful';
}
