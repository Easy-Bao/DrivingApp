import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class const VehiclePhotoHeader({
  super.key,
  required this.vehicleType,
  required this.onAddPhoto,
}) extends StatelessWidget {
  final String? vehicleType;
  final VoidCallback? onAddPhoto;

  @override
  Widget build(BuildContext context) {
    final state =
        context.watch<VehiclePhotoCubit?>()?.state ?? const VehiclePhotoState();
    final photo = state.photo;
    final colors = context.colorScheme;
    final caption = Text(
      'Your registered service vehicle',
      textAlign: TextAlign.center,
      style: context.textStyles.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );
    if (photo == null) {
      return Column(
        children: [
          AppVehiclePicture.of(vehicleType, width: 148) ??
              const AppIconTile(AppIcons.carFront, size: 72),
          const SizedBox(height: AppSpacing.md),
          caption,
          if (state.isNeeded && onAddPhoto != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              key: const ValueKey<String>('driver-vehicle-add-photo'),
              onPressed: onAddPhoto,
              style: AppQuietInteraction.outlinedButtonStyle(context),
              child: const Text('Add vehicle photo'),
            ),
          ],
        ],
      );
    }
    final cacheWidth = (560 * MediaQuery.devicePixelRatioOf(context)).round();
    return Column(
      children: [
        Semantics(
          image: true,
          label: 'Your vehicle',
          child: ClipRRect(
            key: const ValueKey<String>('driver-vehicle-photo'),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ColoredBox(
                color: colors.surfaceContainerHighest,
                child: Image.memory(
                  photo,
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth > 0 ? cacheWidth : null,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const Center(
                    child: AppIconTile(AppIcons.carFront, size: 72),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        caption,
      ],
    );
  }
}
