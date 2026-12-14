final class AccountAuthEndpoints._() {
  static const String login = '/api/v1/auth/login';
  static const String register = '/api/v1/auth/register';
  static const String requestOtp = '/api/v1/auth/driver/otp';
  static const String verifyOtp = '/api/v1/auth/driver/verify-otp';
  static const String forgotPassword = '/api/v1/auth/driver/forgot-password';
  static const String verifyResetOtp = '/api/v1/auth/driver/verify-reset-otp';
  static const String resetPassword = '/api/v1/auth/driver/reset-password';
}
