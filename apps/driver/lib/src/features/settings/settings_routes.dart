abstract final class SettingsRoutes {
  /// Every settings page lives under this path and works without location
  /// access, so a driver who denied it can still read the legal pages or
  /// delete their account.
  static const String pathPrefix = 'account/settings/';

  static const String terms = 'DriverTermsOfService';
  static const String termsPath = '${pathPrefix}terms';
  static const String privacy = 'DriverPrivacyPolicy';
  static const String privacyPath = '${pathPrefix}privacy';
  static const String help = 'DriverHelpAndSupport';
  static const String helpPath = '${pathPrefix}help';
  static const String changePassword = 'DriverChangePassword';
  static const String changePasswordPath = '${pathPrefix}security/password';
  static const String deleteAccount = 'DriverDeleteAccount';
  static const String deleteAccountPath =
      '${pathPrefix}security/delete-account';
}
