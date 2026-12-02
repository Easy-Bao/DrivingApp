import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/retained_map.dart';

final class _CountingRetention extends RetainedMap<String> {
  @override
  Widget buildView(String config) => _CountingView(label: config);
}

class _CountingView extends StatefulWidget {
  const _CountingView({required this.label});

  final String label;

  @override
  State<_CountingView> createState() => _CountingViewState();
}

class _CountingViewState extends State<_CountingView> {
  @override
  Widget build(BuildContext context) => Text(widget.label);
}

void main() {
  testWidgets('keeps one view alive across route visits and parks it', (
    tester,
  ) async {
    final retention = _CountingRetention();
    addTearDown(retention.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: RetainedMapParking(
          retention: retention,
          child: const Scaffold(body: Text('Home')),
        ),
      ),
    );

    Future<void> openPicker(String label) async {
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: RetainedMapPresenter<String>(
              retention: retention,
              config: label,
              parkedConfig: 'parked',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await openPicker('first');
    expect(find.text('first'), findsOneWidget);
    expect(retention.isPresenting, isTrue);
    final firstState = tester.state(find.byType(_CountingView));

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(retention.isPresenting, isFalse);
    expect(
      tester.state(find.byType(_CountingView, skipOffstage: false)),
      same(firstState),
    );
    expect(find.text('parked', skipOffstage: false), findsOneWidget);

    await openPicker('second');
    expect(find.text('second'), findsOneWidget);
    expect(tester.state(find.byType(_CountingView)), same(firstState));
  });
}
