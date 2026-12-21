import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class const ProtectedScreen({super.key, required this.child})
    extends StatefulWidget {
  final Widget child;

  @override
  State<ProtectedScreen> createState() => _ProtectedScreenState();
}

class _ProtectedScreenState extends State<ProtectedScreen> {
  static const _channel = MethodChannel('easyride/driver_alerts');
  static int _openScreens = 0;

  @override
  void initState() {
    super.initState();
    _openScreens++;
    if (_openScreens == 1) unawaited(_setProtected(true));
  }

  @override
  void dispose() {
    _openScreens--;
    if (_openScreens == 0) unawaited(_setProtected(false));
    super.dispose();
  }

  static Future<void> _setProtected(bool isProtected) async {
    try {
      await _channel.invokeMethod<void>('setScreenProtected', isProtected);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
