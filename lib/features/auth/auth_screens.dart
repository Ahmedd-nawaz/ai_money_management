import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/config/app_config.dart';
import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../shared/widgets.dart';
import 'auth_providers.dart';
import 'auth_service.dart';
import 'auth_validation.dart';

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
                ref.watch(authServiceProvider).isConnected
                    ? 'Guest mode keeps everything on this device. '
                          'Create an account to secure your sign-in; '
                          'cloud sync of your records arrives in a '
                          'later phase.'
                    : 'Guest mode keeps everything on this device. '
                          'Accounts with cloud sync arrive in a later '
                          'phase.',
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
  if (result is AuthCancelled) {
    // User dismissed the provider flow (e.g. Google chooser):
    // return silently, no dialog.
    return;
  } else if (result is AuthNotConnected) {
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
  } else if (result is AuthInfo) {
    await showNotConnectedDialog(
      context,
      title: 'Check your email',
      message: result.message,
    );
  } else if (result is AuthConfirmationPending) {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VerifyEmailScreen(email: result.email)),
    );
  }
}

void _signedIn(BuildContext context, AuthSuccess result) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('Signed in as ${result.user.email}')));
  Navigator.of(context).popUntil((route) => route.isFirst);
}

/// Password field with a show/hide eye toggle (Ahmed, 2026-12-25).
/// Hidden by default; each field keeps its own visibility state.
/// The toggle is a full 48dp target with a spoken label, in the same
/// outline icon family as the rest of the app.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.labelText,
    this.helperText,
    this.validator,
    this.autofillHints,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String labelText;
  final String? helperText;
  final String? Function(String?)? validator;
  final List<String>? autofillHints;
  final TextInputAction? textInputAction;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      decoration: InputDecoration(
        labelText: widget.labelText,
        helperText: widget.helperText,
        suffixIcon: IconButton(
          tooltip: _visible ? 'Hide password' : 'Show password',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
      validator: widget.validator,
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AuthService get _auth => ref.read(authServiceProvider);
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
    if (result is AuthSuccess) {
      _signedIn(context, result);
    } else if (result is AuthFailure && result.emailNotConfirmed) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              VerifyEmailScreen(email: _emailController.text.trim()),
        ),
      );
    } else {
      await _handleAuthResult(context, result);
    }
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
              'Log in with your email account. Guest mode also works '
              'fully, with data kept on this device.',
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
            PasswordField(
              controller: _passwordController,
              labelText: 'Password',
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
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

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AuthService get _auth => ref.read(authServiceProvider);
  bool _loading = false;
  final _dateOfBirthController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _dateOfBirthError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _dateOfBirthController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<AuthResult> Function() action) async {
    setState(() => _loading = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _loading = false);
    if (result is AuthSuccess) {
      _signedIn(context, result);
    } else {
      await _handleAuthResult(context, result);
    }
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: 'Select your date of birth',
      initialDate: _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(now.year - maximumPlausibleAge, now.month, now.day),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _dateOfBirthController.text = DateFormat('d MMM yyyy').format(picked);
      // Only re-check live once an error has been shown, so the field
      // does not scold before the user has tried to submit.
      if (_dateOfBirthError != null) {
        _dateOfBirthError = validateDateOfBirth(picked);
      }
    });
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
              'Create an account with email and password. You must '
              'be 18 or older. We will send a verification link '
              'before your first sign-in. Guest mode remains fully '
              'available.',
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
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: validateDisplayName,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              readOnly: true,
              onTap: _pickDateOfBirth,
              controller: _dateOfBirthController,
              decoration: InputDecoration(
                labelText: 'Date of birth',
                hintText: 'Select date',
                helperText:
                    'Used only to confirm you are 18 or older. '
                    'Never shown publicly.',
                errorText: _dateOfBirthError,
                suffixIcon: IconButton(
                  tooltip: 'Select date of birth',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.calendar_today_outlined),
                  onPressed: _pickDateOfBirth,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordField(
              controller: _passwordController,
              labelText: 'Password',
              helperText: 'At least 8 characters',
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              validator: (value) => (value == null || value.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _loading
                  ? null
                  : () {
                      final formValid = _formKey.currentState!.validate();
                      final dobError = validateDateOfBirth(_dateOfBirth);
                      setState(() => _dateOfBirthError = dobError);
                      if (!formValid || dobError != null) return;
                      _run(
                        () => _auth.signUpWithEmail(
                          _emailController.text.trim(),
                          _passwordController.text,
                          displayName: _nameController.text.trim(),
                          dateOfBirth: _dateOfBirth,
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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  AuthService get _auth => ref.read(authServiceProvider);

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
              'Enter your account email and we will send a link to '
              'set a new password.',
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

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  AuthService get _auth => ref.read(authServiceProvider);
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

/// Shown after sign-up (or an unverified sign-in attempt). The
/// verification link opens the app via deep link; resend is
/// rate-limited with a visible cooldown.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _loading = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cooldown -= 1;
        if (_cooldown <= 0) timer.cancel();
      });
    });
  }

  Future<void> _resend() async {
    setState(() => _loading = true);
    final result = await ref
        .read(authServiceProvider)
        .resendVerificationEmail(widget.email);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result is AuthInfo) _startCooldown();
    await _handleAuthResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 48,
            color: context.accent,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            user != null && user.emailConfirmed
                ? 'Your email is verified. You are signed in as '
                      '${user.email}.'
                : 'We sent a verification link to ${widget.email}. '
                      'Open it on this device to finish creating your '
                      'account, then log in.',
            style: context.text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No email yet? Check spam or promotions. Links expire, '
            'so use the newest one.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (user != null && user.emailConfirmed)
            FilledButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Continue'),
            )
          else ...[
            FilledButton(
              onPressed: (_loading || _cooldown > 0) ? null : _resend,
              child: Text(
                _cooldown > 0
                    ? 'Resend link in ${_cooldown}s'
                    : 'Resend verification link',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Back to log in'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Set a new password. Reached from a password-recovery deep link
/// (app.dart listens for the event) or from Profile while signed in.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await ref
        .read(authServiceProvider)
        .updatePassword(_passwordController.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result is AuthInfo) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.message)));
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      await _handleAuthResult(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set new password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Choose a new password for your account. If this link '
              'has expired, request a fresh reset email and use the '
              'newest link.',
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            PasswordField(
              controller: _passwordController,
              labelText: 'New password',
              helperText: 'At least 8 characters',
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordField(
              controller: _confirmController,
              labelText: 'Confirm new password',
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              validator: (value) => value != _passwordController.text
                  ? 'Passwords do not match'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update password'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Change the account email; confirmation goes to the new address and
/// the current email stays active until confirmed.
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await ref
        .read(authServiceProvider)
        .changeEmail(_emailController.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    if (result is AuthInfo) {
      await showNotConnectedDialog(
        context,
        title: 'Confirm your new email',
        message: result.message,
      );
      if (mounted) Navigator.of(context).pop();
    } else {
      await _handleAuthResult(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authUserProvider).value?.email;
    return Scaffold(
      appBar: AppBar(title: const Text('Change email')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              current == null
                  ? 'Enter your new email address.'
                  : 'Your current email is $current. We will send a '
                        'confirmation link to the new address; nothing '
                        'changes until you confirm.',
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'New email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send confirmation link'),
            ),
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

/// One-time date-of-birth completion for Google accounts (Phase 4).
/// Google supplies no date of birth, so the 18+ gate is completed
/// here after first Google sign-in. Shown by the root gate in
/// app.dart only when the profile has no date of birth on file.
class DateOfBirthCompletionScreen extends ConsumerStatefulWidget {
  const DateOfBirthCompletionScreen({super.key});

  @override
  ConsumerState<DateOfBirthCompletionScreen> createState() =>
      _DateOfBirthCompletionScreenState();
}

class _DateOfBirthCompletionScreenState
    extends ConsumerState<DateOfBirthCompletionScreen> {
  final _controller = TextEditingController();
  DateTime? _dateOfBirth;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: 'Select your date of birth',
      initialDate: _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(now.year - maximumPlausibleAge, now.month, now.day),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _controller.text = DateFormat('d MMM yyyy').format(picked);
      if (_error != null) _error = validateDateOfBirth(picked);
    });
  }

  Future<void> _submit() async {
    final error = validateDateOfBirth(_dateOfBirth);
    setState(() => _error = error);
    if (error != null) {
      if (_dateOfBirth != null &&
          ageOn(_dateOfBirth!, DateTime.now()) < minimumAccountAge) {
        // Under 18: sign out (account is not deleted automatically)
        // and explain plainly.
        await showNotConnectedDialog(
          context,
          title: 'You must be 18 or older',
          message:
              'This app is for adults aged 18 or older, so we have '
              'signed you out. Your account has not been deleted; '
              'contact support if you believe this is a mistake.',
        );
        await ref.read(authServiceProvider).signOut();
      }
      return;
    }
    setState(() => _loading = true);
    final result = await ref
        .read(authServiceProvider)
        .completeDateOfBirth(_dateOfBirth!);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result is AuthInfo) {
      // Refresh the gate; metadata now carries the date of birth.
      ref.invalidate(dobCompletionProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    } else {
      await _handleAuthResult(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('One last step')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Confirm your age', style: context.text.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Google does not share your date of birth with us. '
            'This app is for adults, so please confirm you are '
            '18 or older. This is asked once and never shown '
            'publicly.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          TextFormField(
            readOnly: true,
            onTap: _pick,
            controller: _controller,
            decoration: InputDecoration(
              labelText: 'Date of birth',
              hintText: 'Select date',
              helperText:
                  'Used only to confirm you are 18 or older. '
                  'Never shown publicly.',
              errorText: _error,
              suffixIcon: IconButton(
                tooltip: 'Select date of birth',
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: _pick,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Continue'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: _loading
                ? null
                : () => ref.read(authServiceProvider).signOut(),
            child: const Text('Sign out instead'),
          ),
        ],
      ),
    );
  }
}
