import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';

/// Navigation icon for the account tab. Shows the passenger's photo inside a
/// ring tinted with the tab color, so the selected state still reads, and
/// falls back to [fallbackIcon] while no photo is available or it fails to
/// decode.
class ProfileTabAvatar extends StatelessWidget {
  const ProfileTabAvatar({
    super.key,
    required this.profileCubit,
    required this.color,
    required this.fallbackIcon,
  });

  final ProfileCubit profileCubit;
  final Color color;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ProfileCubit, ProfileState, (String, String)>(
      bloc: profileCubit,
      selector: (state) => (state.avatarPath.trim(), state.avatarData),
      builder: (context, avatar) {
        final (path, data) = avatar;
        final bytes = ProfileAvatar.decodeImageData(data);
        final fallback = Icon(
          fallbackIcon,
          size: AppSize.navigationIcon,
          color: color,
        );
        if (path.isEmpty && bytes == null) return fallback;

        const size = AppSize.navigationIcon + 2;
        final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context))
            .round();
        final memoryImage = bytes == null
            ? fallback
            : _memoryImage(bytes, cacheWidth, fallback);
        return Container(
          key: const ValueKey<String>('passenger-profile-tab-avatar'),
          width: size,
          height: size,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: ClipOval(
            child: path.isEmpty
                ? memoryImage
                : Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    cacheWidth: cacheWidth,
                    errorBuilder: (_, _, _) => memoryImage,
                  ),
          ),
        );
      },
    );
  }

  Widget _memoryImage(Uint8List bytes, int cacheWidth, Widget fallback) {
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
