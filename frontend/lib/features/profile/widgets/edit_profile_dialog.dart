import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/user_profile.dart';

/// Comprehensive modal dialog for editing profile details, education, experience,
/// categorized skills, and career preferences.
class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({
    super.key,
    required this.profile,
    this.initialTab = 0,
  });

  final UserProfile profile;
  final int initialTab;

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Personal
  late final TextEditingController _nameCtrl;
  late final TextEditingController _headlineCtrl;
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _locationCtrl;
  String? _localPhotoPath;
  late bool _showEmail;
  late bool _showPhone;
  late bool _isAvailableForWork;

  // Lists
  late List<EducationItem> _education;
  late List<ExperienceItem> _experiences;
  late List<SkillEntry> _skills;

  // Skill quick-add
  final _skillInputCtrl = TextEditingController();
  String _skillCategory = 'Technical';
  String _skillProficiency = 'Intermediate';

  // Preferences
  late final TextEditingController _rolesCtrl;
  late final TextEditingController _locationsPrefCtrl;
  late final TextEditingController _minLpaCtrl;
  late final TextEditingController _maxLpaCtrl;
  late Set<String> _workModes;
  String _noticePeriod = 'Immediate';

  static const _noticeOptions = [
    'Immediate',
    '15 Days',
    '30 Days',
    '60 Days',
    '90 Days',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4),
    );
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _headlineCtrl = TextEditingController(text: p.headline ?? '');
    _summaryCtrl = TextEditingController(text: p.summary ?? '');
    _phoneCtrl = TextEditingController(text: p.phone ?? '');
    _locationCtrl = TextEditingController(text: p.location ?? '');
    _localPhotoPath = p.localPhotoPath;
    _showEmail = p.showEmail;
    _showPhone = p.showPhone;
    _isAvailableForWork = p.isAvailableForWork;

    _education = [...p.sortedEducation];
    _experiences = [...p.experiences];
    _skills = [...p.effectiveSkills];

    _rolesCtrl = TextEditingController(
      text: p.jobPreferences.targetRoles.join(', '),
    );
    _locationsPrefCtrl = TextEditingController(
      text: p.jobPreferences.preferredLocations.join(', '),
    );
    _minLpaCtrl = TextEditingController(
      text: p.jobPreferences.minCompensationLpa?.toString() ?? '',
    );
    _maxLpaCtrl = TextEditingController(
      text: p.jobPreferences.maxCompensationLpa?.toString() ?? '',
    );
    _workModes = {
      ...p.jobPreferences.workModes,
      if (p.jobPreferences.remoteOnly) 'Remote',
    };
    _noticePeriod = _noticeOptions.contains(p.jobPreferences.noticePeriod)
        ? p.jobPreferences.noticePeriod!
        : 'Immediate';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _summaryCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _skillInputCtrl.dispose();
    _rolesCtrl.dispose();
    _locationsPrefCtrl.dispose();
    _minLpaCtrl.dispose();
    _maxLpaCtrl.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String input) => input
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _pickPhoto() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    final path = result?.files.firstOrNull?.path;
    if (path != null && mounted) {
      setState(() => _localPhotoPath = path);
    }
  }

  void _addSkill() {
    final name = _skillInputCtrl.text.trim();
    if (name.isEmpty) return;
    if (_skills.any((s) => s.name.toLowerCase() == name.toLowerCase())) return;
    setState(() {
      _skills.add(
        SkillEntry(
          name: name,
          category: _skillCategory,
          proficiency: _skillProficiency,
        ),
      );
      _skillInputCtrl.clear();
    });
  }

  Future<void> _editEducation({int? index}) async {
    final existing = index != null ? _education[index] : null;
    final degreeCtrl = TextEditingController(text: existing?.degree ?? '');
    final instCtrl = TextEditingController(text: existing?.institution ?? '');
    final fieldCtrl = TextEditingController(text: existing?.fieldOfStudy ?? '');
    final periodCtrl = TextEditingController(text: existing?.period ?? '');
    final yearCtrl = TextEditingController(
      text: existing?.graduationYear?.toString() ?? '',
    );
    final gradeCtrl = TextEditingController(text: existing?.grade ?? '');
    final achCtrl = TextEditingController(text: existing?.achievements ?? '');
    String scoreType = existing?.scoreType ?? 'CGPA';

    final saved = await showDialog<EducationItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          title: Text(existing == null ? 'Add Education' : 'Edit Education'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: degreeCtrl,
                    decoration: const InputDecoration(labelText: 'Degree *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: instCtrl,
                    decoration: const InputDecoration(
                      labelText: 'University / Institution *',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: fieldCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Field of Study',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: periodCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Tenure (e.g. 2020 - 2024)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: yearCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Grad Year',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      DropdownButton<String>(
                        value: scoreType,
                        items: const [
                          DropdownMenuItem(value: 'CGPA', child: Text('CGPA')),
                          DropdownMenuItem(
                            value: 'Percentage',
                            child: Text('Percentage'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setInner(() => scoreType = v);
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: gradeCtrl,
                          decoration: InputDecoration(
                            labelText: scoreType == 'CGPA'
                                ? 'CGPA (e.g. 8.9/10)'
                                : 'Percentage (e.g. 86%)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: achCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Academic Achievements',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (degreeCtrl.text.trim().isEmpty ||
                    instCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.of(ctx).pop(
                  EducationItem(
                    degree: degreeCtrl.text.trim(),
                    institution: instCtrl.text.trim(),
                    fieldOfStudy: fieldCtrl.text.trim(),
                    period: periodCtrl.text.trim().isEmpty
                        ? yearCtrl.text.trim()
                        : periodCtrl.text.trim(),
                    graduationYear: int.tryParse(yearCtrl.text.trim()),
                    scoreType: scoreType,
                    grade: gradeCtrl.text.trim().isEmpty
                        ? null
                        : gradeCtrl.text.trim(),
                    achievements: achCtrl.text.trim(),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    for (final c in [
      degreeCtrl,
      instCtrl,
      fieldCtrl,
      periodCtrl,
      yearCtrl,
      gradeCtrl,
      achCtrl,
    ]) {
      c.dispose();
    }
    if (saved == null || !mounted) return;
    setState(() {
      if (index != null) {
        _education[index] = saved;
      } else {
        _education.add(saved);
      }
      _education.sort((a, b) => b.sortYear.compareTo(a.sortYear));
    });
  }

  Future<void> _editExperience({int? index}) async {
    final existing = index != null ? _experiences[index] : null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final companyCtrl = TextEditingController(text: existing?.company ?? '');
    final periodCtrl = TextEditingController(text: existing?.period ?? '');
    final yearsCtrl = TextEditingController(
      text: existing?.yearsOfExperience?.toString() ?? '',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final delivCtrl = TextEditingController(
      text: existing?.deliverables.join('\n') ?? '',
    );
    String empType = existing?.employmentType ?? 'Full-Time';
    bool isCurrent = existing?.isCurrent ?? false;

    final saved = await showDialog<ExperienceItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          title: Text(
            existing == null ? 'Add Work Experience' : 'Edit Work Experience',
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Job Title *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: companyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Company Name *',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: empType,
                          decoration: const InputDecoration(
                            labelText: 'Employment Type',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Full-Time',
                              child: Text('Full-Time'),
                            ),
                            DropdownMenuItem(
                              value: 'Internship',
                              child: Text('Internship'),
                            ),
                            DropdownMenuItem(
                              value: 'Part-Time',
                              child: Text('Part-Time'),
                            ),
                            DropdownMenuItem(
                              value: 'Contract',
                              child: Text('Contract'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setInner(() => empType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: yearsCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(labelText: 'Years'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: periodCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tenure (e.g. 2022 - Present)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Currently working here'),
                    value: isCurrent,
                    onChanged: (v) => setInner(() => isCurrent = v),
                  ),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Key Responsibilities',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: delivCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Key Deliverables (one per line)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty ||
                    companyCtrl.text.trim().isEmpty) {
                  return;
                }
                final deliverables = delivCtrl.text
                    .split('\n')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                Navigator.of(ctx).pop(
                  ExperienceItem(
                    title: titleCtrl.text.trim(),
                    company: companyCtrl.text.trim(),
                    period: periodCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    employmentType: empType,
                    isCurrent: isCurrent,
                    deliverables: deliverables,
                    yearsOfExperience: double.tryParse(yearsCtrl.text.trim()),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    for (final c in [
      titleCtrl,
      companyCtrl,
      periodCtrl,
      yearsCtrl,
      descCtrl,
      delivCtrl,
    ]) {
      c.dispose();
    }
    if (saved == null || !mounted) return;
    setState(() {
      if (index != null) {
        _experiences[index] = saved;
      } else {
        _experiences.add(saved);
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final minLpa = double.tryParse(_minLpaCtrl.text.trim());
    final maxLpa = double.tryParse(_maxLpaCtrl.text.trim());
    Navigator.of(context).pop(
      widget.profile.copyWith(
        fullName: _nameCtrl.text.trim(),
        headline: _headlineCtrl.text.trim(),
        summary: _summaryCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        localPhotoPath: _localPhotoPath,
        clearLocalPhoto: _localPhotoPath == null,
        showEmail: _showEmail,
        showPhone: _showPhone,
        isAvailableForWork: _isAvailableForWork,
        detailedSkills: _skills,
        experiences: _experiences,
        education: _education,
        jobPreferences: widget.profile.jobPreferences.copyWith(
          targetRoles: _splitCsv(_rolesCtrl.text),
          preferredLocations: _splitCsv(_locationsPrefCtrl.text),
          workModes: _workModes.toList(),
          remoteOnly:
              _workModes.length == 1 && _workModes.contains('Remote'),
          minCompensationLpa: minLpa,
          maxCompensationLpa: maxLpa,
          noticePeriod: _noticePeriod,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profile & Career Details'),
      content: SizedBox(
        width: 620,
        height: 480,
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: AppColors.primaryGreen,
                tabs: const [
                  Tab(text: 'Personal'),
                  Tab(text: 'Education'),
                  Tab(text: 'Experience'),
                  Tab(text: 'Skills'),
                  Tab(text: 'Preferences'),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPersonalTab(),
                    _buildEducationTab(),
                    _buildExperienceTab(),
                    _buildSkillsTab(),
                    _buildPreferencesTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save Profile')),
      ],
    );
  }

  Widget _buildPersonalTab() {
    final hasLocalPhoto =
        !kIsWeb &&
        _localPhotoPath != null &&
        _localPhotoPath!.isNotEmpty &&
        File(_localPhotoPath!).existsSync();
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.lightGreen,
                backgroundImage:
                    hasLocalPhoto ? FileImage(File(_localPhotoPath!)) : null,
                child: !hasLocalPhoto
                    ? const Icon(Icons.person_outline, color: AppColors.darkGreen)
                    : null,
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Choose Profile Photo'),
              ),
              if (_localPhotoPath != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() => _localPhotoPath = null),
                  child: const Text('Remove'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Full Name *'),
            validator: (v) =>
                (v?.trim().isEmpty ?? true) ? 'Full name is required' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _headlineCtrl,
            decoration: const InputDecoration(
              labelText: 'Professional Headline',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _summaryCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Profile Summary'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(labelText: 'Current City'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Available for Work'),
            value: _isAvailableForWork,
            onChanged: (v) => setState(() => _isAvailableForWork = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Display Email on Profile'),
            value: _showEmail,
            onChanged: (v) => setState(() => _showEmail = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Display Phone on Profile'),
            value: _showPhone,
            onChanged: (v) => setState(() => _showPhone = v),
          ),
        ],
      ),
    );
  }

  Widget _buildEducationTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Sorted chronologically (newest first)'),
            FilledButton.icon(
              onPressed: () => _editEducation(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Education'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _education.isEmpty
              ? const Center(child: Text('No education records added yet.'))
              : ListView.separated(
                  itemCount: _education.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final ed = _education[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${ed.degree}${ed.fieldOfStudy.isEmpty ? '' : ' • ${ed.fieldOfStudy}'}',
                      ),
                      subtitle: Text(
                        '${ed.institution} (${ed.period})'
                        '${ed.grade != null ? ' • ${ed.scoreType}: ${ed.grade}' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editEducation(index: index),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                            onPressed: () =>
                                setState(() => _education.removeAt(index)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildExperienceTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Track past, current & internship roles'),
            FilledButton.icon(
              onPressed: () => _editExperience(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Experience'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _experiences.isEmpty
              ? const Center(child: Text('No work experience added yet.'))
              : ListView.separated(
                  itemCount: _experiences.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final exp = _experiences[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${exp.title} • ${exp.employmentType}'),
                      subtitle: Text(
                        '${exp.company} • ${exp.period}${exp.isCurrent ? ' (Current)' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editExperience(index: index),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                            onPressed: () =>
                                setState(() => _experiences.removeAt(index)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSkillsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _skillInputCtrl,
                onSubmitted: (_) => _addSkill(),
                decoration: const InputDecoration(labelText: 'Skill Name'),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: _skillCategory,
              items: const [
                DropdownMenuItem(value: 'Technical', child: Text('Technical')),
                DropdownMenuItem(value: 'Domain', child: Text('Domain')),
                DropdownMenuItem(value: 'Soft', child: Text('Soft')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _skillCategory = v);
              },
            ),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: _skillProficiency,
              items: const [
                DropdownMenuItem(value: 'Beginner', child: Text('Beginner')),
                DropdownMenuItem(
                  value: 'Intermediate',
                  child: Text('Intermediate'),
                ),
                DropdownMenuItem(value: 'Advanced', child: Text('Advanced')),
                DropdownMenuItem(value: 'Expert', child: Text('Expert')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _skillProficiency = v);
              },
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _addSkill, child: const Text('Add')),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _skills.isEmpty
              ? const Center(child: Text('No skills tagged yet.'))
              : ListView.builder(
                  itemCount: _skills.length,
                  itemBuilder: (context, index) {
                    final s = _skills[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: IconButton(
                        tooltip: 'Highlight as primary skill',
                        icon: Icon(
                          s.isPrimary ? Icons.star_rounded : Icons.star_border,
                          color: s.isPrimary
                              ? AppColors.warning
                              : AppColors.secondaryText,
                        ),
                        onPressed: () => setState(() {
                          _skills[index] = s.copyWith(isPrimary: !s.isPrimary);
                        }),
                      ),
                      title: Text(s.name),
                      subtitle: Text('${s.category} • ${s.proficiency}'),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                        onPressed: () =>
                            setState(() => _skills.removeAt(index)),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPreferencesTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _rolesCtrl,
            decoration: const InputDecoration(
              labelText: 'Desired Job Titles (comma-separated)',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _locationsPrefCtrl,
            decoration: const InputDecoration(
              labelText: 'Preferred Cities (comma-separated)',
            ),
          ),
          const SizedBox(height: 12),
          Text('Work Modes', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ['Remote', 'Hybrid', 'Onsite']
                .map(
                  (mode) => FilterChip(
                    label: Text(mode),
                    selected: _workModes.contains(mode),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _workModes.add(mode);
                      } else {
                        _workModes.remove(mode);
                      }
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minLpaCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Min Expected (LPA)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _maxLpaCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Max Expected (LPA)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _noticePeriod,
            decoration: const InputDecoration(labelText: 'Notice Period'),
            items: _noticeOptions
                .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _noticePeriod = v);
            },
          ),
        ],
      ),
    );
  }
}
