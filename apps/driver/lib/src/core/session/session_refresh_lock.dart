import 'dart:io';

import 'package:foundation/foundation.dart';

/// Shared by UI and background isolates to serialize refresh-token rotation.
FileRefreshLock driverSessionRefreshLock() =>
    FileRefreshLock('${Directory.systemTemp.path}/driver_session_refresh.lock');
