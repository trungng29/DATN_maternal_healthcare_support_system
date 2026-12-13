import 'package:flutter/material.dart';
import 'package:maternal_health_care/design.dart';

class FlowPage extends StatelessWidget {
  const FlowPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.actions = const [],
    this.onRefresh,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final Future<void> Function()? onRefresh;
  Widget _content() => ListView(
    physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
    children: children,
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.section),
          if (subtitle != null) Text(subtitle!, style: AppText.small),
        ],
      ),
      actions: actions,
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: onRefresh == null
              ? _content()
              : AppRefreshIndicator(onRefresh: onRefresh!, child: _content()),
        ),
      ),
    ),
  );
}
