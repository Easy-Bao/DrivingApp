import 'dart:async';
import 'dart:developer' as developer;

typedef SessionResetStep = FutureOr<void> Function();

/// Clears what the app keeps in memory for the signed-in driver, so the next
/// driver on this phone starts from a clean app. Sign-out and session expiry
/// both run it. Each step is best-effort: one failing step must not leave the
/// others holding the previous driver's data.
final class SessionStateReset {
  SessionStateReset([Iterable<SessionResetStep> steps = const []])
    : _steps = <SessionResetStep>[...steps];

  final List<SessionResetStep> _steps;

  /// Adds a step owned by a widget or other short-lived object. Call the
  /// returned function when the owner goes away.
  void Function() add(SessionResetStep step) {
    _steps.add(step);
    return () => _steps.remove(step);
  }

  Future<void> run() async {
    for (final step in List<SessionResetStep>.of(_steps)) {
      try {
        await step();
      } catch (error, stackTrace) {
        developer.log(
          'Unable to clear signed-in driver state.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }
}
