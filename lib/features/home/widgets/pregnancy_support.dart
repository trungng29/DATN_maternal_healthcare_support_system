import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/guide_config.dart';
import '../../../design.dart';
import '../../chat/views/chat_screen.dart';
import 'overview_cards.dart';

class PregnancySupport extends StatelessWidget {
  const PregnancySupport({super.key, required this.questions});
  final List<String> questions;

  Future<void> _openGuide(BuildContext context) async {
    final uri = pregnancyGuideUri();
    if (uri == null) {
      showAppMessage(
        context,
        'Cẩm nang chưa được cấu hình trên phiên bản này.',
      );
      return;
    }
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The device may not have a browser or allow external links.
    }
    if (context.mounted) {
      showAppMessage(
        context,
        'Không thể mở cẩm nang. Hãy kiểm tra trình duyệt của bạn.',
      );
    }
  }

  void _chat(BuildContext context, [String? question]) => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => ChatScreen(initialQuestion: question)),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const OverviewHeader('Đồng hành cùng bạn'),
      Panel(
        padding: EdgeInsets.zero,
        color: AppColors.blueSoft,
        borderColor: AppColors.blueSoft,
        child: InkWell(
          onTap: () => _openGuide(context),
          child: Stack(
            children: [
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: .32,
                    heightFactor: 1,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.elliptical(46, 105),
                      ),
                      child: Image.asset(
                        'assets/guide/pregnancy-7089337.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(.1, .1),
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
              FractionallySizedBox(
                widthFactor: .67,
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 14, 5, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cẩm nang thai kỳ', style: AppText.section),
                      const SizedBox(height: 5),
                      Text(
                        'Tìm hiểu sự thay đổi của mẹ và bé qua từng tuần.',
                        style: AppText.small.copyWith(
                          color: AppColors.brandSlate,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Xem trên web',
                              style: AppText.label.copyWith(
                                color: AppColors.blue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.north_east_rounded,
                            size: 16,
                            color: AppColors.blue,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            InkWell(
              onTap: () => _chat(context),
              child: const Padding(
                padding: EdgeInsets.fromLTRB(13, 12, 13, 12),
                child: Row(
                  children: [
                    IconTile(Icons.forum_outlined, size: 34),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hỏi trợ lý Tâm An',
                        style: AppText.cardTitle,
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.blue,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            for (final question in questions) ...[
              const Divider(
                height: 1,
                color: AppColors.border,
                indent: 14,
                endIndent: 14,
              ),
              InkWell(
                onTap: () => _chat(context, question),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          question,
                          style: AppText.body.copyWith(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
