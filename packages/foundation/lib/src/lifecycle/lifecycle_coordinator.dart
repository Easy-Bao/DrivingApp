import 'dart:async';

enum AppLifecycleStatus { foreground, background }

final class AppLifecycleCoordinator({bool initiallyForeground = true}) {
  this : _isForeground = initiallyForeground;

  final _changes = StreamController<AppLifecycleStatus>.broadcast(sync: true);
  bool _isForeground;

  bool get isForeground => _isForeground;

  Stream<AppLifecycleStatus> get changes => _changes.stream;

  void update({required bool isForeground}) {
    if (_isForeground == isForeground || _changes.isClosed) return;
    _isForeground = isForeground;
    _changes.add(
      isForeground
          ? AppLifecycleStatus.foreground
          : AppLifecycleStatus.background,
    );
  }

  Future<void> dispose() => _changes.close();
}
