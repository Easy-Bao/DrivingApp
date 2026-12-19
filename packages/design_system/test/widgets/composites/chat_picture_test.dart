import 'dart:convert';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _pixel = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
  ),
);

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('cached bytes draw on the first frame with upload progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(ChatPicture(load: () => _pixel, isSending: true)),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a failed load offers a retry that loads again', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      _host(
        ChatPicture(
          load: () {
            attempts++;
            return attempts == 1
                ? Future<Uint8List>.error(StateError('offline'))
                : Future<Uint8List>.value(_pixel);
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Tap to retry'), findsOneWidget);

    await tester.tap(find.text('Tap to retry'));
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('the viewer opens with a close button and double tap zoom', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Center(
          child: ChatPicture(load: () => _pixel, heroTag: 'chat-picture-1'),
        ),
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.byType(ChatPicture));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.byType(ChatPictureViewer), findsOneWidget);
    expect(find.text('Photo'), findsOneWidget);

    final viewer = find.byType(InteractiveViewer);
    await tester.tap(viewer);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(viewer);
    await tester.pumpAndSettle();
    final zoomed = tester.widget<InteractiveViewer>(viewer);
    expect(zoomed.transformationController!.value.getMaxScaleOnAxis(), 2.5);
    expect(zoomed.panEnabled, isTrue);

    await tester.tap(
      find.byKey(const ValueKey<String>('chat-picture-viewer-close')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatPictureViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging the photo down closes the viewer', (tester) async {
    await tester.pumpWidget(_host(ChatPicture(load: () => _pixel)));
    await tester.runAsync(() async {
      await tester.tap(find.byType(ChatPicture));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.byType(ChatPictureViewer), findsOneWidget);

    await tester.drag(find.byType(InteractiveViewer), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPictureViewer), findsOneWidget);

    await tester.drag(find.byType(InteractiveViewer), const Offset(0, 220));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPictureViewer), findsNothing);
  });
}
