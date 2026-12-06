import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_tab_avatar.dart';

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

final _onePixelPng = AvatarImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
  version: 1,
);

void main() {
  late _MockProfileCubit profileCubit;

  setUp(() => profileCubit = _MockProfileCubit());

  Future<void> pumpAvatar(WidgetTester tester, ProfileState state) async {
    when(() => profileCubit.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Center(
          child: ProfileTabAvatar(
            profileCubit: profileCubit,
            color: Colors.black,
            fallbackIcon: LucideIcons.user,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the tab icon while the passenger has no photo', (
    tester,
  ) async {
    await pumpAvatar(tester, const ProfileState(name: 'Ana'));

    expect(find.byIcon(LucideIcons.user), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-tab-avatar')),
      findsNothing,
    );
  });

  testWidgets('shows the passenger photo once the profile has one', (
    tester,
  ) async {
    await pumpAvatar(tester, ProfileState(name: 'Ana', avatar: _onePixelPng));

    expect(
      find.byKey(const ValueKey<String>('passenger-profile-tab-avatar')),
      findsOneWidget,
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(LucideIcons.user), findsNothing);
  });
}
