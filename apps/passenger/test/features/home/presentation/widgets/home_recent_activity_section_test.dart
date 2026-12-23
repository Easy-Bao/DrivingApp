import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/home/presentation/widgets/home_sections.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';

class _RideHistory extends MockBloc<RideHistoryEvent, RideHistoryState>
    implements RideHistoryBloc {}

void main() {
  testWidgets('shows the offline picture while there is no connection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = _RideHistory();
    var retries = 0;
    whenListen(
      history,
      const Stream<RideHistoryState>.empty(),
      initialState: const RideHistoryError(
        message: 'Check your internet and try again.',
        failureKind: RideHistoryFailureKind.connection,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusScope(
          isUnavailable: true,
          child: Scaffold(
            body: BlocProvider<RideHistoryBloc>.value(
              value: history,
              child: Align(
                child: SizedBox(
                  width: 312,
                  height: 268,
                  child: HomeRecentActivitySection(
                    isAuthenticated: true,
                    onRideTap: (_) {},
                    onRetry: () => retries++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.offline,
    );
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Check your internet and try again.'), findsOneWidget);
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });
}
