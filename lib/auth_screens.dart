import 'package:flutter/material.dart';

import 'design.dart';

/// Local-only form flows so the highlighted login links have a real response.
class AuthActionScreen extends StatefulWidget {
  const AuthActionScreen({super.key, required this.registration});
  final bool registration;

  @override
  State<AuthActionScreen> createState() => _AuthActionScreenState();
}

class _AuthActionScreenState extends State<AuthActionScreen> {
  final name = TextEditingController();
  final identity = TextEditingController();
  final password = TextEditingController();
  String? nameError;
  String? identityError;
  String? passwordError;
  bool submitting = false;

  @override
  void dispose() {
    name.dispose();
    identity.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      nameError = widget.registration && name.text.trim().isEmpty
          ? 'Vui lòng nhập họ và tên.'
          : null;
      identityError = identity.text.trim().isEmpty
          ? 'Vui lòng nhập email hoặc số điện thoại.'
          : null;
      passwordError = widget.registration && password.text.length < 4
          ? 'Mật khẩu cần ít nhất 4 ký tự.'
          : null;
    });
    if (nameError != null || identityError != null || passwordError != null) {
      return;
    }
    setState(() => submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.pop(
      context,
      widget.registration
          ? 'Đã mô phỏng đăng ký. Không tạo tài khoản thật.'
          : 'Đã mô phỏng yêu cầu đặt lại mật khẩu. Không có email được gửi.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.registration ? 'Đăng ký' : 'Quên mật khẩu',
        style: AppText.section,
      ),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 25, 18, 30),
            children: [
              Text(
                widget.registration ? 'Tạo tài khoản' : 'Đặt lại mật khẩu',
                style: AppText.pageTitle,
              ),
              const SizedBox(height: 8),
              Text(
                widget.registration
                    ? 'Điền thông tin để xem thử luồng đăng ký.'
                    : 'Nhập email hoặc số điện thoại để xem thử luồng đặt lại mật khẩu.',
                style: AppText.body,
              ),
              const SizedBox(height: 25),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.registration) ...[
                      const Text('Họ và tên', style: AppText.label),
                      const SizedBox(height: 8),
                      TextField(
                        controller: name,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(errorText: nameError),
                      ),
                      const SizedBox(height: 17),
                    ],
                    const Text(
                      'Email hoặc số điện thoại',
                      style: AppText.label,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: identity,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: widget.registration
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: (_) {
                        if (!widget.registration) submit();
                      },
                      decoration: InputDecoration(
                        errorText: identityError,
                        hintText: 'minhanh@example.com',
                      ),
                    ),
                    if (widget.registration) ...[
                      const SizedBox(height: 17),
                      const Text('Mật khẩu', style: AppText.label),
                      const SizedBox(height: 8),
                      TextField(
                        controller: password,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => submit(),
                        decoration: InputDecoration(
                          errorText: passwordError,
                          hintText: 'Từ 4 ký tự',
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    AppButton(
                      widget.registration ? 'Tạo tài khoản' : 'Gửi yêu cầu',
                      onPressed: submit,
                      loading: submitting,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Đây là luồng giao diện mô phỏng. Không tạo tài khoản hoặc gửi yêu cầu ra bên ngoài.',
                style: AppText.small,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
