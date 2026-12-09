import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

/// Lottie animated eco-scene visual respecting platform reduced-motion settings.
class EcoSceneGraphic extends StatelessWidget {
  const EcoSceneGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      height: 210,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLight.withValues(alpha: 0.75),
            AppColors.secondaryLight.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Lottie.asset(
            'assets/lottie/bicycles_wind_turbines.json',
            fit: BoxFit.contain,
            repeat: !disableMotion,
            animate: !disableMotion,
            errorBuilder: (context, error, stackTrace) {
              return Center(
                child: Icon(
                  Icons.eco_rounded,
                  size: 48,
                  color: AppColors.primary.withValues(alpha: 0.55),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
