import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class const DriverTabAvatar({
  super.key,
  required this.accountCubit,
  required this.color,
  required this.fallbackIcon,
}) extends StatelessWidget {
  final AccountCubit accountCubit;
  final Color color;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AccountCubit, AccountState, String>(
      bloc: accountCubit,
      selector: (state) => state.account.initials,
      builder: (context, initials) {
        if (initials.isEmpty) {
          return AppIcon(
            fallbackIcon,
            size: AppSize.navigationIcon,
            color: color,
          );
        }
        return Container(
          key: const ValueKey<String>('driver-profile-tab-avatar'),
          width: AppSize.navigationIcon + 2,
          height: AppSize.navigationIcon + 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: context.textStyles.labelSmall?.copyWith(
              color: color,
              fontSize: initials.length > 1 ? 9 : 11,
              fontWeight: AppFontWeight.strong,
              height: 1,
              letterSpacing: 0,
            ),
          ),
        );
      },
    );
  }
}
