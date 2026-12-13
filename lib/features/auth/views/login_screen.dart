import 'package:flutter/material.dart';

import '../../../core/widgets/brand_lockup.dart';

import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

import 'package:maternal_health_care/auth_screens.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool showPassword = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.store.busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await widget.store.login(email.text, password.text);
  }

  Future<void> openAuth(bool register) async {
    final credentials = await Navigator.of(context)
        .push<RegistrationCredentials>(
          MaterialPageRoute(
            builder: (_) =>
                AuthActionScreen(store: widget.store, registration: register),
          ),
        );
    if (!mounted || credentials == null) return;
    email.text = credentials.email;
    password.text = credentials.password;
    widget.store.registrationDraft = (
      email: credentials.email,
      name: credentials.name,
    );
    await submit();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 45, 24, 30),
              children: [
                const BrandLockup(),
                const SizedBox(height: 42),
                const Text('Chào mừng bạn trở lại', style: AppText.pageTitle),
                const SizedBox(height: 9),
                const Text(
                  'Đăng nhập để theo dõi hành trình khám chữa bệnh của bạn.',
                  style: AppText.body,
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: email,
                  enabled: !widget.store.busy,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'ban@example.com',
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  validator: validateEmail,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: password,
                  enabled: !widget.store.busy,
                  obscureText: !showPassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => submit(),
                  validator: validatePassword,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    suffixIcon: IconButton(
                      tooltip: showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                      onPressed: () =>
                          setState(() => showPassword = !showPassword),
                      icon: Icon(
                        showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                if (widget.store.sessionError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      widget.store.sessionError!,
                      style: AppText.body.copyWith(color: AppColors.attention),
                    ),
                  ),
                const SizedBox(height: 22),
                AppButton(
                  'Đăng nhập',
                  loading: widget.store.busy,
                  onPressed: submit,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: widget.store.busy ? null : () => openAuth(false),
                    child: const Text(
                      'Quên mật khẩu?',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Chưa có tài khoản?',
                  textAlign: TextAlign.center,
                  style: AppText.small,
                ),
                TextButton(
                  onPressed: widget.store.busy ? null : () => openAuth(true),
                  child: const Text(
                    'Đăng ký',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
