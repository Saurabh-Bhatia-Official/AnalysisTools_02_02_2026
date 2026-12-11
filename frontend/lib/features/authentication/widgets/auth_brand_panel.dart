import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';

/// Left-side branded showcase panel shown on tablet and desktop auth screens.
class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                AppConstants.appName,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text(
            'Build your profile. Find your next opportunity.',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Explore profile-based job matches and apply directly. When you want, add job-specific AI resume analysis to strengthen your application.',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.88),
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 32),
          const _FeatureHighlight(
            icon: Icons.analytics_outlined,
            title: 'Real-Time ATS Scoring',
            description: 'Detailed breakdown of keywords, formatting, skills, and role alignment.',
          ),
          const SizedBox(height: 16),
          const _FeatureHighlight(
            icon: Icons.work_outline_rounded,
            title: 'Smart Job Matching',
            description: 'Filter roles by skills and compatibility percentage from live listings.',
          ),
          const SizedBox(height: 16),
          const _FeatureHighlight(
            icon: Icons.psychology_outlined,
            title: 'Interview Readiness',
            description: 'Role-based question banks, mock evaluations, and resume builder tools.',
          ),
          const Spacer(),
          Text(
            '© ${DateTime.now().year} ${AppConstants.appName} • ${AppConstants.appSubtitle}',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureHighlight extends StatelessWidget {
  const _FeatureHighlight({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
