import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../design.dart';
import '../../../core/utils/request_id.dart';
import '../repositories/chat_repository.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.initialQuestion});
  final String? initialQuestion;

  static const firstVisit = 'Lần khám thai đầu tiên cần chuẩn bị gì?';
  static const milestones = 'Các mốc khám thai quan trọng là khi nào?';
  static const askDoctor = 'Tôi nên hỏi bác sĩ những gì khi khám thai?';
  static const followUp = 'Tôi cần chuẩn bị gì cho lần tái khám?';
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  ChatRepository chat = ChatRepository();
  late final input = TextEditingController(text: widget.initialQuestion);
  final scroll = ScrollController();
  final turns = <(String, ChatReply?)>[];
  bool busy = false;
  String? failed;
  void moveDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients) {
      scroll.jumpTo(scroll.position.maxScrollExtent);
    }
  });
  Future<void> send({bool retry = false}) async {
    if (busy) return;
    final message = retry ? turns.last.$1 : input.text.trim();
    if (message.isEmpty) return;
    final request = retry ? failed! : newRequestId();
    final current = chat;
    setState(() {
      if (!retry) {
        turns.add((message, null));
        input.clear();
      }
      failed = null;
      busy = true;
    });
    moveDown();
    try {
      final reply = await current.send(message, requestId: request);
      if (mounted && current == chat) {
        setState(() => turns.last = (message, reply));
      }
    } catch (_) {
      if (mounted && current == chat) setState(() => failed = request);
    } finally {
      if (mounted && current == chat) {
        setState(() => busy = false);
        moveDown();
      }
    }
  }

  @override
  void dispose() {
    unawaited(chat.close());
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void reset() {
    unawaited(chat.close());
    setState(() {
      chat = ChatRepository();
      turns.clear();
      input.clear();
      input.clear();
      busy = false;
      failed = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Trợ lý Tâm An', style: AppText.section),
      actions: [
        IconButton(
          tooltip: 'Cuộc trò chuyện mới',
          onPressed: turns.isEmpty ? null : reset,
          icon: const Icon(Icons.add_comment_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Panel(
                      color: AppColors.blueSoft,
                      child: Text(
                        'Thông tin chỉ mang tính tham khảo. Trợ lý không truy cập hồ sơ cá nhân. Hãy tránh gửi thông tin định danh.',
                        style: AppText.body,
                      ),
                    ),
                    if (turns.isEmpty) ...[
                      const SizedBox(height: 28),
                      const Icon(
                        Icons.forum_outlined,
                        color: AppColors.blue,
                        size: 42,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Bạn muốn tìm hiểu điều gì?',
                        style: AppText.section,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      for (final q in const [
                        ChatScreen.firstVisit,
                        ChatScreen.milestones,
                      ].where((q) => q != widget.initialQuestion))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: OutlinedButton(
                            onPressed: () {
                              input.text = q;
                              input.selection = TextSelection.collapsed(
                                offset: q.length,
                              );
                            },
                            child: Text(q),
                          ),
                        ),
                    ],
                    for (final (question, reply) in turns) ...[
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Panel(
                          color: AppColors.blue,
                          borderColor: AppColors.blue,
                          child: Text(
                            question,
                            style: AppText.body.copyWith(
                              color: AppColors.surface,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (reply != null)
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (reply.type == 'safety_alert')
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 10),
                                  child: StatusPill(
                                    'Cần hỗ trợ khẩn cấp',
                                    tone: 'warning',
                                  ),
                                )
                              else if (reply.insufficient)
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 10),
                                  child: StatusPill('Chưa đủ căn cứ'),
                                ),
                              MarkdownBody(
                                data: reply.answer,
                                imageBuilder: (uri, title, alt) =>
                                    Text(alt ?? ''),
                                styleSheet: MarkdownStyleSheet(
                                  p: AppText.body.copyWith(height: 1.55),
                                ),
                                selectable: true,
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (busy) const LinearProgressIndicator(),
                    if (failed != null)
                      ErrorCard(
                        'Chưa nhận được phản hồi. Vui lòng thử lại hoặc mở cuộc trò chuyện mới.',
                        onRetry: () => send(retry: true),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          hintText: 'Nhập câu hỏi của bạn',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Gửi câu hỏi',
                      onPressed: busy ? null : () => send(),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
