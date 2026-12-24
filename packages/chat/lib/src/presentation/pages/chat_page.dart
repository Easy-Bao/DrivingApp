import 'dart:async';

import 'package:chat/src/data/repositories/chat_repository_factory.dart';
import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:chat/src/presentation/bloc/chat_cubit.dart';
import 'package:chat/src/presentation/bloc/chat_state.dart';
import 'package:chat/src/presentation/chat_page_config.dart';
import 'package:chat/src/presentation/utils/chat_message_grouping.dart';
import 'package:chat/src/presentation/widgets/chat_composer.dart';
import 'package:chat/src/presentation/widgets/chat_header.dart';
import 'package:chat/src/presentation/widgets/chat_message_bubble.dart';
import 'package:chat/src/presentation/widgets/chat_quick_replies.dart';
import 'package:chat/src/presentation/widgets/chat_status_widgets.dart';
import 'package:chat/src/presentation/widgets/chat_typing_row.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef ChatWebSocketUriBuilder = Uri Function(String roomId);
typedef ChatPeerAvatarBuilder = Widget Function(String peerId, Widget initials);

class const ChatPage({
  super.key,
  required this.roomId,
  required this.userId,
  required this.chatRepositoryFactory,
  required this.chatUriBuilder,
  required this.config,
  this.peerId,
  this.peerName,
  this.token,
  this.peerAvatarBuilder,
  this.onShown,
  this.onBack,
  this.onContactSupport,
}) extends StatefulWidget {
  final String roomId;
  final String userId;
  final String? peerId;
  final String? peerName;
  final String? token;
  final ChatPeerAvatarBuilder? peerAvatarBuilder;
  final ChatRepositoryFactory chatRepositoryFactory;
  final ChatWebSocketUriBuilder chatUriBuilder;
  final ChatPageConfig config;

  /// Called when the chat opens and when the app returns to it.
  final VoidCallback? onShown;
  final VoidCallback? onBack;
  final VoidCallback? onContactSupport;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with WidgetsBindingObserver {
  static const _maxImageBytes = 5 * 1024 * 1024;
  static const _olderPageThreshold = 400.0;

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final ChatCubit _chatCubit;
  Timer? _typingStopTimer;
  bool _isTyping = false;
  bool _isPickingImage = false;
  bool _isCalling = false;
  final Set<String> _knownMessageKeys = {};
  final Set<String> _enteringMessageKeys = {};
  bool _messagesSeeded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController
      ..addListener(_markVisibleMessagesRead)
      ..addListener(_loadOlderNearTop);

    final currentRoomId = widget.roomId.trim();
    final currentUserId = widget.userId.trim();
    if (currentRoomId.isEmpty) {
      throw ArgumentError('Room ID must be supplied and cannot be empty.');
    }
    if (currentUserId.isEmpty) {
      throw ArgumentError('User ID must be supplied and cannot be empty.');
    }

    widget.onShown?.call();
    _chatCubit = ChatCubit(
      currentUserId: currentUserId,
      chatRepository: widget.chatRepositoryFactory.create(
        currentUserId: currentUserId,
      ),
    );
    unawaited(_connectChat(currentRoomId));
  }

  Future<void> _connectChat(String roomId) async {
    final initialized = await _chatCubit.initializeChatRoom(roomId: roomId);
    if (!initialized || !mounted) return;
    final realtimeUri = widget.chatUriBuilder(roomId);
    await _chatCubit.connectToChatRoom(
      roomId: roomId,
      chatUri: realtimeUri,
      token: widget.token,
    );
  }

  Future<void> _retryConnection() => _connectChat(widget.roomId.trim());

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_markVisibleMessagesRead)
      ..removeListener(_loadOlderNearTop);
    _typingStopTimer?.cancel();
    _isTyping = false;
    unawaited(_chatCubit.close());
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendDraft() => _send(_messageController.text, isDraft: true);

  Future<void> _send(String text, {bool isDraft = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (isDraft) _messageController.clear();
    unawaited(HapticFeedback.lightImpact());
    _scrollToLatest();
    unawaited(_stopTyping());
    final sent = await _chatCubit.sendMessage(trimmed);
    if (!mounted || sent || !isDraft) return;
    final shownAsFailed = _chatCubit.state.messages.any(
      (message) =>
          message.text == trimmed &&
          message.deliveryStatus == ChatMessageDeliveryStatus.failed,
    );
    if (!shownAsFailed && _messageController.text.isEmpty) {
      _messageController.text = text;
    }
  }

  Future<void> _retryMessage(ChatMessage message) async {
    _scrollToLatest();
    await _chatCubit.retryMessage(message);
  }

  void _onDraftChanged(String value) {
    final canSendMessage =
        _chatCubit.state.isConnected && !_chatCubit.state.isRoomLocked;
    if (!canSendMessage || value.trim().isEmpty) {
      unawaited(_stopTyping());
      return;
    }

    if (!_isTyping) {
      _isTyping = true;
      unawaited(_chatCubit.updateTypingStatus(true));
    }
    _typingStopTimer?.cancel();
    _typingStopTimer = Timer(const Duration(milliseconds: 1200), () {
      unawaited(_stopTyping());
    });
  }

  Future<void> _stopTyping() async {
    _typingStopTimer?.cancel();
    _typingStopTimer = null;
    if (!_isTyping) return;
    _isTyping = false;
    await _chatCubit.updateTypingStatus(false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) widget.onShown?.call();
    _markVisibleMessagesRead();
    unawaited(_chatCubit.closeIfTripChatEnded());
  }

  void _markVisibleMessagesRead() {
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true ||
        !_scrollController.hasClients ||
        _scrollController.position.extentBefore > 1) {
      return;
    }
    unawaited(_chatCubit.markVisibleMessagesRead());
  }

  /// The list is reversed, so the space after the viewport is older history.
  void _loadOlderNearTop() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > _olderPageThreshold ||
        !_chatCubit.state.hasOlderMessages) {
      return;
    }
    unawaited(_chatCubit.loadOlderMessages());
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickingImage || _chatCubit.state.isSendingImage) return;
    _isPickingImage = true;
    try {
      final picture = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (picture == null || !mounted) return;
      if (await picture.length() > _maxImageBytes) {
        if (!mounted) return;
        AppSnackBar.show(
          context,
          'Choose a picture up to 5 MB.',
          isError: true,
        );
        return;
      }
      final bytes = await picture.readAsBytes();
      if (!mounted) return;
      await _stopTyping();
      if (!mounted) return;
      _scrollToLatest();
      await _chatCubit.sendImage(bytes);
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(
          context,
          'Unable to select picture. Try again.',
          isError: true,
        );
      }
    } finally {
      _isPickingImage = false;
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels <= position.minScrollExtent) return;
      if (AppMotion.reduceMotion(context)) {
        _scrollController.jumpTo(position.minScrollExtent);
        return;
      }
      unawaited(
        _scrollController.animateTo(
          position.minScrollExtent,
          duration: AppMotion.medium,
          curve: AppMotion.easeOut,
        ),
      );
    });
  }

  void _trackEnteringMessages(List<ChatMessage> messages) {
    if (!_messagesSeeded) {
      if (messages.isEmpty) return;
      _messagesSeeded = true;
      for (final message in messages) {
        _knownMessageKeys.add(message.displayKey);
        if (message.deliveryStatus == ChatMessageDeliveryStatus.sending) {
          _enteringMessageKeys.add(message.displayKey);
        }
      }
      return;
    }
    for (final message in messages) {
      if (_knownMessageKeys.add(message.displayKey)) {
        _enteringMessageKeys.add(message.displayKey);
      }
    }
  }

  Future<void> _callPeer() async {
    if (_isCalling) return;
    setState(() => _isCalling = true);
    String? error;
    try {
      final result = await _chatCubit.resolveCallPhone();
      if (!mounted) return;
      final phone = switch (result) {
        Err(:final failure) => () {
          error = failure.message;
          return null;
        }(),
        Ok(:final value) => value,
      };
      if (phone != null && !await launchUrl(Uri(scheme: 'tel', path: phone))) {
        error = 'Unable to open the dialer. Try again.';
      }
    } catch (_) {
      error = 'Unable to start the call. Try again.';
    } finally {
      if (mounted) {
        setState(() => _isCalling = false);
        if (error case final errorMessage?) {
          AppSnackBar.show(context, errorMessage, isError: true);
        }
      }
    }
  }

  void _handleBack() {
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
      return;
    }
    unawaited(Navigator.of(context).maybePop());
  }

  Widget _buildMessageList({
    required ChatState state,
    required String peerName,
    required bool canSendMessage,
  }) {
    final messages = state.messages;
    const typingOffset = 1;
    int messageIndexFor(int index) =>
        messages.length - 1 - (index - typingOffset);

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount:
          messages.length +
          typingOffset +
          (state.isLoadingOlderMessages ? 1 : 0),
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        if (key.value == _typingRowKey) return 0;
        final index = messages.lastIndexWhere(
          (message) => message.displayKey == key.value,
        );
        return index < 0 ? null : messages.length - 1 - index + typingOffset;
      },
      itemBuilder: (context, index) {
        if (index < typingOffset) {
          return ChatTypingRow(
            key: const ValueKey<String>(_typingRowKey),
            isVisible: state.isPeerTyping,
            peerName: peerName,
          );
        }
        if (index >= messages.length + typingOffset) {
          return const Padding(
            key: ValueKey<String>(_olderPageRowKey),
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  semanticsLabel: 'Loading older messages',
                ),
              ),
            ),
          );
        }
        final messageIndex = messageIndexFor(index);
        final message = messages[messageIndex];
        final older = messageIndex > 0 ? messages[messageIndex - 1] : null;
        final newer = messageIndex < messages.length - 1
            ? messages[messageIndex + 1]
            : null;
        return ChatMessageBubble(
          key: ValueKey<String>(message.displayKey),
          message: message,
          isFirstInGroup: older == null || !continuesChatGroup(older, message),
          isLastInGroup: newer == null || !continuesChatGroup(message, newer),
          showsDay:
              older == null ||
              !isSameChatDay(older.createdAt, message.createdAt),
          isOutgoing: message.senderId == widget.userId,
          animate: _enteringMessageKeys.remove(message.displayKey),
          onLoadImage: _chatCubit.loadImage,
          onRetry: canSendMessage
              ? () => unawaited(_retryMessage(message))
              : null,
        );
      },
    );
  }

  static const _typingRowKey = 'chat-typing';
  static const _olderPageRowKey = 'chat-older-page';

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);

    return BlocProvider<ChatCubit>.value(
      value: _chatCubit,
      child: BlocConsumer<ChatCubit, ChatState>(
        listenWhen: (previous, current) =>
            previous.messages != current.messages,
        listener: (_, _) => WidgetsBinding.instance.addPostFrameCallback(
          (_) => _markVisibleMessagesRead(),
        ),
        builder: (context, state) {
          final messages = state.messages;
          _trackEnteringMessages(messages);
          final canSendMessage = state.canSendMessage;
          final peerName = state.peer?.name.isNotEmpty == true
              ? state.peer!.name
              : widget.peerName ?? widget.config.defaultPeerName;

          final peerId = state.peer?.id.isNotEmpty == true
              ? state.peer!.id
              : widget.peerId?.trim() ?? '';
          final avatarBuilder = widget.peerAvatarBuilder;

          return Scaffold(
            backgroundColor: context.canvasColor,
            appBar: AppBar(
              backgroundColor: context.canvasColor,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              leading: Center(
                child: IconButton(
                  onPressed: _handleBack,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  padding: EdgeInsets.zero,
                  style: AppQuietInteraction.iconButtonStyle(
                    colors,
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                  ),
                  icon: AppIcon(
                    AppIcons.arrowLeft,
                    color: colors.onSurface,
                    size: 19,
                  ),
                ),
              ),
              titleSpacing: 0,
              actions: [
                if (state.peer?.canCall == true && !state.isAccessDenied)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: IconButton.filledTonal(
                      tooltip: widget.config.callTooltip,
                      onPressed: _isCalling ? null : _callPeer,
                      style:
                          IconButton.styleFrom(
                            backgroundColor: colors.surfaceContainerHigh,
                            foregroundColor: colors.onSurface,
                            enableFeedback: false,
                            splashFactory: NoSplash.splashFactory,
                          ).copyWith(
                            overlayColor: AppQuietInteraction.focusOverlay(
                              colors.primary,
                            ),
                          ),
                      icon: _isCalling
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onSurface,
                              ),
                            )
                          : const AppIcon(AppIcons.phone, size: 19),
                    ),
                  ),
              ],
              title: ChatHeader(
                name: peerName,
                vehicle: state.peer?.vehicleLabel ?? '',
                avatarBuilder: avatarBuilder == null || peerId.isEmpty
                    ? null
                    : (initials) => avatarBuilder(peerId, initials),
                isPeerTyping: state.isPeerTyping,
                isReconnecting:
                    !state.isConnected &&
                    !state.isRoomLocked &&
                    messages.isNotEmpty,
              ),
            ),
            body: Column(
              children: [
                Divider(height: 1, color: hairline),
                AnimatedSize(
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  alignment: Alignment.topCenter,
                  child:
                      state.errorMessage != null &&
                          !state.isAccessDenied &&
                          !state.isRoomLocked &&
                          messages.isNotEmpty
                      ? ChatConnectionErrorBanner(
                          message: state.errorMessage!,
                          onRetry: () => unawaited(_retryConnection()),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                Expanded(
                  child: messages.isEmpty && !state.isPeerTyping
                      ? ChatEmptyState(
                          state: state,
                          onRetry: () => unawaited(_retryConnection()),
                        )
                      : _buildMessageList(
                          state: state,
                          peerName: peerName,
                          canSendMessage: canSendMessage,
                        ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _messageController,
                  builder: (context, draft, _) {
                    final visible =
                        canSendMessage &&
                        state.errorMessage == null &&
                        draft.text.isEmpty;
                    return AnimatedSize(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      child: visible
                          ? Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: ChatQuickReplies(
                                replies: widget.config.quickReplies,
                                onSelected: (reply) => unawaited(_send(reply)),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    );
                  },
                ),
                if (state.isRoomLocked)
                  ChatEndedFooter(
                    reasonMessage: state.lockReasonMessage,
                    onContactSupport: widget.onContactSupport,
                  )
                else
                  ChatComposer(
                    controller: _messageController,
                    canSendMessage: canSendMessage,
                    isConnected: state.isConnected,
                    isSendingImage: state.isSendingImage,
                    hintText: 'Message $peerName',
                    onChanged: _onDraftChanged,
                    onSend: () => unawaited(_sendDraft()),
                    onCameraPressed: () =>
                        unawaited(_pickImage(ImageSource.camera)),
                    onGalleryPressed: () =>
                        unawaited(_pickImage(ImageSource.gallery)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
