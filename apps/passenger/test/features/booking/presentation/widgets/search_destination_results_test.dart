import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/search_destination_results.dart';

void main() {
  Widget host({
    required ScrollController scrollController,
    required bool hasQuery,
    double keyboardInset = 0,
    String? errorMessage,
  }) {
    return MaterialApp(
      theme: AppTheme.main,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          viewInsets: EdgeInsets.only(bottom: keyboardInset),
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: SearchDestinationResults(
            places: const <Place>[],
            hasQuery: hasQuery,
            isLoading: false,
            isLoadingMoreNearby: false,
            bottomPadding: 0,
            scrollController: scrollController,
            drivingDistances: const <String, double>{},
            drivingDistanceRequests: const <String>{},
            onPlaceSelected: (_) {},
            errorMessage: errorMessage,
            onRetry: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('shifts empty search results upward when a query is entered', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(scrollController: controller, hasQuery: true));
    await tester.pumpAndSettle();

    final emptyView = tester.widget<AppEmptyView>(find.byType(AppEmptyView));
    final padding = emptyView.padding.resolve(TextDirection.ltr);
    expect(emptyView.alignment, Alignment.topCenter);
    expect(padding.top, AppSize.emptyStateKeyboardTopPadding);
  });

  testWidgets('centers nearby empty state when the keyboard is closed', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(scrollController: controller, hasQuery: false),
    );
    await tester.pumpAndSettle();

    final emptyView = tester.widget<AppEmptyView>(find.byType(AppEmptyView));
    final padding = emptyView.padding.resolve(TextDirection.ltr);
    expect(emptyView.alignment, Alignment.center);
    expect(padding.top, AppSpacing.xxl);
  });

  testWidgets('shifts nearby empty state upward when the keyboard is open', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(scrollController: controller, hasQuery: false, keyboardInset: 300),
    );
    await tester.pumpAndSettle();

    final emptyView = tester.widget<AppEmptyView>(find.byType(AppEmptyView));
    final padding = emptyView.padding.resolve(TextDirection.ltr);
    expect(emptyView.alignment, Alignment.topCenter);
    expect(padding.top, AppSize.emptyStateKeyboardTopPadding);
  });

  testWidgets('shifts search errors upward when a query is entered', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        scrollController: controller,
        hasQuery: true,
        errorMessage: 'Search failed. Try again.',
      ),
    );
    await tester.pumpAndSettle();

    final errorView = tester.widget<AppRetryErrorView>(
      find.byType(AppRetryErrorView),
    );
    final padding = errorView.padding?.resolve(TextDirection.ltr);
    expect(errorView.alignment, Alignment.topCenter);
    expect(padding?.top, AppSize.emptyStateKeyboardTopPadding);
  });
}
