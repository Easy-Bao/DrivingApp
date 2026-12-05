import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:chat/src/domain/entities/chat_connection_state.dart';
import 'package:foundation/foundation.dart';

abstract class ChatRemoteDataSource {
  Future<void> connect(Uri chatServiceUri, {String? token});

  void sendMessage(String messagePayload);

  void sendTypingStatus(bool isTyping);

  Future<void> disconnect();

  Stream<String> get eventStream;

  Stream<ChatConnectionState> get connectionStateStream =>
      const Stream<ChatConnectionState>.empty();

  bool get isConnected;

  Future<void> dispose();
}

class ChatRemoteDataSourceImpl({
  FutureOr<String?> Function()? tokenProvider,
  Future<String?> Function()? refreshTokenProvider,
  NetworkAvailabilityCoordinator? networkAvailability,
  math.Random? random,
  Future<WebSocket> Function(Uri, {Map<String, String>? headers}) openSocket =
      openWebSocket,
}) implements ChatRemoteDataSource {
  static const _maximumReconnectAttempt = 6;
  static const _maxPendingMessages = 100;

  WebSocket? _chatWebSocket;
  bool _disposed = false;
  bool _shouldReconnect = false;
  Uri? _chatServiceUri;
  String? _token;
  final FutureOr<String?> Function()? _tokenProvider = tokenProvider;
  final Future<String?> Function()? _refreshTokenProvider =
      refreshTokenProvider;
  final NetworkAvailabilityCoordinator? _networkAvailability =
      networkAvailability;
  final math.Random _random = random ?? math.Random();
  final _openSocket = openSocket;
  int _connectionVersion = 0;
  int _reconnectAttempt = 0;
  Timer? _reconnectTimer;
  final List<String> _pendingChatMessages = <String>[];
  StreamSubscription<dynamic>? _socketSubscription;
  StreamSubscription<NetworkAvailabilityStatus>? _networkSubscription;
  final StreamController<String> _chatEventStreamController =
      StreamController<String>.broadcast();
  final StreamController<ChatConnectionState> _connectionStateController =
      StreamController<ChatConnectionState>.broadcast();

  @override
  Stream<String> get eventStream => _chatEventStreamController.stream;

  @override
  Stream<ChatConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  @override
  bool get isConnected {
    final socket = _chatWebSocket;
    return socket != null && socket.readyState == WebSocket.open;
  }

  @override
  Future<void> connect(Uri chatServiceUri, {String? token}) async {
    if (_disposed) {
      throw StateError('Chat transport has been disposed.');
    }
    if (_chatServiceUri != chatServiceUri) {
      _pendingChatMessages.clear();
      _chatServiceUri = chatServiceUri;
    }
    final disconnecting = _stopConnection();
    final version = _connectionVersion;
    await disconnecting;
    if (_disposed) {
      throw StateError('Chat transport has been disposed.');
    }
    if (version != _connectionVersion) return;
    _shouldReconnect = true;
    _token = token;
    _reconnectAttempt = 0;
    _ensureNetworkMonitoring();
    await _openConnection(reportFailure: true);
  }

  @override
  void sendMessage(String messagePayload) {
    if (_disposed) {
      throw StateError('Chat connection is unavailable.');
    }
    final socket = _chatWebSocket;
    if (socket == null || socket.readyState != WebSocket.open) {
      _enqueuePending(messagePayload);
      return;
    }
    try {
      socket.add(messagePayload);
    } catch (_) {
      _enqueuePending(messagePayload);
    }
  }

  @override
  void sendTypingStatus(bool isTyping) {
    final socket = _chatWebSocket;
    if (_disposed || socket == null || socket.readyState != WebSocket.open) {
      throw StateError('Chat connection is unavailable.');
    }
    socket.add(jsonEncode({'type': 'typing', 'is_typing': isTyping}));
  }

  @override
  Future<void> disconnect() {
    _pendingChatMessages.clear();
    _chatServiceUri = null;
    return _stopConnection();
  }

  Future<void> _stopConnection() async {
    _shouldReconnect = false;
    final version = ++_connectionVersion;
    _cancelReconnectTimer();
    await _disconnectSocket();
    if (version == _connectionVersion) {
      _emitConnectionState(const ChatDisconnected());
    }
  }

  Future<void> _disconnectSocket() async {
    final socket = _chatWebSocket;
    _chatWebSocket = null;
    final cancellation = Future<void>.sync(() => _socketSubscription?.cancel());
    _socketSubscription = null;
    try {
      await cancellation;
    } catch (_) {}
    await _closeSocket(socket);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await disconnect();
    await _networkSubscription?.cancel();
    _networkSubscription = null;
    await _chatEventStreamController.close();
    await _connectionStateController.close();
  }

  void _ensureNetworkMonitoring() {
    final network = _networkAvailability;
    if (network == null || _networkSubscription != null) return;
    var wasUnavailable = network.status.isConnectionUnavailable;
    _networkSubscription = network.changes.listen((status) {
      final recovered = wasUnavailable && !status.isConnectionUnavailable;
      wasUnavailable = status.isConnectionUnavailable;
      if (!recovered || _reconnectTimer == null) return;
      _cancelReconnectTimer();
      unawaited(_openConnection(reportFailure: false));
    });
  }

  bool _isCurrent(int version) =>
      _shouldReconnect && !_disposed && version == _connectionVersion;

  Future<void> _openConnection({required bool reportFailure}) async {
    final uri = _chatServiceUri;
    if (!_shouldReconnect || _disposed || uri == null) return;

    final coordinator = _networkAvailability;
    if (coordinator != null &&
        coordinator.status == NetworkAvailabilityStatus.unavailable &&
        !reportFailure) {
      _scheduleReconnect();
      return;
    }

    final connectionVersion = _connectionVersion;
    _emitConnectionState(ChatConnecting(_reconnectAttempt));

    try {
      final token = _tokenProvider == null
          ? _token
          : await _tokenProvider.call();
      if (!_isCurrent(connectionVersion)) return;

      final socket = await _openSocket(
        uri,
        headers: token == null || token.trim().isEmpty
            ? null
            : {'Authorization': 'Bearer ${token.trim()}'},
      );

      if (!_isCurrent(connectionVersion)) {
        await _closeSocket(socket);
        return;
      }

      _chatWebSocket = socket;
      _reconnectAttempt = 0;
      _emitConnectionState(const ChatConnected());
      _socketSubscription = socket.listen(
        (event) {
          if (!_disposed &&
              !_chatEventStreamController.isClosed &&
              event is String) {
            _chatEventStreamController.add(event);
          }
        },
        onError: (Object error) {
          if (!_disposed && !_chatEventStreamController.isClosed) {
            _chatEventStreamController.addError(
              StateError('Chat transport failed.'),
            );
          }
          _handleSocketDisconnect(socket);
        },
        onDone: () => _handleSocketDisconnect(socket),
      );
      _flushPendingChatMessages();
    } catch (error, stackTrace) {
      if (!_isCurrent(connectionVersion)) return;
      if (isWebSocketAuthenticationRejection(error)) {
        try {
          await _refreshTokenProvider?.call();
        } catch (_) {}
      }
      if (!_isCurrent(connectionVersion)) return;
      _scheduleReconnect();
      if (reportFailure) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    }
  }

  void _enqueuePending(String payload) {
    if (_pendingChatMessages.length >= _maxPendingMessages) {
      _pendingChatMessages.removeAt(0);
    }
    _pendingChatMessages.add(payload);
  }

  void _handleSocketDisconnect(WebSocket socket) {
    if (!identical(_chatWebSocket, socket)) return;
    unawaited(_disconnectSocket());
    _scheduleReconnect();
  }

  Future<void> _closeSocket(WebSocket? socket) async {
    try {
      await socket?.close();
    } catch (_) {}
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect || _disposed || _reconnectTimer != null) return;

    _reconnectAttempt = (_reconnectAttempt + 1).clamp(
      1,
      _maximumReconnectAttempt,
    );
    final baseSeconds = 1 << (_reconnectAttempt - 1);
    final jitterFactor = 0.8 + (_random.nextDouble() * 0.4);
    final delay = Duration(
      milliseconds: (baseSeconds * 1000 * jitterFactor).round(),
    );
    _emitConnectionState(ChatDisconnected(reconnectIn: delay));
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      unawaited(_openConnection(reportFailure: false));
    });
  }

  void _flushPendingChatMessages() {
    final socket = _chatWebSocket;
    if (socket == null || socket.readyState != WebSocket.open) return;
    while (_pendingChatMessages.isNotEmpty) {
      final payload = _pendingChatMessages.first;
      try {
        socket.add(payload);
        _pendingChatMessages.removeAt(0);
      } catch (_) {
        return;
      }
    }
  }

  void _emitConnectionState(ChatConnectionState state) {
    if (!_disposed && !_connectionStateController.isClosed) {
      _connectionStateController.add(state);
    }
  }
}
