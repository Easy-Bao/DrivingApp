import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_state.dart';
import 'package:passenger/src/features/home/presentation/widgets/home_header.dart';

class _MockHomeCubit extends Mock implements HomeCubit {}

void main() {
  Future<void> show(
    WidgetTester tester, {
    double textScale = 1,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = _MockHomeCubit();
    when(() => cubit.state).thenReturn(const HomeState());
    when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 844),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: BlocProvider<HomeCubit>.value(
              value: cubit,
              child: HomeHeader(
                horizontalPadding: AppLayout.pagePadding,
                onSearchTap: () {},
                onRetryLocation: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('parks a vehicle above the search bar', (tester) async {
    await show(tester, width: 320);
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(find.byType(AppVehiclePicture)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(Hero)).dy),
    );
  });

  testWidgets('gives the whole row to the title at large text sizes', (
    tester,
  ) async {
    await show(tester, textScale: 2, width: 320);
    expect(tester.takeException(), isNull);
    expect(find.byType(AppVehiclePicture), findsNothing);
    expect(find.text('Where to today?'), findsOneWidget);
  });
}
