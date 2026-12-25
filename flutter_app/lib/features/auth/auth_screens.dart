import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../models/user.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../widgets/ui.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Image.asset('assets/images/jb-mark.png',
              width: 172, semanticLabel: 'JB & Best Logistics'),
        ),
      );
}

/// Opens the right place after signing in, keeping a way back.
void _enter(GoRouter router, User user, String? next) {
  if (user.role != UserRole.customer || user.mustChangePassword) {
    router.go(homeFor(user));
    return;
  }
  const tabs = {'/home', '/track', '/services', '/account'};
  if (next == null || !next.startsWith('/')) {
    router.go('/home');
  } else if (tabs.contains(next)) {
    router.go(next);
  } else {
    router
      ..go('/account')
      ..push(next);
  }
}

/// Photo header over a white form, shared by every sign-in step.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({
    required this.title,
    required this.subtitle,
    required this.children,
    this.canLeave = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool canLeave;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.lightStatusBar,
        child: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.navyDeep,
                    image: DecorationImage(
                      image: AssetImage('assets/images/login-warehouse.jpg'),
                      fit: BoxFit.cover,
                      alignment: Alignment(0, -0.3),
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xB3051127), Color(0xF0051127)],
                      ),
                    ),
                    child: Column(
                      children: [
                        SafeArea(
                          bottom: false,
                          child: Centered(
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 10, 20, 26),
                              child: _heading(context),
                            ),
                          ),
                        ),
                        // The form sheet's rounded top edge.
                        Container(
                          height: 28,
                          decoration: const BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28)),
                            // Hides the seam with the form below.
                            boxShadow: [
                              BoxShadow(
                                  color: AppColors.canvas,
                                  offset: Offset(0, 2)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
                  child: Centered(
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _heading(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 48,
            child: canLeave
                ? IconButton(
                    tooltip: 'Back',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0x33FFFFFF),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/home'),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : null,
          ),
          const SizedBox(height: 26),
          const LogoTile(size: 58),
          const SizedBox(height: 18),
          Text(title, style: AppText.display(33, color: Colors.white)),
          const SizedBox(height: 6),
          Text(subtitle, style: AppText.body(15, color: AppColors.navy200)),
        ],
      );
}

/// Shared submit handling: validation, progress and errors.
mixin _Submit<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final form = GlobalKey<FormState>();
  bool busy = false;
  String? error;

  Future<void> submit(Future<void> Function() action) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (failure) {
      if (mounted) setState(() => error = '$failure');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Widget> get errorNotice => error == null
      ? const []
      : [Notice(error!, tone: Tone.bad), const SizedBox(height: 16)];
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    this.minLength,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;

  /// Set for new passwords; null when signing in.
  final int? minLength;
  final VoidCallback? onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => Field(
        widget.label,
        controller: widget.controller,
        obscure: !_visible,
        hint: widget.minLength == null
            ? null
            : 'At least ${widget.minLength} characters',
        autofill: widget.minLength == null
            ? AutofillHints.password
            : AutofillHints.newPassword,
        validator: widget.minLength == null
            ? (value) => value.isEmpty ? 'Enter your password' : null
            : Validate.password(widget.minLength!),
        action: TextInputAction.done,
        onSubmitted: (_) => widget.onSubmitted?.call(),
        suffix: IconButton(
          tooltip: _visible ? 'Hide password' : 'Show password',
          onPressed: () => setState(() => _visible = !_visible),
          icon: Icon(
              _visible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.textFaint),
        ),
      );
}

Widget _codeField(TextEditingController controller) => Field(
      '6-digit code',
      controller: controller,
      keyboard: TextInputType.number,
      autofill: AutofillHints.oneTimeCode,
      formatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      validator: Validate.code,
    );

/// Asks for another email code. The server allows five requests per 15
/// minutes, so the button rests for 30 seconds after each one.
class _NewCodeButton extends StatefulWidget {
  const _NewCodeButton({required this.onSend});

  final Future<void> Function() onSend;

  @override
  State<_NewCodeButton> createState() => _NewCodeButtonState();
}

class _NewCodeButtonState extends State<_NewCodeButton> {
  Timer? _timer;
  int _wait = 0;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _rest();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _rest() {
    _timer?.cancel();
    _wait = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait == 0) timer.cancel();
    });
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await widget.onSend();
      if (!mounted) return;
      setState(_rest);
      showMessage(context, 'New code sent. Check your spam folder too.');
    } catch (error) {
      if (mounted) showMessage(context, '$error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: _sending || _wait > 0 ? null : _send,
        child: Text(_sending
            ? 'Sending…'
            : _wait > 0
                ? 'Send a new code in ${_wait}s'
                : 'Send a new code'),
      );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.next});

  final String? next;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with _Submit {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() => submit(() async {
        final router = GoRouter.of(context);
        final user = await ref
            .read(authProvider.notifier)
            .login(_email.text, _password.text);
        TextInput.finishAutofillContext();
        _enter(router, user, widget.next);
      });

  @override
  Widget build(BuildContext context) {
    final next = widget.next == null ? '' : '?next=${widget.next}';
    return _AuthFrame(
      title: 'Welcome back',
      subtitle: 'Sign in with your JB & Best account.',
      children: [
        if (demoMode) ...[
          const Notice(
              'Demo mode. Any email and password works. Use rider@, staff@ or admin@ to see the team workspaces.'),
          const SizedBox(height: 18),
        ],
        Form(
          key: form,
          child: Column(children: [
            Field('Email',
                controller: _email,
                keyboard: TextInputType.emailAddress,
                autofill: AutofillHints.username,
                validator: Validate.email),
            _PasswordField(
                label: 'Password',
                controller: _password,
                onSubmitted: _login),
          ]),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push('/forgot-password'),
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 6),
        ...errorNotice,
        BusyButton(label: 'Sign in', busy: busy, onPressed: _login),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => context.push('/create-account$next'),
          child: const Text('Create an account'),
        ),
      ],
    );
  }
}

class CreateAccountScreen extends ConsumerStatefulWidget {
  const CreateAccountScreen({super.key, this.next});

  final String? next;

  @override
  ConsumerState<CreateAccountScreen> createState() =>
      _CreateAccountScreenState();
}

class _CreateAccountScreenState extends ConsumerState<CreateAccountScreen>
    with _Submit {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _code]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _continue() => submit(() async {
        final auth = ref.read(authProvider.notifier);
        if (!_codeSent) {
          await auth.register(_name.text, _email.text, _password.text);
          if (mounted) setState(() => _codeSent = true);
          return;
        }
        final router = GoRouter.of(context);
        final user = await auth.verify(_email.text, _code.text);
        TextInput.finishAutofillContext();
        _enter(router, user, widget.next);
      });

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: _codeSent ? 'Check your email' : 'Create your account',
        subtitle: _codeSent
            ? 'We sent a code to ${_email.text.trim()}. It lasts 10 minutes.'
            : 'Track everything you send, and book faster next time.',
        children: [
          Form(
            key: form,
            child: Column(
              children: _codeSent
                  ? [_codeField(_code)]
                  : [
                      Field('Full name',
                          controller: _name,
                          keyboard: TextInputType.name,
                          capitalize: TextCapitalization.words,
                          autofill: AutofillHints.name),
                      Field('Email',
                          controller: _email,
                          keyboard: TextInputType.emailAddress,
                          autofill: AutofillHints.email,
                          validator: Validate.email),
                      _PasswordField(
                          label: 'Password',
                          controller: _password,
                          minLength: 8,
                          onSubmitted: _continue),
                    ],
            ),
          ),
          ...errorNotice,
          BusyButton(
              label: _codeSent ? 'Confirm email' : 'Create account',
              busy: busy,
              onPressed: _continue),
          const SizedBox(height: 6),
          if (_codeSent)
            _NewCodeButton(
              onSend: () => ref
                  .read(authProvider.notifier)
                  .register(_name.text, _email.text, _password.text),
            ),
          if (_codeSent)
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                        _codeSent = false;
                        _code.clear();
                        error = null;
                      }),
              child: const Text('Use a different email'),
            ),
        ],
      );
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with _Submit {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    for (final controller in [_email, _code, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _continue() => submit(() async {
        final auth = ref.read(authProvider.notifier);
        if (!_codeSent) {
          await auth.requestReset(_email.text);
          if (mounted) setState(() => _codeSent = true);
          return;
        }
        await auth.resetPassword(_email.text, _code.text, _password.text);
        if (!mounted) return;
        showMessage(context, 'Password changed. Sign in with the new one.');
        context.canPop() ? context.pop() : context.go('/login');
      });

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: 'Reset your password',
        subtitle: _codeSent
            ? 'If ${_email.text.trim()} has an account, a code is on its way.'
            : 'We’ll email you a code to set a new one.',
        children: [
          Form(
            key: form,
            child: Column(
              children: _codeSent
                  ? [
                      _codeField(_code),
                      _PasswordField(
                          label: 'New password',
                          controller: _password,
                          minLength: 8,
                          onSubmitted: _continue),
                    ]
                  : [
                      Field('Email',
                          controller: _email,
                          keyboard: TextInputType.emailAddress,
                          autofill: AutofillHints.email,
                          validator: Validate.email,
                          action: TextInputAction.done,
                          onSubmitted: (_) => _continue()),
                    ],
            ),
          ),
          ...errorNotice,
          BusyButton(
              label: _codeSent ? 'Set new password' : 'Send code',
              busy: busy,
              onPressed: _continue),
          if (_codeSent) ...[
            const SizedBox(height: 6),
            _NewCodeButton(
              onSend: () =>
                  ref.read(authProvider.notifier).requestReset(_email.text),
            ),
          ],
        ],
      );
}

/// Team accounts start with a temporary password and must replace it.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen>
    with _Submit {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _save() => submit(() =>
      ref.read(authProvider.notifier).changePassword(_password.text));

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: 'Choose a new password',
        subtitle: 'Your temporary password only works once.',
        canLeave: false,
        children: [
          Form(
            key: form,
            child: _PasswordField(
                label: 'New password',
                controller: _password,
                minLength: 12,
                onSubmitted: _save),
          ),
          ...errorNotice,
          BusyButton(label: 'Save password', busy: busy, onPressed: _save),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            child: const Text('Sign out'),
          ),
        ],
      );
}
