import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';

enum AuthFormMode { signIn, signUp, resetPassword }

/// Reusable Supabase email/password authentication form supporting
/// Sign In, Registration, and Password Reset without duplicating UI logic.
class AuthFormContent extends StatefulWidget {
  final AuthFormMode initialMode;
  final VoidCallback? onSuccess;
  final VoidCallback? onClose;

  const AuthFormContent({
    super.key,
    this.initialMode = AuthFormMode.signIn,
    this.onSuccess,
    this.onClose,
  });

  @override
  State<AuthFormContent> createState() => _AuthFormContentState();
}

class _AuthFormContentState extends State<AuthFormContent> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _otpController = TextEditingController();
  final _authProvider = AuthProvider();

  late AuthFormMode _mode;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _useRecoveryOtp = false;
  bool _isSubmitting = false;
  String? _inlineError;
  String? _inlineInfo;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _switchMode(AuthFormMode nextMode) {
    setState(() {
      _mode = nextMode;
      _useRecoveryOtp = false;
      _inlineError = null;
      _inlineInfo = null;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _inlineError = null;
      _inlineInfo = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_mode == AuthFormMode.resetPassword) {
      if (_useRecoveryOtp) {
        final res = await _authProvider.verifyRecoveryOtpAndUpdatePassword(
          email: email,
          token: _otpController.text.trim(),
          newPassword: password,
        );
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        if (!res.success) {
          setState(() => _inlineError = res.message);
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message ?? 'Password updated successfully!'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        widget.onSuccess?.call();
        return;
      }

      final res = await _authProvider.resetPassword(email);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (res.success) {
          _inlineInfo = res.message;
        } else {
          _inlineError = res.message;
        }
      });
      return;
    }

    final result = _mode == AuthFormMode.signUp
        ? await _authProvider.signUp(
            fullName: _nameController.text.trim(),
            email: email,
            password: password,
          )
        : await _authProvider.signIn(
            email: email,
            password: password,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!result.success) {
      setState(() => _inlineError = result.message);
      return;
    }

    if (result.needsEmailConfirmation) {
      setState(() {
        _inlineInfo = result.message;
        _mode = AuthFormMode.signIn;
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message ?? 'Signed in as ${_authProvider.currentUser.fullName}.',
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
    widget.onSuccess?.call();
  }

  String get _title {
    switch (_mode) {
      case AuthFormMode.signIn:
        return 'Welcome Back';
      case AuthFormMode.signUp:
        return 'Create Assessor Account';
      case AuthFormMode.resetPassword:
        return 'Reset Password';
    }
  }

  String get _subtitle {
    switch (_mode) {
      case AuthFormMode.signIn:
        return 'Sign in to access your institution carbon inventories';
      case AuthFormMode.signUp:
        return 'Register an individual account for verified carbon auditing';
      case AuthFormMode.resetPassword:
        return 'Enter your account email to receive a password reset link';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header with Brand Logo
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title,
                    style: AppTypography.titleMedium.copyWith(fontSize: 18),
                  ),
                  Text(
                    _subtitle,
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
            if (widget.onClose != null)
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: widget.onClose,
              ),
          ],
        ),
        const SizedBox(height: 18),

        if (_inlineError != null) ...[
          _StatusBanner(
            message: _inlineError!,
            isError: true,
          ),
          const SizedBox(height: 14),
        ],

        if (_inlineInfo != null) ...[
          _StatusBanner(
            message: _inlineInfo!,
            isError: false,
          ),
          const SizedBox(height: 14),
        ],

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_mode == AuthFormMode.signUp) ...[
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full Name / Designation',
                    hintText: 'e.g. Dr. Rajesh Sharma',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: AuthService.validateFullName,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: _mode == AuthFormMode.resetPassword
                    ? TextInputAction.done
                    : TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'name@institution.edu',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: AuthService.validateEmail,
              ),
              if (_mode != AuthFormMode.resetPassword || _useRecoveryOtp) ...[
                const SizedBox(height: 14),
                if (_mode == AuthFormMode.resetPassword && _useRecoveryOtp) ...[
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Recovery Code (from email)',
                      hintText: '6-digit code',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 6) {
                        return 'Enter the recovery code from your email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: _mode == AuthFormMode.signUp
                      ? TextInputAction.next
                      : TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: _mode == AuthFormMode.resetPassword
                        ? 'New Password'
                        : 'Password',
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: AuthService.validatePassword,
                ),
              ],
              if (_mode == AuthFormMode.signUp) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(
                          () => _obscureConfirmPassword = !_obscureConfirmPassword,
                        );
                      },
                    ),
                  ),
                  validator: (val) => AuthService.validateConfirmPassword(
                    val,
                    _passwordController.text,
                  ),
                ),
              ],
            ],
          ),
        ),

        if (_mode == AuthFormMode.signIn) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () => _switchMode(AuthFormMode.resetPassword),
              child: const Text(
                'Forgot password?',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ] else if (_mode == AuthFormMode.resetPassword) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(() {
                        _useRecoveryOtp = !_useRecoveryOtp;
                        _inlineError = null;
                      });
                    },
              child: Text(
                _useRecoveryOtp
                    ? 'Send reset link instead'
                    : 'Have a recovery code? Enter code',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ] else
          const SizedBox(height: 18),

        // Primary Submit Button
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _isSubmitting
                ? const SizedBox.shrink()
                : Icon(
                    _mode == AuthFormMode.signUp
                        ? Icons.person_add_rounded
                        : (_mode == AuthFormMode.resetPassword
                            ? Icons.mark_email_read_outlined
                            : Icons.login_rounded),
                    size: 18,
                    color: Colors.white,
                  ),
            label: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    _mode == AuthFormMode.signUp
                        ? 'Create Account'
                        : (_mode == AuthFormMode.resetPassword
                            ? (_useRecoveryOtp
                                ? 'Verify Code & Update Password'
                                : 'Send Reset Link')
                            : 'Sign In'),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),

        // Mode Switch Footer
        Center(
          child: _mode == AuthFormMode.resetPassword
              ? TextButton(
                  onPressed:
                      _isSubmitting ? null : () => _switchMode(AuthFormMode.signIn),
                  child: const Text(
                    'Back to Sign In',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _switchMode(
                            _mode == AuthFormMode.signUp
                                ? AuthFormMode.signIn
                                : AuthFormMode.signUp,
                          ),
                  child: Text.rich(
                    TextSpan(
                      text: _mode == AuthFormMode.signUp
                          ? 'Already have an account? '
                          : "Don't have an account yet? ",
                      style: AppTypography.bodySmall,
                      children: [
                        TextSpan(
                          text: _mode == AuthFormMode.signUp
                              ? 'Sign In'
                              : 'Create account',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isError ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5);
    final borderColor =
        isError ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0);
    final textColor =
        isError ? const Color(0xFF991B1B) : const Color(0xFF065F46);
    final icon =
        isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: textColor,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

