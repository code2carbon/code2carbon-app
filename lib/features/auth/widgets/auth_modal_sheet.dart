import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import 'auth_form_content.dart';

/// Modal bottom sheet wrapper preserving the existing CarbonTrack sign-in UX.
class AuthModalSheet extends StatelessWidget {
  final AuthFormMode initialMode;

  const AuthModalSheet({
    super.key,
    this.initialMode = AuthFormMode.signIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 24,
        right: 24,
        top: 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AuthFormContent(
              initialMode: initialMode,
              onClose: () => Navigator.pop(context),
              onSuccess: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
