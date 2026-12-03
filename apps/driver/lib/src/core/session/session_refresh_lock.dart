import 'dart:io';

import 'package:foundation/foundation.dart';

/// The lock both driver isolates take before refreshing the session.
///
/// The app and its background location service share the stored refresh
/// token. Without one lock, both could rotate the same token at once, and the
/// server would treat the second use as token theft and end the session.
FileRefreshLock driverSessionRefreshLock() =>
    FileRefreshLock('${Directory.systemTemp.path}/driver_session_refresh.lock');
