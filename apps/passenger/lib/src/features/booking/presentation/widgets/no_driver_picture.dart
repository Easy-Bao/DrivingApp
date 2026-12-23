import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const NoDriverPicture({super.key}) extends StatelessWidget {
  static const _vehicleWidth = 56.0;
  static const _badgeSize = 20.0;
  static const _greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 0.55, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return ExcludeSemantics(
      child: AppEntranceTransition(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ColorFiltered(
              colorFilter: _greyscale,
              child: AppVehiclePicture.of('baobao', width: _vehicleWidth),
            ),
            PositionedDirectional(
              end: -4,
              bottom: -4,
              child: Container(
                width: _badgeSize,
                height: _badgeSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 2),
                ),
                child: AppIcon(
                  AppIcons.close,
                  size: 9,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
