import 'dart:async';
import 'dart:developer' as developer;

typedef SessionResetStep = FutureOr<void> Function();

final class SessionStateReset {
  SessionStateReset([Iterable<SessionResetStep> steps = const []])
    : _steps = <SessionResetStep>[...steps];

  final List<SessionResetStep> _steps;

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
