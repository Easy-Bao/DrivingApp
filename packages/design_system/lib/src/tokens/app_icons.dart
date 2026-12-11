import 'package:flutter/widgets.dart';

abstract final class AppIcons {
  static const String fontFamily = 'AppIcons';
  static const String fontPackage = 'design_system';

  static const IconData account = IconData(
    0xe000,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData activity = IconData(
    0xe001,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData flag = IconData(
    0xe002,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData home = IconData(
    0xe003,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData inbox = IconData(
    0xe004,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData locate = IconData(
    0xe005,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData pickup = IconData(
    0xe006,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData pin = IconData(
    0xe007,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData pinFilled = IconData(
    0xe008,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData route = IconData(
    0xe009,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );
  static const IconData tuktuk = IconData(
    0xe00a,
    fontFamily: fontFamily,
    fontPackage: fontPackage,
  );

  static const Map<String, IconData> all = {
    'account': account,
    'activity': activity,
    'flag': flag,
    'home': home,
    'inbox': inbox,
    'locate': locate,
    'pickup': pickup,
    'pin': pin,
    'pin_filled': pinFilled,
    'route': route,
    'tuktuk': tuktuk,
  };
}
