import 'dart:async';
import 'dart:developer' as developer;

import 'package:foundation/src/push/push_messaging.dart';

typedef PushOpenCallback = void Function(Map<String, String> data);

final class PushOpenHandler {
  PushOpenHandler({required this._messaging});

  final PushMessaging _messaging;
  StreamSubscription<Map<String, String>>? _subscription;

  Future<void> start(PushOpenCallback onOpened) async {
    await stop();
    try {
      _subscription = _messaging.openedData.listen(onOpened);
      final initial = await _messaging.initialOpenedData();
      if (initial != null && initial.isNotEmpty) onOpened(initial);
    } catch (error, stackTrace) {
      developer.log(
        'Unable to read the notification that opened the app.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
