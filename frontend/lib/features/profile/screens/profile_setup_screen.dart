import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../models/user_profile.dart';
import '../../authentication/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _headlineController = TextEditingController();
  final _locationController = TextEditingController();
  final _skillsController = TextEditingController();
  final _rolesController = TextEditingController();
  final _preferredLocationsController = TextEditingController();
  final _experienceTitleController = TextEditingController();
  final _experienceCompanyController = TextEditingController();
  final _experiencePeriodController = TextEditingController();
  final _experienceDescriptionController = TextEditingController();
  final _educationDegreeController = TextEditingController();
  final _educationInstitutionController = TextEditingController();
  final _educationPeriodController = TextEditingController();
  final _educationGradeController = TextEditingController();
  final _salaryController = TextEditingController();
  final _noticePeriodController = TextEditingController();
  bool _remoteOnly = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).value?.user;
    _nameController = TextEditingController(text: user?.fullName ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _locationController.dispose();
    _skillsController.dispose();
    _rolesController.dispose();
    _preferredLocationsController.dispose();
    _experienceTitleController.dispose();
    _experienceCompanyController.dispose();
    _experiencePeriodController.dispose();
    _experienceDescriptionController.dispose();
    _educationDegreeController.dispose();
    _educationInstitutionController.dispose();
    _educationPeriodController.dispose();
    _educationGradeController.dispose();
    _salaryController.dispose();
    _noticePeriodController.dispose();
    super.dispose();
  }

  List<String> _splitValues(String value) => value
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  String? _validateGroup(String? value, List<TextEditingController> group) {
    final hasAnyValue = group.any(
      (controller) => controller.text.trim().isNotEmpty,
    );
    if (hasAnyValue && (value == null || value.trim().isEmpty)) {
      return 'Complete all fields in this section';
    }
    return null;
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = ref.read(authProvider).value;
    final currentProfile = ref.read(profileProvider).value ?? auth?.user;
    if (currentProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load your account profile.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final experiences = [...currentProfile.experiences];
    if (_experienceTitleController.text.trim().isNotEmpty) {
      experiences.add(
        ExperienceItem(
          title: _experienceTitleController.text.trim(),
          company: _experienceCompanyController.text.trim(),
          period: _experiencePeriodController.text.trim(),
          description: _experienceDescriptionController.text.trim(),
        ),
      );
    }
    final education = [...currentProfile.education];
    if (_educationDegreeController.text.trim().isNotEmpty) {
      education.add(
        EducationItem(
          degree: _educationDegreeController.text.trim(),
          institution: _educationInstitutionController.text.trim(),
          period: _educationPeriodController.text.trim(),
          grade: _educationGradeController.text.trim().isEmpty
              ? null
              : _educationGradeController.text.trim(),
        ),
      );
    }

    final updatedProfile = currentProfile.copyWith(
      fullName: _nameController.text.trim(),
      headline: _headlineController.text.trim(),
      location: _locationController.text.trim(),
      skills: _splitValues(_skillsController.text),
      experiences: experiences,
      education: education,
      jobPreferences: currentProfile.jobPreferences.copyWith(
        targetRoles: _splitValues(_rolesController.text),
        preferredLocations: _splitValues(_preferredLocationsController.text),
        remoteOnly: _remoteOnly,
      ),
    );
    final error = await ref
        .read(profileProvider.notifier)
        .updateProfile(updatedProfile);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    context.go(AppRoutes.jobs);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value?.user;
    ref.listen(authProvider, (previous, next) {
      final name = next.value?.user?.fullName;
      if (_nameController.text.isEmpty && name != null) {
        _nameController.text = name;
      }
    });
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.work_outline_rounded,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'JobPortal+',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      Text(
                        'STEP 2 OF 3',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Create your profile',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your experience, skills, and job preferences to get personalized recommendations.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _StepMarker(
                        number: '1',
                        label: 'Account',
                        complete: true,
                      ),
                      _StepConnector(),
                      _StepMarker(number: '2', label: 'Profile', active: true),
                      _StepConnector(),
                      _StepMarker(number: '3', label: 'Jobs'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal details',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              controller: _nameController,
                              label: 'Full name',
                              icon: Icons.person_outline_rounded,
                              validator: (value) =>
                                  (value?.trim().isEmpty ?? true)
                                  ? 'Your name is required'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _field(
                              controller: _headlineController,
                              label: 'Professional headline',
                              hint: 'e.g. Java Developer',
                              icon: Icons.badge_outlined,
                            ),
                            const SizedBox(height: 14),
                            _field(
                              controller: _locationController,
                              label: 'Current location',
                              hint: 'City, country',
                              icon: Icons.location_on_outlined,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Experience & education',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              controller: _experienceTitleController,
                              label: 'Most recent role',
                              hint: 'Job title',
                              validator: (value) => _validateGroup(value, [
                                _experienceTitleController,
                                _experienceCompanyController,
                                _experiencePeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _experienceCompanyController,
                              label: 'Company',
                              validator: (value) => _validateGroup(value, [
                                _experienceTitleController,
                                _experienceCompanyController,
                                _experiencePeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _experiencePeriodController,
                              label: 'Dates',
                              hint: 'e.g. 2022 - Present',
                              validator: (value) => _validateGroup(value, [
                                _experienceTitleController,
                                _experienceCompanyController,
                                _experiencePeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _experienceDescriptionController,
                              label: 'Responsibilities / achievements',
                              hint: 'Optional summary of key work',
                              maxLines: 3,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _educationDegreeController,
                              label: 'Education',
                              hint: 'Degree or qualification',
                              validator: (value) => _validateGroup(value, [
                                _educationDegreeController,
                                _educationInstitutionController,
                                _educationPeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _educationInstitutionController,
                              label: 'School or institution',
                              validator: (value) => _validateGroup(value, [
                                _educationDegreeController,
                                _educationInstitutionController,
                                _educationPeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _educationPeriodController,
                              label: 'Graduation year',
                              validator: (value) => _validateGroup(value, [
                                _educationDegreeController,
                                _educationInstitutionController,
                                _educationPeriodController,
                              ]),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _educationGradeController,
                              label: 'CGPA / percentage (optional)',
                              hint: 'e.g. 8.4 CGPA',
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Job preferences',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              controller: _skillsController,
                              label: 'Skills',
                              hint: 'Separate skills with commas',
                              icon: Icons.auto_awesome_outlined,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _rolesController,
                              label: 'Preferred roles',
                              hint: 'e.g. Java Developer, Backend Engineer',
                              icon: Icons.work_outline_rounded,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _preferredLocationsController,
                              label: 'Preferred locations',
                              hint: 'Separate locations with commas',
                              icon: Icons.place_outlined,
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Show me remote-only roles'),
                              value: _remoteOnly,
                              onChanged: (value) =>
                                  setState(() => _remoteOnly = value),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _isSaving ? null : _saveProfile,
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.white,
                                        ),
                                      )
                                    : const Icon(Icons.arrow_forward_rounded),
                                label: Text(
                                  _isSaving
                                      ? 'Saving profile...'
                                      : 'Save & view recommended jobs',
                                ),
                              ),
                            ),
                            if (user?.email.isNotEmpty ?? false) ...[
                              const SizedBox(height: 10),
                              Center(
                                child: Text(
                                  'Creating profile for ${user!.email}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon),
      ),
    );
  }
}

class _StepMarker extends StatelessWidget {
  const _StepMarker({
    required this.number,
    required this.label,
    this.active = false,
    this.complete = false,
  });

  final String number;
  final String label;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final selected = active || complete;
    return Column(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: selected ? AppColors.primaryGreen : AppColors.border,
          foregroundColor: selected ? AppColors.white : AppColors.secondaryText,
          child: Text(complete ? '✓' : number),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: selected ? AppColors.primaryGreen : AppColors.secondaryText,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  const _StepConnector();

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Divider(
          color: AppColors.borderStrong,
          thickness: 2,
          indent: 12,
          endIndent: 12,
        ),
      ),
    );
  }
}
