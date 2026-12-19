import '../viewmodels/auth_form_view_model.dart';
import 'password_screen.dart';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

String? validateEmail(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? null
    : 'Vui lòng nhập email hợp lệ.';
String? validatePassword(String? value) =>
    (value?.length ?? 0) >= 8 ? null : 'Mật khẩu cần ít nhất 8 ký tự.';

class RegistrationCredentials {
  const RegistrationCredentials(this.email, this.password, this.name);
  final String email;
  final String password;
  final String name;
}

class AuthActionScreen extends StatefulWidget {
  const AuthActionScreen({
    super.key,
    required this.store,
    required this.registration,
  });
  final AppStore store;
  final bool registration;
  @override
  State<AuthActionScreen> createState() => _AuthActionScreenState();
}

class _AuthActionScreenState extends State<AuthActionScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  late final AuthFormViewModel vm;
  bool get submitting => vm.submitting;
  String? get error => vm.error;
  bool get sent => vm.sent;
  @override
  void initState() {
    super.initState();
    vm = AuthFormViewModel(widget.store.dependencies.auth);
    vm.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    vm.removeListener(_changed);
    vm.dispose();
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (submitting || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = await vm.submit(
      registration: widget.registration,
      email: email.text,
      password: password.text,
    );
    if (mounted && success && widget.registration) {
      Navigator.pop(
        context,
        RegistrationCredentials(
          email.text.trim(),
          password.text,
          name.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !submitting,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.registration ? 'Đăng ký' : 'Quên mật khẩu?'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    widget.registration
                        ? 'Tạo tài khoản bệnh nhân'
                        : 'Đặt lại mật khẩu',
                    style: AppText.pageTitle,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.registration
                        ? 'Sau khi tạo tài khoản, bạn sẽ được chuyển sang hoàn thiện hồ sơ.'
                        : 'Nhập email đăng ký để yêu cầu hướng dẫn đặt lại mật khẩu.',
                    style: AppText.body,
                  ),
                  const SizedBox(height: 24),
                  if (sent)
                    const Panel(
                      child: Text(
                        'Nếu tài khoản đủ điều kiện tồn tại, hướng dẫn đặt lại mật khẩu sẽ được gửi đến email. Vui lòng kiểm tra cả thư mục thư rác.',
                        style: AppText.body,
                      ),
                    )
                  else ...[
                    if (widget.registration) ...[
                      TextFormField(
                        controller: name,
                        enabled: !submitting,
                        maxLength: 150,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Họ và tên',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 2
                            ? 'Vui lòng nhập họ và tên từ 2 ký tự.'
                            : null,
                      ),
                      const SizedBox(height: 18),
                    ],
                    TextFormField(
                      controller: email,
                      validator: validateEmail,
                      enabled: !submitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    if (widget.registration) ...[
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: password,
                        validator: validatePassword,
                        enabled: !submitting,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Mật khẩu',
                          helperText: 'Tối thiểu 8 ký tự',
                        ),
                      ),
                    ],
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          error!,
                          style: AppText.body.copyWith(
                            color: AppColors.attention,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    AppButton(
                      widget.registration ? 'Tạo tài khoản' : 'Gửi yêu cầu',
                      onPressed: submit,
                      loading: submitting,
                    ),
                  ],
                  if (!widget.registration)
                    TextButton(
                      onPressed: submitting
                          ? null
                          : () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PasswordScreen(
                                  store: widget.store,
                                  recovery: true,
                                ),
                              ),
                            ),
                      child: const Text('Đã có liên kết? Đặt lại mật khẩu'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
