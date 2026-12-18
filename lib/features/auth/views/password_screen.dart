import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/viewmodels/view_model.dart';
import '../../../core/widgets/flow_page.dart';

String? resetToken(String value) {
  final text = value.trim();
  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme) {
    if (!['https', 'http'].contains(uri.scheme) ||
        !['/reset-password', '/dat-lai-mat-khau'].contains(uri.path)) {
      return null;
    }
    final token = uri.queryParameters['token'];
    return token == null || token.isEmpty ? null : token;
  }
  return text.isEmpty || RegExp(r'[\s/?#]').hasMatch(text) ? null : text;
}

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key, required this.store, this.recovery = false});
  final AppStore store;
  final bool recovery;
  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final form = GlobalKey<FormState>();
  final old = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    old.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    final store = widget.store;
    try {
      if (widget.recovery) {
        await store.dependencies.auth.resetPassword(
          resetToken(old.text)!,
          password.text,
        );
      } else {
        await store.dependencies.auth.changePassword(old.text, password.text);
      }
      if (!mounted) return;
      showAppMessage(context, 'Đã cập nhật mật khẩu. Vui lòng đăng nhập lại.');
      if (widget.recovery) {
        Navigator.popUntil(context, (r) => r.isFirst);
      } else {
        await store.logout();
      }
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
        title: widget.recovery ? 'Đặt lại mật khẩu' : 'Đổi mật khẩu',
        children: [
          if (widget.recovery)
            const Padding(
              padding: EdgeInsets.only(bottom: 18),
              child: Text(
                'Dán liên kết đặt lại mật khẩu trong email của bạn.',
                style: AppText.body,
              ),
            ),
          for (final (controller, label) in [
            (
              old,
              widget.recovery
                  ? 'Liên kết hoặc mã xác nhận'
                  : 'Mật khẩu hiện tại',
            ),
            (password, 'Mật khẩu mới'),
            (confirm, 'Nhập lại mật khẩu mới'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: TextFormField(
                controller: controller,
                enabled: !busy,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(labelText: label),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Vui lòng điền thông tin.';
                  if (controller == old &&
                      widget.recovery &&
                      resetToken(v) == null) {
                    return 'Liên kết không hợp lệ.';
                  }
                  if (controller == password && v.length < 8) {
                    return 'Mật khẩu cần ít nhất 8 ký tự.';
                  }
                  if (controller == confirm && v != password.text) {
                    return 'Mật khẩu nhập lại không khớp.';
                  }
                  return null;
                },
              ),
            ),
          AppButton('Lưu mật khẩu', loading: busy, onPressed: save),
        ],
      ),
    ),
  );
}
