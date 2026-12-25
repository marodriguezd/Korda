/// Formats a duration in seconds as `m:ss` (`3:07`) without pulling in
/// `intl`. Shared by the session status strip and the goals/history
/// read-outs so the two clocks can never drift apart.
String formatClockSeconds(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
