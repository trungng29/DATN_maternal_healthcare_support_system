import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/viewmodels/view_model.dart';
import '../../../core/widgets/flow_page.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  bool busy = false;
  AppStore get store => widget.store;
  Future<void> run([Future<void> Function()? task]) async {
    if (busy || !mounted) return;
    setState(() => busy = true);
    try {
      await task?.call();
      if (!mounted) return;
      await store.reloadPatient();
    } catch (e) {
      if (mounted) showAppMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([EmergencyContact? contact]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ContactEditor(store: store, contact: contact),
      ),
    );
    if (saved == true && mounted) await run();
  }

  Future<void> remove(EmergencyContact contact) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa người liên hệ?'),
        content: Text('Xóa ${contact.name} khỏi danh sách liên hệ khẩn cấp?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Quay lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await run(
        () => store.dependencies.patients.removeContact(
          store.patient!.id,
          contact.id,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.profile,
    builder: (context, _) {
      final p = store.patient;
      if (p == null) return const SizedBox.shrink();
      return FlowPage(
        title: 'Liên hệ khẩn cấp',
        onRefresh: () async {
          await run();
        },
        children: [
          if (busy) const LinearProgressIndicator(),
          for (final c in p.contacts)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (c == p.contacts.first)
                      const StatusPill('Ưu tiên liên hệ'),
                    const SizedBox(height: 6),
                    Text(c.name, style: AppText.section),
                    Text(
                      '${c.relationship} · ${displayPhone(c.phone)}',
                      style: AppText.body,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      children: [
                        if (c != p.contacts.first)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => run(
                                    () => store.dependencies.patients.reorder(
                                      p.id,
                                      [
                                        c.id,
                                        ...p.contacts
                                            .where((i) => i != c)
                                            .map((i) => i.id),
                                      ],
                                    ),
                                  ),
                            child: const Text('Đặt ưu tiên'),
                          ),
                        TextButton(
                          onPressed: busy ? null : () => edit(c),
                          child: const Text('Chỉnh sửa'),
                        ),
                        TextButton(
                          onPressed: busy ? null : () => remove(c),
                          child: const Text('Xóa'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          AppButton(
            'Thêm người liên hệ',
            icon: Icons.add,
            onPressed: busy ? null : () => edit(),
          ),
        ],
      );
    },
  );
}

class _ContactEditor extends StatefulWidget {
  const _ContactEditor({required this.store, this.contact});
  final AppStore store;
  final EmergencyContact? contact;
  @override
  State<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<_ContactEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.contact?.name),
      relation = TextEditingController(text: widget.contact?.relationship),
      phone = TextEditingController(
        text: localPhone(widget.contact?.phone ?? ''),
      );
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    relation.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.store.dependencies.patients.saveContact(
        widget.store.patient!.id,
        id: widget.contact?.id,
        name: name.text,
        phone: phone.text,
        relationship: relation.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        showAppMessage(context, errorMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Form(
      key: form,
      child: FlowPage(
        title: widget.contact == null
            ? 'Thêm người liên hệ'
            : 'Sửa người liên hệ',
        children: [
          for (final (controller, label) in [
            (name, 'Họ và tên'),
            (relation, 'Mối quan hệ'),
            (phone, 'Số điện thoại'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                controller: controller,
                enabled: !busy,
                keyboardType: controller == phone
                    ? TextInputType.phone
                    : TextInputType.text,
                decoration: InputDecoration(labelText: label),
                validator: (v) {
                  if ((v ?? '').trim().isEmpty) {
                    return 'Vui lòng điền thông tin.';
                  }
                  if (controller == phone &&
                      !RegExp(r'^(0|\+84)\d{9}$')
                          .hasMatch(v!.replaceAll(RegExp(r'\s'), ''))) {
                    return 'Số điện thoại chưa hợp lệ.';
                  }
                  return null;
                },
              ),
            ),
          AppButton('Lưu liên hệ', loading: busy, onPressed: save),
        ],
      ),
    ),
  );
}
