import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';

enum AuthFormMode { signIn, signUp, resetPassword }

/// Reusable Supabase email/password authentication form supporting
/// Sign In, Registration, and Password Reset.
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
    FocusScope.of(context).unfocus();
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
        AppSnackBar.success(
          context,
          res.message ?? 'Password updated successfully.',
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

    AppSnackBar.success(
      context,
      result.message ?? 'Signed in as ${_authProvider.currentUser.fullName}.',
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
    final submitLabel = _mode == AuthFormMode.signUp
        ? 'Create Account'
        : (_mode == AuthFormMode.resetPassword
            ? (_useRecoveryOtp
                ? 'Verify Code & Update Password'
                : 'Send Reset Link')
            : 'Sign In');

    final submitIcon = _mode == AuthFormMode.signUp
        ? Icons.person_add_outlined
        : (_mode == AuthFormMode.resetPassword
            ? Icons.mark_email_read_outlined
            : Icons.login_rounded);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header with Brand Logo Mark
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.asset(
                  'assets/images/app_logo_512.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.eco_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_title, style: AppTypography.displaySmall),
                  const SizedBox(height: 2),
                  Text(_subtitle, style: AppTypography.bodySmall),
                ],
              ),
            ),
            if (widget.onClose != null)
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close',
                onPressed: widget.onClose,
              ),
          ],
        ),
        const Divider(height: AppSpacing.xl, color: AppColors.borderDivider),

        if (_inlineError != null) ...[
          _AuthStatusBanner(message: _inlineError!, isError: true),
          const SizedBox(height: AppSpacing.md),
        ],

        if (_inlineInfo != null) ...[
          _AuthStatusBanner(message: _inlineInfo!, isError: false),
          const SizedBox(height: AppSpacing.md),
        ],

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_mode == AuthFormMode.signUp) ...[
                AppTextField(
                  controller: _nameController,
                  label: 'Full Name / Designation',
                  hintText: 'e.g. Dr. Rajesh Sharma',
                  prefixIcon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                  validator: AuthService.validateFullName,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppTextField(
                controller: _emailController,
                label: 'Email Address',
                hintText: 'name@institution.edu',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: _mode == AuthFormMode.resetPassword &&
                        !_useRecoveryOtp
                    ? TextInputAction.done
                    : TextInputAction.next,
                onSubmitted: _mode == AuthFormMode.resetPassword &&
                        !_useRecoveryOtp
                    ? (_) => _submit()
                    : null,
                validator: AuthService.validateEmail,
              ),
              if (_mode != AuthFormMode.resetPassword || _useRecoveryOtp) ...[
                const SizedBox(height: AppSpacing.md),
                if (_mode == AuthFormMode.resetPassword && _useRecoveryOtp) ...[
                  AppTextField(
                    controller: _otpController,
                    label: 'Recovery Code (from email)',
                    hintText: '6-digit code',
                    prefixIcon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    validator: (val) {
                      if (val == null || val.trim().length < 6) {
                        return 'Enter the recovery code from your email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppTextField(
                  controller: _passwordController,
                  label: _mode == AuthFormMode.resetPassword
                      ? 'New Password'
                      : 'Password',
                  hintText: '••••••••',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: _obscurePassword,
                  textInputAction: _mode == AuthFormMode.signUp
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onSubmitted:
                      _mode == AuthFormMode.signUp ? null : (_) => _submit(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  validator: AuthService.validatePassword,
                ),
              ],
              if (_mode == AuthFormMode.signUp) ...[
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirm Password',
                  hintText: '••••••••',
                  prefixIcon: Icons.lock_reset_rounded,
                  obscureText: _obscureConfirmPassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                    onPressed: () {
                      setState(
                        () => _obscureConfirmPassword = !_obscureConfirmPassword,
                      );
                    },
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
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton.text(
              label: 'Forgot password?',
              onPressed: _isSubmitting
                  ? null
                  : () => _switchMode(AuthFormMode.resetPassword),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ] else if (_mode == AuthFormMode.resetPassword) ...[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton.text(
              label: _useRecoveryOtp
                  ? 'Send reset link instead'
                  : 'Have a recovery code? Enter code',
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(() {
                        _useRecoveryOtp = !_useRecoveryOtp;
                        _inlineError = null;
                      });
                    },
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ] else
          const SizedBox(height: AppSpacing.lg),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Icon(submitIcon, size: 18),
            label: Text(submitLabel),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        Center(
          child: _mode == AuthFormMode.resetPassword
              ? AppButton.text(
                  label: 'Back to Sign In',
                  onPressed: _isSubmitting
                      ? null
                      : () => _switchMode(AuthFormMode.signIn),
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
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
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

class _AuthStatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _AuthStatusBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isError ? const Color(0xFFFDEDEC) : AppColors.primaryLight;
    final borderColor = isError
        ? AppColors.error.withValues(alpha: 0.35)
        : AppColors.primary.withValues(alpha: 0.3);
    final accentColor = isError ? AppColors.error : AppColors.primaryDark;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return AppCard(
      backgroundColor: bgColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accentColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
