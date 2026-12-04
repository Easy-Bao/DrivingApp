import 'dart:async';
import 'dart:io';
import 'dart:math';

abstract interface class RefreshLock {
  Future<T> run<T>(Future<T> Function() action);
}

/// Uses atomic exclusive file creation; open-file record locks are
/// process-wide and do not serialize sibling isolates in the same app.
final class FileRefreshLock implements RefreshLock {
  FileRefreshLock(
    this.path, {
    this.staleAfter = const Duration(seconds: 20),
    this.waitLimit = const Duration(seconds: 10),
    this.pollInterval = const Duration(milliseconds: 50),
  });

  final String path;
  final Duration staleAfter;
  final Duration waitLimit;
  final Duration pollInterval;

  static final Random _random = Random();
  Future<void> _tail = Future<void>.value();

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final released = Completer<void>();
    _tail = released.future;
    await previous;
    String? owner;
    try {
      owner = await _acquire();
      return await action();
    } finally {
      if (owner != null) await _release(owner);
      released.complete();
    }
  }

  Future<String?> _acquire() async {
    final file = File(path);
    final owner =
        '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
    final deadline = DateTime.now().add(waitLimit);
    var unusableAttempts = 0;
    while (true) {
      try {
        await file.create(recursive: true, exclusive: true);
        await file.writeAsString(owner, flush: true);
        return owner;
      } on FileSystemException {
        if (!await file.exists()) {
          if (++unusableAttempts > 1) return null;
          continue;
        }
        unusableAttempts = 0;
        if (DateTime.now().isAfter(deadline)) return null;
        if (await _removeIfStale(file)) continue;
        await Future<void>.delayed(pollInterval);
      }
    }
  }

  Future<bool> _removeIfStale(File file) async {
    try {
      final modified = await file.lastModified();
      if (DateTime.now().difference(modified) < staleAfter) return false;
      await file.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Future<void> _release(String owner) async {
    final file = File(path);
    try {
      if (await file.readAsString() == owner) await file.delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}
