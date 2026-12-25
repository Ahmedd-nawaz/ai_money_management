import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../shared/widgets.dart';
import 'auth_service.dart';

/// Welcome / onboarding. Guest/manual mode is fully usable in Phase 0.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key, required this.onContinueAsGuest});

  final VoidCallback onContinueAsGuest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 56,
                color: context.accent,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppConfig.appName,
                style: context.text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Understand where your money goes, plan bills and goals, '
                'and ask questions answered from your own records.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  ref.read(appDataProvider.notifier).completeOnboarding();
                  onContinueAsGuest();
                },
                child: const Text('Continue as guest'),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Log in'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SignUpScreen())),
                child: const Text('Create account'),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Guest mode keeps everything on this device. Accounts '
                'with cloud sync arrive in a later phase.',
                style: context.text.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _handleAuthResult(BuildContext context, AuthResult result) async {
  if (result is AuthNotConnected) {
    await showNotConnectedDialog(
      context,
      title: '${result.provider} not connected yet',
      message: result.message,
    );
  } else if (result is AuthFailure) {
    await showNotConnectedDialog(
      context,
      title: 'Something went wrong',
      message: result.message,
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _auth = const NotConnectedAuthService();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<AuthResult> Function() action) async {
    setState(() => _loading = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _loading = false);
    await _handleAuthResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('Welcome back', style: context.text.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Log in to sync your money across devices when accounts '
              'launch. Guest mode works fully until then.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: _loading ? null : () => _run(_auth.signInWithGoogle),
              icon: const Icon(Icons.g_mobiledata, size: 26),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PhoneAuthScreen(),
                      ),
                    ),
              icon: const Icon(Icons.phone_outlined),
              label: const Text('Continue with phone number'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Text('or'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Password'),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Enter your password'
                  : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen(),
                  ),
                ),
                child: const Text('Forgot password?'),
              ),
            ),
            FilledButton(
              onPressed: _loading
                  ? null
                  : () {
                      if (!_formKey.currentState!.validate()) return;
                      // Password is passed to the auth service only and
                      // never stored by the app.
                      _run(
                        () => _auth.signInWithEmail(
                          _emailController.text.trim(),
                          _passwordController.text,
                        ),
                      );
                    },
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Log in'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const SignUpScreen()),
              ),
              child: const Text('New here? Create account'),
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _auth = const NotConnectedAuthService();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<AuthResult> Function() action) async {
    setState(() => _loading = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _loading = false);
    await _handleAuthResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('Create your account', style: context.text.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Accounts will sync your data securely when the backend '
              'phase launches. You can explore everything as a guest '
              'right now.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: _loading ? null : () => _run(_auth.signInWithGoogle),
              icon: const Icon(Icons.g_mobiledata, size: 26),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PhoneAuthScreen(),
                      ),
                    ),
              icon: const Icon(Icons.phone_outlined),
              label: const Text('Continue with phone number'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Text('or'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(
                labelText: 'Password',
                helperText: 'At least 8 characters',
              ),
              validator: (value) => (value == null || value.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _loading
                  ? null
                  : () {
                      if (!_formKey.currentState!.validate()) return;
                      _run(
                        () => _auth.signUpWithEmail(
                          _emailController.text.trim(),
                          _passwordController.text,
                        ),
                      );
                    },
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create account'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Already have an account? Log in'),
            ),
          ],
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final AuthService _auth = const NotConnectedAuthService();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Enter your account email and we will send a reset link '
              'when email accounts launch.',
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final result = await _auth.sendPasswordReset(
                  _emailController.text.trim(),
                );
                if (!context.mounted) return;
                await _handleAuthResult(context, result);
              },
              child: const Text('Send reset link'),
            ),
          ],
        ),
      ),
    );
  }
}

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final AuthService _auth = const NotConnectedAuthService();
  String _countryCode = '+92';
  bool _otpSent = false;
  int _resendCooldown = 0;
  Timer? _timer;

  static const _countryCodes = ['+92', '+1', '+44', '+971', '+966', '+91'];

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _resendCooldown = 30);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendCooldown -= 1;
        if (_resendCooldown <= 0) timer.cancel();
      });
    });
  }

  Future<void> _requestOtp() async {
    if (!_formKey.currentState!.validate()) return;
    final result = await _auth.requestPhoneOtp(
      '$_countryCode${_phoneController.text.trim()}',
    );
    if (!mounted) return;
    // Show the OTP entry state so the full flow can be reviewed, then
    // be honest that no SMS provider is connected yet.
    setState(() => _otpSent = true);
    _startCooldown();
    await _handleAuthResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Phone sign-in')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'We will text you a one-time code. Codes expire after a '
              'few minutes and resends are rate-limited.',
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: DropdownButtonFormField<String>(
                    initialValue: _countryCode,
                    decoration: const InputDecoration(labelText: 'Country'),
                    items: _countryCodes
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _countryCode = value ?? '+92'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                    ),
                    validator: (value) =>
                        (value == null || value.trim().length < 7)
                        ? 'Enter a valid phone number'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _resendCooldown > 0 ? null : _requestOtp,
              child: Text(
                _otpSent
                    ? (_resendCooldown > 0
                          ? 'Resend code in ${_resendCooldown}s'
                          : 'Resend code')
                    : 'Send code',
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'One-time code',
                  helperText: '6 digits, expires after a few minutes',
                ),
                validator: (value) =>
                    (value == null || value.trim().length != 6)
                    ? 'Enter the 6-digit code'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final result = await _auth.verifyPhoneOtp(
                    '$_countryCode${_phoneController.text.trim()}',
                    _otpController.text.trim(),
                  );
                  if (!context.mounted) return;
                  await _handleAuthResult(context, result);
                },
                child: const Text('Verify and continue'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  return valid ? null : 'Enter a valid email address';
}
