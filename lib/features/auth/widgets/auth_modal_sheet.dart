import 'package:flutter/material.dart';
import '../../../shared/widgets/design_system.dart';
import 'auth_form_content.dart';

/// Modal bottom sheet wrapper preserving CarbonTrack's sign-in UX
/// inside the standardized Design System sheet container.
class AuthModalSheet extends StatelessWidget {
  final AuthFormMode initialMode;

  const AuthModalSheet({
    super.key,
    this.initialMode = AuthFormMode.signIn,
  });

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      child: AuthFormContent(
        initialMode: initialMode,
        onClose: () => Navigator.pop(context),
        onSuccess: () => Navigator.pop(context),
      ),
    );
  }
}
