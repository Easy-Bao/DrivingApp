import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/search_destination_bar.dart';

void main() {
  testWidgets('names its icon buttons for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = TextEditingController(text: 'Mall');
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    var backTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SearchDestinationBar(
            expandProgress: 1,
            mapPinFadeAnimation: kAlwaysCompleteAnimation,
            collapsedControlsFadeAnimation: kAlwaysDismissedAnimation,
            searchController: controller,
            focusNode: focusNode,
            onBackTap: () => backTaps++,
            onOpenMapPin: () {},
            onClearSearch: () {},
          ),
        ),
      ),
    );

    expect(find.semantics.byLabel('Back'), findsOne);
    expect(find.semantics.byLabel('Pick on map'), findsOne);
    tester.semantics.tap(find.semantics.byLabel('Back'));
    expect(backTaps, 1);
    semantics.dispose();
  });
}
