import 'package:flutter/material.dart';

import 'app_data.dart';
import 'auth_screens.dart';
import 'design.dart';
import 'tab_screens.dart';
import 'flow_screens.dart';

void main() => runApp(const MaternalHealthCareApp());

class MaternalHealthCareApp extends StatefulWidget {
  const MaternalHealthCareApp({super.key});
  @override
  State<MaternalHealthCareApp> createState() => _MaternalHealthCareAppState();
}

class _MaternalHealthCareAppState extends State<MaternalHealthCareApp> {
  final AppStore store = AppStore();
  int tab = 0;
  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'An Tâm Medical',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: AnimatedBuilder(
      animation: store,
      builder: (context, _) => store.authenticated
          ? MainTabs(
              store: store,
              tab: tab,
              onTab: (next) => setState(() => tab = next),
              onLogout: () {
                setState(() => tab = 0);
                store.logout();
              },
            )
          : LoginScreen(store: store),
    ),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final identity = TextEditingController();
  final password = TextEditingController();
  String? identityError;
  String? passwordError;
  bool showPassword = false;
  @override
  void dispose() {
    identity.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      identityError = identity.text.trim().isEmpty
          ? 'Vui lòng nhập email hoặc số điện thoại.'
          : null;
      passwordError = password.text.length < 4
          ? 'Mật khẩu cần ít nhất 4 ký tự.'
          : null;
    });
    if (identityError != null || passwordError != null) return;
    await widget.store.login(identity.text, password.text);
  }

  Future<void> openAuthFlow(bool registration) async {
    final message = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => AuthActionScreen(registration: registration),
      ),
    );
    if (message != null && mounted) showAppMessage(context, message);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 70, 24, 24),
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'An Tâm Medical',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          'PATIENT CARE, MADE CALMER',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 56),
              const Text(
                'Chào mừng bạn trở lại',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  letterSpacing: -.8,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'Đăng nhập để theo dõi hành trình khám chữa bệnh của bạn.',
                style: AppText.body,
              ),
              const SizedBox(height: 39),
              const Text('Email hoặc số điện thoại', style: AppText.label),
              const SizedBox(height: 8),
              TextField(
                controller: identity,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                decoration: InputDecoration(
                  hintText: 'minhanh@example.com',
                  errorText: identityError,
                ),
              ),
              const SizedBox(height: 19),
              const Text('Mật khẩu', style: AppText.label),
              const SizedBox(height: 8),
              TextField(
                controller: password,
                obscureText: !showPassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  hintText: 'Nhập mật khẩu',
                  errorText: passwordError,
                  suffixIcon: IconButton(
                    tooltip: showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                    onPressed: () =>
                        setState(() => showPassword = !showPassword),
                    icon: Icon(
                      showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              AppButton(
                'Đăng nhập',
                onPressed: submit,
                loading: widget.store.busy,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => openAuthFlow(false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.blue,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text(
                    'Quên mật khẩu?',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Chưa có tài khoản?',
                    style: TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                  const SizedBox(width: 3),
                  TextButton(
                    onPressed: () => openAuthFlow(true),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.blue,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text(
                      'Đăng ký',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class MainTabs extends StatelessWidget {
  const MainTabs({
    super.key,
    required this.store,
    required this.tab,
    required this.onTab,
    required this.onLogout,
  });
  final AppStore store;
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    void push(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));
    void appointment(Appointment item) =>
        push(AppointmentDetailScreen(store: store, appointment: item));
    void invoice(Invoice item) => push(
      InvoiceDetailScreen(store: store, invoice: item, onHome: () => onTab(0)),
    );
    void notices() => push(
      NotificationsScreen(
        store: store,
        onAppointment: appointment,
        onInvoice: invoice,
        onQueue: () => onTab(2),
      ),
    );
    final pages = <Widget>[
      HomeScreen(
        store: store,
        onTab: onTab,
        onAppointment: appointment,
        onInvoice: invoice,
        onNotifications: notices,
      ),
      AppointmentsScreen(
        store: store,
        onAppointment: appointment,
        onNotifications: notices,
      ),
      QueueScreen(
        store: store,
        onAppointments: () => onTab(1),
        onNotifications: notices,
      ),
      InvoicesScreen(
        store: store,
        onInvoice: invoice,
        onNotifications: notices,
      ),
      ProfileScreen(
        store: store,
        onEdit: () => push(EditProfileScreen(store: store)),
        onNotifications: notices,
        onLogout: onLogout,
      ),
    ];
    final items = <(IconData, String)>[
      (Icons.home_outlined, 'Tổng quan'),
      (Icons.calendar_month_outlined, 'Lịch khám'),
      (Icons.format_list_numbered_outlined, 'Hàng đợi'),
      (Icons.receipt_long_outlined, 'Hóa đơn'),
      (Icons.person_outline, 'Cá nhân'),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: IndexedStack(index: tab, children: pages),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
                child: Row(
                  children: List.generate(items.length, (index) {
                    final (icon, label) = items[index];
                    final selected = tab == index;
                    return Expanded(
                      child: Semantics(
                        selected: selected,
                        button: true,
                        label: label,
                        child: InkWell(
                          onTap: () => onTab(index),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 58,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.blueSoft
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 21,
                                      color: selected
                                          ? AppColors.blue
                                          : AppColors.muted,
                                    ),
                                    if (index == 3 && store.unpaidCount > 0)
                                      Positioned(
                                        right: -9,
                                        top: -5,
                                        child: Container(
                                          width: 15,
                                          height: 15,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: AppColors.red,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '${store.unpaidCount}',
                                            style: const TextStyle(
                                              fontSize: 8,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? AppColors.blue
                                          : AppColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
