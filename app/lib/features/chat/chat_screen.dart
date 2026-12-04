import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/message.dart';
import '../../data/providers.dart';
import 'widgets/message_composer.dart';
import 'widgets/message_list.dart';

/// ルームのグループチャット。
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  Message? _replyTo;
  String? _lastSeenMessageId;

  void _markAsRead() =>
      ref.read(chatRepositoryProvider).markAsRead(widget.roomId).ignore();

  @override
  Widget build(BuildContext context) {
    // 開いている間に届いたメッセージも既読にする
    ref.listen(messagesProvider(widget.roomId), (_, next) {
      final latest = next.value?.lastOrNull;
      if (latest != null && latest.id != _lastSeenMessageId) {
        _lastSeenMessageId = latest.id;
        _markAsRead();
      }
    });
    final textTheme = Theme.of(context).textTheme;
    final room = ref.watch(roomProvider(widget.roomId)).value;
    final memberCount = ref.watch(roomMembersProvider(widget.roomId)).value?.length;
    final messages = ref.watch(messagesProvider(widget.roomId));
    final myId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              room?.name ?? '',
              style: textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (memberCount != null)
              Text('$memberCount人', style: textTheme.labelSmall),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'ルーム情報',
            icon: const Icon(Icons.more_horiz_rounded),
            onPressed: () => context.push(AppRoutes.roomInfo(widget.roomId)),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: switch (messages) {
              AsyncData(:final value) when value.isEmpty => const Center(
                child: EmptyState(
                  icon: Icons.waving_hand_outlined,
                  title: 'メッセージはまだありません',
                  message: '最初のひとことを送ってみよう。',
                ),
              ),
              AsyncData(:final value) => MessageList(
                messages: value,
                myUserId: myId,
                onReply: (message) => setState(() => _replyTo = message),
              ),
              AsyncError(:final error) => ErrorView(
                error: error,
                onRetry: () => ref.invalidate(messagesProvider(widget.roomId)),
              ),
              _ => const LoadingView(),
            },
          ),
          MessageComposer(
            roomId: widget.roomId,
            replyTo: _replyTo,
            onCancelReply: () => setState(() => _replyTo = null),
            onSent: () => setState(() => _replyTo = null),
          ),
        ],
      ),
    );
  }
}
