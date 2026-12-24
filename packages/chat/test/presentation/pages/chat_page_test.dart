import 'dart:async';
import 'dart:convert';

import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class MockRepository extends Mock implements ChatRepository {}

class MockFactory extends Mock implements ChatRepositoryFactory {}

Uri _buildTestChatUri(String roomId) =>
    Uri.parse('ws://localhost:8080/api/v1/chat/ws?roomId=$roomId');

void main() {
  testWidgets('camera and photo file actions open the matching image source', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    registerFallbackValue(Uint8List(0));
    final repository = MockRepository();
    final factory = MockFactory();
    when(() => factory.create(currentUserId: '7')).thenReturn(repository);
    when(() => repository.fetchPeer('ride-1'))
        .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
    when(() => repository.initializeChatRoom(roomId: 'ride-1'))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: _buildTestChatUri('ride-1'),
        token: null,
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1'))
        .thenAnswer((_) async => const Ok(ChatMessagePage(messages: [])));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    final sources = <int>[];
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'pickImage') {
        sources.add((call.arguments as Map)['source'] as int);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: ChatPage(
          roomId: 'ride-1',
          userId: '7',
          chatRepositoryFactory: factory,
          chatUriBuilder: _buildTestChatUri,
          config: ChatPageConfig.passenger,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Take photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attach photo file'));
    await tester.pumpAndSettle();
    expect(sources, [0, 1]);
    verifyNever(
      () => repository.sendImage(
        any(),
        any(),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    );

    final cameraButton = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Take photo',
      ),
    );
    expect(cameraButton.style?.enableFeedback, isFalse);
    expect(cameraButton.style?.splashFactory, NoSplash.splashFactory);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  for (final scenario in [
    'allowed',
    'denied',
    'missing phone',
    'expired',
    'dialer unavailable',
    'lookup failed',
  ]) {
    testWidgets('chat call action: $scenario', (tester) async {
      final repository = MockRepository();
      final factory = MockFactory();
      var lookups = 0;
      var launches = 0;
      String? launchedUrl;
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'launch') {
          launches++;
          launchedUrl = (call.arguments as Map)['url'] as String;
          return scenario != 'dialer unavailable';
        }
        return false;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      when(() => factory.create(currentUserId: '7')).thenReturn(repository);
      when(() => repository.fetchPeer('ride-1')).thenAnswer((_) async {
        lookups++;
        if (scenario == 'lookup failed' && lookups > 1) {
          return const Err(NetworkFailure('Unable to load trip contact.'));
        }
        return Ok(
          ChatPeer(
            name: 'Alex',
            phone: scenario == 'missing phone' ? '' : '+639000000000',
            contactAllowed:
                scenario != 'denied' && !(scenario == 'expired' && lookups > 1),
          ),
        );
      });
      when(() => repository.initializeChatRoom(roomId: 'ride-1')).thenAnswer(
        (_) async => const Err(NetworkFailure('Unable to connect.')),
      );
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: ChatPage(
            roomId: 'ride-1',
            userId: '7',
            chatRepositoryFactory: factory,
            chatUriBuilder: _buildTestChatUri,
            config: ChatPageConfig.driver,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byTooltip('Call passenger');
      if (scenario == 'denied' || scenario == 'missing phone') {
        expect(action, findsNothing);
        expect(lookups, 1);
      } else {
        expect(
          find.ancestor(of: action, matching: find.byType(AppBar)),
          findsOneWidget,
        );
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(lookups, 2);
        expect(
          launches,
          scenario == 'expired' || scenario == 'lookup failed' ? 0 : 1,
        );
        if (launches > 0) expect(launchedUrl, 'tel:+639000000000');
        if (scenario == 'expired') {
          expect(action, findsNothing);
          expect(
            find.text('Calling is no longer available for this trip.'),
            findsOneWidget,
          );
        }
        if (scenario == 'lookup failed') {
          expect(find.text('Unable to load trip contact.'), findsOneWidget);
        }
        if (scenario == 'dialer unavailable') {
          expect(
            find.text('Unable to open the dialer. Try again.'),
            findsOneWidget,
          );
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  for (final accessDenied in [true, false]) {
    testWidgets(
      accessDenied
          ? 'shows the centered empty conversation label without a retry button'
          : 'keeps connection errors and retry available',
      (tester) async {
        final repository = MockRepository();
        final factory = MockFactory();
        when(() => factory.create(currentUserId: '7')).thenReturn(repository);
        when(() => repository.fetchPeer('ride-1'))
            .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
        when(() => repository.initializeChatRoom(roomId: 'ride-1')).thenAnswer(
          (_) async => accessDenied
              ? const Err(
                  ServerFailure.withStatusCode(
                    'This is not available for your account.',
                    403,
                  ),
                )
              : const Err(NetworkFailure('Unable to connect.')),
        );
        when(() => repository.terminateChatConnection())
            .thenAnswer((_) async => const Ok(null));
        when(() => repository.dispose()).thenAnswer((_) async {});
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.main,
            home: ChatPage(
              roomId: 'ride-1',
              userId: '7',
              chatRepositoryFactory: factory,
              chatUriBuilder: _buildTestChatUri,
              config: ChatPageConfig.driver,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('This is not available for your account.'),
          findsNothing,
        );
        expect(
          find.text('Try again'),
          accessDenied ? findsNothing : findsOneWidget,
        );
        expect(
          find.text('Check your internet and try again.'),
          accessDenied ? findsNothing : findsOneWidget,
        );
        final emptyLabel = find.text('No messages yet');
        expect(emptyLabel, accessDenied ? findsOneWidget : findsNothing);
        if (accessDenied) {
          expect(
            find.ancestor(of: emptyLabel, matching: find.byType(AppEmptyView)),
            findsOneWidget,
          );
          expect(
            find.text('Send a message to start the conversation.'),
            findsNothing,
          );
        }
        verifyNever(() => repository.fetchRoomMessages(any()));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('closed history shows pictures, driver details, and ended flag', (
    tester,
  ) async {
    final repository = MockRepository();
    final factory = MockFactory();
    final picture = Uint8List.fromList(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      ),
    );
    when(() => factory.create(currentUserId: '7')).thenReturn(repository);
    when(() => repository.initializeChatRoom(roomId: 'ride-1'))
        .thenAnswer((_) async => const Err(ChatRoomLockedFailure()));
    when(() => repository.fetchPeer('ride-1')).thenAnswer(
      (_) async => const Ok(
        ChatPeer(
          id: '8',
          name: 'Alex Driver',
          plate: 'ABC 123',
          vehicle: 'Motorcycle',
        ),
      ),
    );
    when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
      (_) async => Ok(
        ChatMessagePage(
          messages: [
            ChatMessage(
              id: 'text',
              text: 'Previous conversation',
              senderId: '8',
              isFromPeer: true,
              createdAt: DateTime.utc(2026),
            ),
            ChatMessage(
              id: 'picture',
              text: '',
              imageKey: 'private-picture',
              senderId: '8',
              isFromPeer: true,
              createdAt: DateTime.utc(2026, 1, 1, 0, 1),
            ),
          ],
        ),
      ),
    );
    when(() => repository.fetchImage('ride-1', 'picture'))
        .thenAnswer((_) async => Ok(picture));
    when(() => repository.markRead('ride-1', 'picture'))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    var shown = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: ChatPage(
          onShown: () => shown++,
          peerAvatarBuilder: (peerId, initials) =>
              Tooltip(message: 'photo of $peerId', child: initials),
          roomId: 'ride-1',
          userId: '7',
          chatRepositoryFactory: factory,
          chatUriBuilder: _buildTestChatUri,
          config: ChatPageConfig.passenger,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Previous conversation'), findsOneWidget);
    expect(find.byTooltip('photo of 8'), findsOneWidget);
    expect(shown, 1);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(shown, 2);
    expect(find.text('No messages yet'), findsNothing);
    expect(find.text('This conversation has ended'), findsOneWidget);
    expect(find.text('Chat is closed for this trip.'), findsOneWidget);
    expect(find.byType(ChatEndedFooter), findsOneWidget);
    expect(find.text('Alex Driver'), findsOneWidget);
    expect(find.text('ABC 123 · Motorcycle'), findsOneWidget);
    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(ChatPicture),
        matching: find.byType(ClipRRect),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byType(ChatPicture),
        matching: find.byType(DecoratedBox),
      ),
      findsNothing,
    );

    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Take photo'), findsNothing);
    expect(find.byTooltip('Attach photo file'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('returning to a chat after its time shows it as closed', (
    tester,
  ) async {
    final repository = MockRepository();
    final factory = MockFactory();
    var chatEnded = false;
    when(() => factory.create(currentUserId: '7')).thenReturn(repository);
    when(() => repository.fetchPeer('ride-1'))
        .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
    when(() => repository.initializeChatRoom(roomId: 'ride-1')).thenAnswer(
      (_) async =>
          chatEnded ? const Err(ChatRoomLockedFailure()) : const Ok(null),
    );
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: _buildTestChatUri('ride-1'),
        token: null,
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1'))
        .thenAnswer((_) async => const Ok(ChatMessagePage(messages: [])));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: ChatPage(
          roomId: 'ride-1',
          userId: '7',
          chatRepositoryFactory: factory,
          chatUriBuilder: _buildTestChatUri,
          config: ChatPageConfig.passenger,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatComposer), findsOneWidget);

    chatEnded = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(find.byType(ChatComposer), findsNothing);
    expect(find.byType(ChatEndedFooter), findsOneWidget);
    expect(find.text('Chat is closed for this trip.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'keeps disconnected composer hint single-line on narrow viewports',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ChatComposer(
                controller: controller,
                canSendMessage: false,
                isConnected: false,
                isSendingImage: false,
                onChanged: (_) {},
                onSend: () {},
                onCameraPressed: () {},
                onGalleryPressed: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.hintText, 'Reconnecting…');
      expect(field.decoration?.hintMaxLines, 1);
      expect(tester.getSize(find.byType(TextField)).height, lessThan(52));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a sent message animates in once and survives its echo', (
    tester,
  ) async {
    final repository = MockRepository();
    final factory = MockFactory();
    final events = StreamController<Result<ChatEvent, Failure>>();
    addTearDown(events.close);
    when(() => factory.create(currentUserId: '7')).thenReturn(repository);
    when(() => repository.fetchPeer('ride-1'))
        .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
    when(() => repository.initializeChatRoom(roomId: 'ride-1'))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: _buildTestChatUri('ride-1'),
        token: null,
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1'))
        .thenAnswer((_) async => const Ok(ChatMessagePage(messages: [])));
    var sentLabel = '';
    when(
      () => repository.sendChatMessage(
        any(),
        roomId: any(named: 'roomId'),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    ).thenAnswer((invocation) async {
      sentLabel = invocation.namedArguments[#clientMessageId] as String;
      return const Ok(null);
    });
    when(() => repository.sendTypingStatus(any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: ChatPage(
          roomId: 'ride-1',
          userId: '7',
          chatRepositoryFactory: factory,
          chatUriBuilder: _buildTestChatUri,
          config: ChatPageConfig.driver,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Near the gate');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    final transition = find.byType(AppChatMessageTransition);
    expect(transition, findsOneWidget);
    final entering = tester.widget<FadeTransition>(
      find
          .descendant(of: transition, matching: find.byType(FadeTransition))
          .first,
    );
    expect(entering.opacity.value, lessThan(1));
    final bubbleState = tester.state(transition);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );

    events.add(
      Ok(
        ChatMessageReceived(
          ChatMessage(
            id: 'server-1',
            clientMessageId: sentLabel,
            text: 'Near the gate',
            senderId: '7',
            isFromPeer: false,
            createdAt: DateTime.now(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Near the gate'), findsOneWidget);
    expect(tester.state(transition), same(bubbleState));
    expect(tester.takeException(), isNull);
  });
}
