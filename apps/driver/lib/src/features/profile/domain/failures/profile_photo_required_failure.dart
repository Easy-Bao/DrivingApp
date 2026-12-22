import 'package:foundation/foundation.dart';

final class ProfilePhotoRequiredFailure extends BusinessRuleFailure {
  const ProfilePhotoRequiredFailure()
    : super('Add your profile photo to go online.');

  static const String code = 'profile_photo_required';
}
