import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_state.dart';
import 'package:passenger/src/features/home/presentation/widgets/home_sections.dart';

class _MockHomeCubit extends Mock implements HomeCubit {}

void main() {
  Future<void> show(
    WidgetTester tester,
    HomeState state,
    VoidCallback onRetry,
  ) {
    final cubit = _MockHomeCubit();
    when(() => cubit.state).thenReturn(state);
    when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: BlocProvider<HomeCubit>.value(
            value: cubit,
            child: HomePickupStatus(onRetry: onRetry),
          ),
        ),
      ),
    );
  }

  testWidgets('shows where the ride starts', (tester) async {
    await show(
      tester,
      const HomeState(currentAddress: '12 Rizal St, Makati'),
      () {},
    );

    expect(find.text('Pickup: 12 Rizal St, Makati'), findsOneWidget);
  });

  testWidgets('shows a location error with a way to try again', (tester) async {
    var retries = 0;
    await show(
      tester,
      const HomeState(locationErrorMessage: 'Turn on location to continue.'),
      () => retries++,
    );

    expect(find.text('Turn on location to continue.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });
}
