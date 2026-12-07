import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/widgets/incoming_request_action_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'blocks pointer hits on outgoing accept/decline buttons while transitioning to awaiting assignment',
    (tester) async {
      var declined = 0;
      var withdrawn = 0;

      Widget buildBar({
        required bool awaitingAssignment,
        VoidCallback? onWithdraw,
      }) {
        return MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: IncomingRequestActionBar(
                horizontalPadding: 16,
                awaitingAssignment: awaitingAssignment,
                submittingAccept: false,
                submittingDecline: false,
                canAccept: true,
                canDecline: true,
                onAccept: () {},
                onDecline: () => declined++,
                onWithdraw: onWithdraw,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildBar(awaitingAssignment: false));
      final declineCenter = tester.getCenter(
        find.byKey(const ValueKey<String>('driver-request-decline')),
      );

      await tester.pumpWidget(buildBar(awaitingAssignment: true));
      await tester.pump(const Duration(milliseconds: 40));

      // Outgoing decline button is still fading out; tapping it must not fire.
      expect(
        find.byKey(const ValueKey<String>('driver-request-decline')),
        findsOneWidget,
      );
      await tester.tapAt(declineCenter);
      await tester.pump();
      expect(declined, 0);

      await tester.pumpWidget(
        buildBar(awaitingAssignment: true, onWithdraw: () => withdrawn++),
      );
      await tester.pump();

      // Current withdraw button stays interactive.
      await tester.tap(
        find.byKey(const ValueKey<String>('driver-request-withdraw')),
      );
      await tester.pump();
      expect(withdrawn, 1);

      await tester.pump(AppMotion.fast);
      expect(
        find.byKey(const ValueKey<String>('driver-request-decline')),
        findsNothing,
      );
    },
  );
}
