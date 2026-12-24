import 'package:design_system/design_system.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_options_panel.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_options_sub_views.dart';

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .implicitView!;
    view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
  });

  const fareResult = FareEstimate(
    baseFare: 20,
    distanceCharge: 5,
    timeCharge: 3.17,
    surgeCharge: 0,
    totalFare: 28.17,
  );

  Widget buildPanel({
    FareEstimate? result = fareResult,
    bool isLoadingFare = false,
    bool isRefreshingFare = false,
    String? fareError,
    VoidCallback? onRetryFare,
    int selectedTipAmount = 0,
    ValueChanged<int>? onTipSelected,
    FareDiscount selectedDiscount = FareDiscount.none,
    ValueChanged<FareDiscount>? onDiscountSelected,
    int passengerCount = 1,
    ValueChanged<int>? onPassengerCountChanged,
    String passengerName = 'Avery Cruz',
    String? offeredFare,
    double? totalFare,
    bool isExpanded = false,
    VoidCallback? onPageBackPressed,
    DraggableScrollableController? sheetController,
    TextEditingController? notesController,
  }) {
    final customFareController = TextEditingController(
      text: offeredFare ?? result?.totalFare.toStringAsFixed(2) ?? '',
    );
    final effectiveNotesController = notesController ?? TextEditingController();

    RideOptionsPanel buildPanelWidget(ScrollController? scrollController) {
      return RideOptionsPanel(
        passengerName: passengerName,
        pickupLabel: 'Current location',
        destinationName: 'Central Park',
        destinationAddress: '123 Main Street',
        fareResult: result,
        onBookPressed: () {},
        customFareController: customFareController,
        customFareError: null,
        isLoadingFare: isLoadingFare,
        isRefreshingFare: isRefreshingFare,
        fareError: fareError,
        onRetryFare: onRetryFare,
        onCustomFareChanged: (_) {},
        notesController: effectiveNotesController,
        onNotesChanged: (_) {},
        selectedTipAmount: selectedTipAmount,
        onTipSelected: onTipSelected ?? (_) {},
        selectedDiscount: selectedDiscount,
        onDiscountSelected: onDiscountSelected ?? (_) {},
        passengerCount: passengerCount,
        onPassengerCountChanged: onPassengerCountChanged ?? (_) {},
        totalFare: totalFare ?? result?.totalFare ?? 0,
        isExpanded: isExpanded,
        scrollController: scrollController,
        onPageBackPressed: onPageBackPressed,
      );
    }

    final panel = sheetController == null
        ? buildPanelWidget(null)
        : SizedBox.expand(
            child: DraggableScrollableSheet(
              controller: sheetController,
              expand: false,
              initialChildSize: 0.8,
              minChildSize: 0.34,
              maxChildSize: 1,
              builder: (context, scrollController) =>
                  buildPanelWidget(scrollController),
            ),
          );

    return MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(body: panel),
    );
  }

  testWidgets('shows a loading skeleton without an offer editor', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel(result: null, isLoadingFare: true));

    expect(find.byKey(const ValueKey('ride-options-loading')), findsOneWidget);
    expect(find.text('Trip Details'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Solo Ride'), findsNothing);
  });

  testWidgets('renders the whole panel as a skeleton while loading', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel(isLoadingFare: true));

    expect(find.byKey(const ValueKey('ride-options-loading')), findsOneWidget);
    expect(find.text('Trip Details'), findsNothing);
    expect(find.text('Your offer'), findsNothing);
    expect(find.text('Tip your driver'), findsNothing);
    expect(find.text('Note for driver'), findsNothing);
    expect(
      find.byKey(const ValueKey('ride-options-loading-primary-action')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('ride-options-loading-total-fare')),
      findsOneWidget,
    );
  });

  testWidgets('a fare refresh holds the booking action until it finishes', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel(isRefreshingFare: true));

    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('book-directly-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Updating fare…'), findsOneWidget);
    expect(find.text('Book'), findsNothing);
    expect(find.byKey(const ValueKey('fare-discount-trigger')), findsOneWidget);

    await tester.pumpWidget(buildPanel());
    expect(find.text('Book'), findsOneWidget);
  });

  testWidgets('a failed discount refresh closes the discount picker', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel());
    await tester.tap(find.byKey(const ValueKey('fare-discount-trigger')));
    await tester.pumpAndSettle();
    expect(find.text('Show a valid ID to your driver.'), findsOneWidget);

    await tester.pumpWidget(
      buildPanel(
        result: null,
        fareError: 'Unable to load the fare. Try again.',
        onRetryFare: () {},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Show a valid ID to your driver.'), findsNothing);
    expect(find.text('Unable to load the fare. Try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a failed refresh returns fare views to the recoverable error', (
    tester,
  ) async {
    var retryCount = 0;
    await tester.pumpWidget(buildPanel());

    final fareSummary = find.byKey(const ValueKey('fare-summary'));
    await tester.ensureVisible(fareSummary);
    await tester.tap(fareSummary);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fare-details')), findsOneWidget);

    await tester.pumpWidget(
      buildPanel(
        result: null,
        fareError: 'Unable to load the fare. Try again.',
        onRetryFare: () => retryCount++,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('fare-details')), findsNothing);
    expect(find.text('Unable to load the fare. Try again.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retryCount, 1);
  });

  testWidgets('shows a recoverable fare error without exposing providers', (
    tester,
  ) async {
    var retryCount = 0;
    await tester.pumpWidget(
      buildPanel(
        result: null,
        fareError: 'We couldn’t calculate a fare for this route.',
        onRetryFare: () => retryCount++,
      ),
    );

    expect(
      find.text('We couldn’t calculate a fare for this route.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('server'), findsNothing);

    await tester.tap(find.text('Try again'));
    expect(retryCount, 1);
  });

  testWidgets('removes the redundant solo card and visible route statistics', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel());

    expect(find.text('Pick up'), findsOneWidget);
    expect(find.text('Drop off'), findsOneWidget);
    expect(find.text('Current location'), findsOneWidget);
    expect(find.text('Central Park'), findsOneWidget);
    expect(find.text('Calculated fare'), findsNothing);
    expect(find.text('Offer'), findsOneWidget);
    expect(find.text('Tip'), findsOneWidget);
    expect(find.text('Note'), findsOneWidget);
    for (final key in [
      'custom-offer-trigger',
      'tip-trigger',
      'trip-note-trigger',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
    }
    final routeCard = find.byKey(const ValueKey('trip-summary-card'));
    for (final isPickup in [true, false]) {
      final marker = find.descendant(
        of: find.descendant(
          of: routeCard,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RouteStopMarker && widget.isPickup == isPickup,
          ),
        ),
        matching: find.byType(CustomPaint),
      );
      expect(marker, findsOneWidget);
    }
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Solo Ride'), findsNothing);
    expect(find.text('4.2 km'), findsNothing);
    expect(find.text('12 min'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Hero), findsNothing);
    expect(find.byType(HeroMode), findsNothing);
  });

  testWidgets('opens a custom offer panel and saves the offer', (tester) async {
    await tester.pumpWidget(buildPanel());

    await tester.tap(find.byKey(const ValueKey('custom-offer-trigger')));
    await tester.pumpAndSettle();

    expect(find.text('Your offer'), findsOneWidget);
    expect(find.text('Minimum ₱28.17'), findsOneWidget);
    expect(find.text('Use calculated fare'), findsNothing);
    expect(find.byKey(const ValueKey('custom-offer-input')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('custom-offer-input')),
      '40.00',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('custom-offer-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('custom-offer-input')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('custom-offer-trigger')),
        matching: find.text('₱40.00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('closes a custom offer view with the downward chevron', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel());

    await tester.tap(find.byKey(const ValueKey('custom-offer-trigger')));
    await tester.pumpAndSettle();

    expect(find.text('Your offer'), findsOneWidget);
    expect(find.byKey(const ValueKey('custom-offer-save')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('panel-back')));
    await tester.pumpAndSettle();

    expect(find.text('Your offer'), findsNothing);
  });

  testWidgets('reverts an invalid custom offer when backing out to summary', (
    tester,
  ) async {
    final offerController = TextEditingController(text: '28.17');
    String? customFareError;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: RideOptionsPanel(
              passengerName: 'Avery Cruz',
              pickupLabel: 'Current location',
              destinationName: 'Central Park',
              destinationAddress: '123 Main Street',
              fareResult: fareResult,
              onBookPressed: () {},
              customFareController: offerController,
              customFareError: customFareError,
              isLoadingFare: false,
              fareError: null,
              onRetryFare: null,
              onCustomFareChanged: (value) {
                final parsed = double.tryParse(value);
                setState(() {
                  customFareError = parsed == null || parsed < 28.17
                      ? 'Offer must be at least ₱28.17.'
                      : null;
                });
              },
              notesController: TextEditingController(),
              onNotesChanged: (_) {},
              selectedTipAmount: 0,
              onTipSelected: (_) {},
              selectedDiscount: FareDiscount.none,
              onDiscountSelected: (_) {},
              passengerCount: 1,
              onPassengerCountChanged: (_) {},
              totalFare: double.tryParse(offerController.text) ?? 28.17,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('custom-offer-trigger')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('custom-offer-input')),
      '10',
    );
    await tester.pump();
    expect(customFareError, isNotNull);

    await tester.tap(find.byKey(const ValueKey('panel-back')));
    await tester.pumpAndSettle();

    expect(offerController.text, '28.17');
    expect(customFareError, isNull);
    final bookButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('book-directly-button')),
    );
    expect(bookButton.onPressed, isNotNull);
  });

  testWidgets('opens a dedicated trip note editor instead of an inline field', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel());

    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('trip-note-trigger')));
    await tester.pumpAndSettle();

    final noteInput = find.byKey(const ValueKey('trip-note-input'));
    expect(noteInput, findsOneWidget);
    await tester.enterText(noteInput, 'Meet me at the side entrance.');
    await tester.tap(find.byKey(const ValueKey('trip-note-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('trip-note-input')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('trip-note-trigger')),
        matching: find.text('Meet me at the side entrance.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'enforces 160 character limit on pickup note input and clamps preset additions',
    (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(buildPanel(notesController: controller));

      await tester.tap(find.byKey(const ValueKey('trip-note-trigger')));
      await tester.pumpAndSettle();

      final noteInput = find.byKey(const ValueKey('trip-note-input'));
      final longNote = 'A' * 200;
      await tester.enterText(noteInput, longNote);
      await tester.pumpAndSettle();

      expect(controller.text.length, 160);

      await tester.tap(find.text('Wait at lobby'));
      await tester.pumpAndSettle();

      expect(controller.text.length, 160);
    },
  );

  testWidgets('toggles note presets on and off', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(buildPanel(notesController: controller));

    await tester.tap(find.byKey(const ValueKey('trip-note-trigger')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wait at lobby'));
    await tester.tap(find.text('Have luggage'));
    await tester.pump();
    expect(controller.text, 'Wait at lobby. Have luggage');

    await tester.tap(find.text('Wait at lobby').last);
    await tester.pump();
    expect(controller.text, 'Have luggage');
  });

  testWidgets('removes punctuated note presets without stray punctuation', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(buildPanel(notesController: controller));

    await tester.tap(find.byKey(const ValueKey('trip-note-trigger')));
    await tester.pumpAndSettle();

    final noteInput = find.byKey(const ValueKey('trip-note-input'));
    await tester.enterText(noteInput, 'Wait at lobby.');
    await tester.pump();
    await tester.tap(find.text('Wait at lobby'));
    await tester.pump();
    expect(controller.text, isEmpty);

    await tester.enterText(noteInput, 'Wait at lobby. Call on arrival.');
    await tester.pump();
    await tester.tap(find.text('Call on arrival'));
    await tester.pump();
    expect(controller.text, 'Wait at lobby.');

    await tester.tap(find.text('Have luggage'));
    await tester.pump();
    expect(controller.text, 'Wait at lobby. Have luggage');
  });

  test('keeps free note text when toggling presets', () {
    expect(
      RideNoteSubView.togglePreset('Gate 3.5 near the ramp', 'Have luggage'),
      'Gate 3.5 near the ramp. Have luggage',
    );
    expect(
      RideNoteSubView.togglePreset(
        'Gate 3.5 near the ramp. Have luggage',
        'Have luggage',
      ),
      'Gate 3.5 near the ramp',
    );
    expect(
      RideNoteSubView.hasPreset('Please wait at lobby gate', 'Wait at lobby'),
      isFalse,
    );
  });

  testWidgets('shows a dynamic passenger and transparent fare calculation', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel(offeredFare: '35.00', totalFare: 35));

    final fareSummary = find.byKey(const ValueKey('fare-summary'));
    await tester.ensureVisible(fareSummary);
    await tester.tap(fareSummary);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('fare-details')), findsOneWidget);
    expect(find.text('Avery Cruz'), findsOneWidget);
    expect(find.text('Base fare'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Calculated fare'), findsOneWidget);
    expect(find.text('Custom offer adjustment'), findsOneWidget);
    expect(find.text('+₱6.83'), findsOneWidget);
    expect(find.text('No tip added'), findsOneWidget);
    expect(find.text('Pick up'), findsNothing);
    expect(find.text('Drop off'), findsNothing);
    expect(find.text('Not now'), findsNothing);
    expect(
      tester.widget<Padding>(find.byKey(const ValueKey('fare-details'))),
      isA<Padding>(),
    );

    await tester.tap(find.byTooltip('Back to trip summary'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fare-details')), findsNothing);
    expect(find.byKey(const ValueKey('trip-summary-card')), findsOneWidget);
  });

  testWidgets('selects a fare discount from the discount view', (tester) async {
    var selectedDiscount = FareDiscount.none;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => buildPanel(
          selectedDiscount: selectedDiscount,
          onDiscountSelected: (discount) =>
              setState(() => selectedDiscount = discount),
        ),
      ),
    );

    expect(find.text('Discount'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fare-discount-trigger')));
    await tester.pumpAndSettle();

    expect(find.text('Fare discount'), findsOneWidget);
    expect(find.text('Show a valid ID to your driver.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('fare-discount-senior')));
    await tester.pump();
    expect(selectedDiscount, FareDiscount.senior);

    await tester.tap(find.byKey(const ValueKey('discount-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Fare discount'), findsNothing);
    expect(find.text('Senior'), findsOneWidget);
  });

  testWidgets('itemizes the airport pickup and declared discount', (
    tester,
  ) async {
    const adjustedFare = FareEstimate(
      baseFare: 20,
      distanceCharge: 15,
      timeCharge: 0,
      surgeCharge: 0,
      airportSurcharge: 4,
      fareDiscount: 4,
      totalFare: 35,
    );
    await tester.pumpWidget(
      buildPanel(result: adjustedFare, selectedDiscount: FareDiscount.pwd),
    );

    final fareSummary = find.byKey(const ValueKey('fare-summary'));
    await tester.ensureVisible(fareSummary);
    await tester.tap(fareSummary);
    await tester.pumpAndSettle();

    expect(find.text('Time'), findsNothing);
    expect(find.text('Airport pickup'), findsOneWidget);
    expect(find.text('+₱4.00'), findsOneWidget);
    expect(find.text('PWD discount'), findsOneWidget);
    expect(find.text('-₱4.00'), findsOneWidget);
  });

  testWidgets('selects a tip from the tip view', (tester) async {
    var selectedTip = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => buildPanel(
          selectedTipAmount: selectedTip,
          onTipSelected: (amount) => setState(() => selectedTip = amount),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('tip-trigger')));
    await tester.pumpAndSettle();

    expect(find.text('Tip your driver'), findsOneWidget);
    expect(find.text('Your driver gets the full tip.'), findsOneWidget);

    await tester.tap(find.text('₱20'));
    await tester.pump();
    expect(selectedTip, 20);

    expect(find.text('Add a tip'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tip-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Tip your driver'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tip-trigger')),
        matching: find.text('₱20.00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shrinks the sheet during dismissal without a lingering panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildPanel());
    final panel = find.byKey(const ValueKey('ride-options-panel'));
    final summaryHeight = tester.getSize(panel).height;

    await tester.tap(find.byKey(const ValueKey('fare-summary')));
    await tester.pumpAndSettle();
    final detailsHeight = tester.getSize(panel).height;
    expect(detailsHeight, greaterThan(summaryHeight));
    expect(find.byIcon(AppIcons.arrowLeft), findsOneWidget);

    await tester.tap(find.byTooltip('Back to trip summary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getSize(panel).height, lessThan(detailsHeight));
    expect(tester.getSize(panel).height, greaterThan(summaryHeight));

    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, closeTo(summaryHeight, 0.1));
    expect(find.byKey(const ValueKey('fare-details')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'keeps note actions reachable above the keyboard on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(buildPanel());

      final note = find.byKey(const ValueKey('trip-note-trigger'));
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      await tester.tap(note);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('trip-note-input')));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('trip-note-save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('trip-note-input')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('renders anchored book directly action and trip summary', (
    tester,
  ) async {
    await tester.pumpWidget(buildPanel());

    expect(find.byKey(const ValueKey('book-directly-button')), findsOneWidget);
    expect(find.text('Book'), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-summary-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('total-fare-amount')), findsOneWidget);

    for (final key in const [
      'custom-offer-trigger',
      'tip-trigger',
      'trip-note-trigger',
    ]) {
      final ink = tester.widget<InkWell>(find.byKey(ValueKey(key)));
      expect(ink.enableFeedback, isFalse);
      expect(ink.splashFactory, NoSplash.splashFactory);
      expect(
        ink.overlayColor?.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(
        ink.overlayColor?.resolve({WidgetState.focused}),
        isNot(Colors.transparent),
      );
    }

    final bookButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('book-directly-button')),
    );
    expect(bookButton.style?.enableFeedback, isFalse);
    expect(bookButton.style?.splashFactory, NoSplash.splashFactory);
  });

  testWidgets('exposes Fare details semantic tap only when fare is valid', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(buildPanel(offeredFare: '5'));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Fare details'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );

    await tester.pumpWidget(buildPanel());
    tester.semantics.tap(find.semantics.byLabel('Fare details'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fare-details')), findsOneWidget);

    semantics.dispose();
  });

  testWidgets('keeps option tiles equal width with a discount and note set', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      buildPanel(
        selectedDiscount: FareDiscount.student,
        notesController: TextEditingController(text: 'Blue gate'),
      ),
    );

    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Blue gate'), findsOneWidget);
    final widths = [
      for (final key in const [
        'custom-offer-trigger',
        'tip-trigger',
        'fare-discount-trigger',
        'trip-note-trigger',
      ])
        tester.getSize(find.byKey(ValueKey(key))).width,
    ];
    expect(widths.toSet(), hasLength(1));
  });

  group('passengers', () {
    final add = find.byKey(const ValueKey('passenger-count-add'));
    final remove = find.byKey(const ValueKey('passenger-count-remove'));

    VoidCallback? actionOf(WidgetTester tester, Finder button) => tester
        .widget<IconButton>(
          find.descendant(of: button, matching: find.byType(IconButton)),
        )
        .onPressed;

    testWidgets('starts at one person and adds another', (tester) async {
      int? chosen;
      await tester.pumpWidget(
        buildPanel(onPassengerCountChanged: (count) => chosen = count),
      );

      expect(find.text('1 person'), findsOneWidget);
      expect(actionOf(tester, remove), isNull);

      await tester.tap(add);
      expect(chosen, 2);
    });

    testWidgets('stops at five people', (tester) async {
      int? chosen;
      await tester.pumpWidget(
        buildPanel(
          passengerCount: 5,
          onPassengerCountChanged: (count) => chosen = count,
        ),
      );

      expect(find.text('5 people'), findsOneWidget);
      expect(actionOf(tester, add), isNull);

      await tester.tap(remove);
      expect(chosen, 4);
    });

    testWidgets('keeps the booking action in view on a short phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildPanel(passengerCount: 3));
      await tester.pumpAndSettle();

      final book = find.byKey(const ValueKey('book-directly-button'));
      expect(book.hitTestable(), findsOneWidget);
      final note = find.byKey(const ValueKey('trip-note-trigger'));
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      expect(note.hitTestable(), findsOneWidget);
      expect(book.hitTestable(), findsOneWidget);
    });

    testWidgets('leaves room for the route on a short phone', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildPanel());
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('ride-options-panel'));
      expect(tester.getSize(panel).height, lessThanOrEqualTo(640 - 144));
    });

    testWidgets('shows every option at once on a common phone', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildPanel());
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, 0);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(buildPanel(passengerCount: 3));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
    });
  });
}
