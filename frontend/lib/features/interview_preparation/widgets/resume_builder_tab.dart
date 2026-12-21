import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../models/resume_draft.dart';
import '../../../models/user_profile.dart';
import '../providers/interview_provider.dart';

/// Interactive Resume Builder allowing users to compose, preview, copy, and save their own resume.
class ResumeBuilderTab extends ConsumerStatefulWidget {
  const ResumeBuilderTab({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  ConsumerState<ResumeBuilderTab> createState() => _ResumeBuilderTabState();
}

class _ResumeBuilderTabState extends ConsumerState<ResumeBuilderTab> {
  final _nameCtrl = TextEditingController();
  final _roleCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _skillCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = ref.read(resumeBuilderProvider);
    _syncControllers(draft);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final error = await ref
          .read(resumeBuilderProvider.notifier)
          .loadFromServer();
      if (!mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      _syncControllers(ref.read(resumeBuilderProvider));
      setState(() {});
    });
  }

  void _syncControllers(ResumeDraft draft) {
    _nameCtrl.text = draft.fullName;
    _roleCtrl.text = draft.targetRole;
    _emailCtrl.text = draft.email;
    _phoneCtrl.text = draft.phone;
    _locationCtrl.text = draft.location;
    _summaryCtrl.text = draft.summary;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _summaryCtrl.dispose();
    _skillCtrl.dispose();
    super.dispose();
  }

  void _pushBasicInfo() {
    ref
        .read(resumeBuilderProvider.notifier)
        .updateBasicInfo(
          fullName: _nameCtrl.text,
          targetRole: _roleCtrl.text,
          email: _emailCtrl.text,
          phone: _phoneCtrl.text,
          location: _locationCtrl.text,
          summary: _summaryCtrl.text,
        );
  }

  Future<void> _addExperienceDialog({
    ExperienceItem? initial,
    int? editIndex,
  }) async {
    final titleCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final periodCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    titleCtrl.text = initial?.title ?? '';
    companyCtrl.text = initial?.company ?? '';
    periodCtrl.text = initial?.period ?? '';
    descCtrl.text = initial?.description ?? '';
    final formKey = GlobalKey<FormState>();

    final item = await showDialog<ExperienceItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          editIndex == null ? 'Add Work Experience' : 'Edit Work Experience',
        ),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Job Title'),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: companyCtrl,
                    decoration: const InputDecoration(labelText: 'Company'),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: periodCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Period (e.g. 2022 - Present)',
                    ),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Key Achievements',
                    ),
                  ),
                ],
              ),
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
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(ctx).pop(
                ExperienceItem(
                  title: titleCtrl.text.trim(),
                  company: companyCtrl.text.trim(),
                  period: periodCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                ),
              );
            },
            child: Text(editIndex == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );

    if (item != null) {
      final notifier = ref.read(resumeBuilderProvider.notifier);
      if (editIndex == null) {
        notifier.addExperience(item);
      } else {
        notifier.updateExperienceAt(editIndex, item);
      }
    }
  }

  Future<void> _addEducationDialog({
    EducationItem? initial,
    int? editIndex,
  }) async {
    final degreeCtrl = TextEditingController();
    final instCtrl = TextEditingController();
    final periodCtrl = TextEditingController();
    final gradeCtrl = TextEditingController();
    degreeCtrl.text = initial?.degree ?? '';
    instCtrl.text = initial?.institution ?? '';
    periodCtrl.text = initial?.period ?? '';
    gradeCtrl.text = initial?.grade ?? '';
    final formKey = GlobalKey<FormState>();

    final item = await showDialog<EducationItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null ? 'Add Education' : 'Edit Education'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: degreeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Degree / Program',
                  ),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: instCtrl,
                  decoration: const InputDecoration(labelText: 'Institution'),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: periodCtrl,
                  decoration: const InputDecoration(labelText: 'Years'),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: gradeCtrl,
                  decoration: const InputDecoration(labelText: 'Grade'),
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
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(ctx).pop(
                EducationItem(
                  degree: degreeCtrl.text.trim(),
                  institution: instCtrl.text.trim(),
                  period: periodCtrl.text.trim(),
                  grade: gradeCtrl.text.trim(),
                ),
              );
            },
            child: Text(editIndex == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );

    if (item != null) {
      final notifier = ref.read(resumeBuilderProvider.notifier);
      if (editIndex == null) {
        notifier.addEducation(item);
      } else {
        notifier.updateEducationAt(editIndex, item);
      }
    }
  }

  Future<void> _addProjectDialog({
    ResumeProject? initial,
    int? editIndex,
  }) async {
    final nameCtrl = TextEditingController(text: initial?.name ?? '');
    final roleCtrl = TextEditingController(text: initial?.role ?? '');
    final periodCtrl = TextEditingController(text: initial?.period ?? '');
    final descriptionCtrl = TextEditingController(
      text: initial?.description ?? '',
    );
    final technologiesCtrl = TextEditingController(
      text: initial?.technologies.join(', ') ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final project = await showDialog<ResumeProject>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null ? 'Add Project' : 'Edit Project'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Project Name',
                    ),
                    validator: (value) =>
                        (value?.trim().isEmpty ?? true) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Role (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: periodCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Period (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: technologiesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Technologies (comma separated)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descriptionCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description / Outcomes',
                    ),
                  ),
                ],
              ),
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
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(ctx).pop(
                ResumeProject(
                  name: nameCtrl.text.trim(),
                  role: roleCtrl.text.trim(),
                  period: periodCtrl.text.trim(),
                  description: descriptionCtrl.text.trim(),
                  technologies: technologiesCtrl.text
                      .split(',')
                      .map((item) => item.trim())
                      .where((item) => item.isNotEmpty)
                      .toList(),
                ),
              );
            },
            child: Text(editIndex == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );

    if (project != null) {
      final notifier = ref.read(resumeBuilderProvider.notifier);
      if (editIndex == null) {
        notifier.addProject(project);
      } else {
        notifier.updateProjectAt(editIndex, project);
      }
    }
  }

  Future<void> _downloadPdf() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref
          .read(resumeBuilderProvider.notifier)
          .downloadPdf();
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: 'resume.pdf',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
    } on ApiException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FormatException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Unable to save the resume PDF.'),
          ),
        );
      }
    }
  }

  Future<void> _copyPlainText(ResumeDraft draft) async {
    final buf = StringBuffer();
    if (draft.fullName.isNotEmpty) buf.writeln(draft.fullName.toUpperCase());
    if (draft.targetRole.isNotEmpty) buf.writeln(draft.targetRole);
    final contacts = [
      draft.email,
      draft.phone,
      draft.location,
    ].where((s) => s.trim().isNotEmpty).join(' | ');
    if (contacts.isNotEmpty) buf.writeln(contacts);
    if (draft.summary.isNotEmpty) {
      buf.writeln('\nSUMMARY\n${draft.summary}');
    }
    if (draft.skills.isNotEmpty) {
      buf.writeln('\nSKILLS\n${draft.skills.join(', ')}');
    }
    if (draft.experiences.isNotEmpty) {
      buf.writeln('\nEXPERIENCE');
      for (final e in draft.experiences) {
        buf.writeln('${e.title} — ${e.company} (${e.period})');
        if (e.description.isNotEmpty) buf.writeln(e.description);
      }
    }
    if (draft.education.isNotEmpty) {
      buf.writeln('\nEDUCATION');
      for (final ed in draft.education) {
        buf.writeln('${ed.degree} — ${ed.institution} (${ed.period})');
      }
    }
    if (draft.projects.isNotEmpty) {
      buf.writeln('\nPROJECTS');
      for (final project in draft.projects) {
        buf.writeln(project.name);
        if (project.role.isNotEmpty) buf.writeln(project.role);
        if (project.period.isNotEmpty) buf.writeln(project.period);
        if (project.technologies.isNotEmpty) {
          buf.writeln('Technologies: ${project.technologies.join(', ')}');
        }
        if (project.description.isNotEmpty) buf.writeln(project.description);
      }
    }

    await Clipboard.setData(ClipboardData(text: buf.toString().trim()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resume text copied to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(resumeBuilderProvider);

    final editorCard = AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resume Builder Form',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () {
                  ref.read(resumeBuilderProvider.notifier).reset();
                  _syncControllers(const ResumeDraft());
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => _pushBasicInfo(),
            decoration: const InputDecoration(labelText: 'Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _roleCtrl,
            onChanged: (_) => _pushBasicInfo(),
            decoration: const InputDecoration(labelText: 'Target Role'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _emailCtrl,
                  onChanged: (_) => _pushBasicInfo(),
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _phoneCtrl,
                  onChanged: (_) => _pushBasicInfo(),
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locationCtrl,
            onChanged: (_) => _pushBasicInfo(),
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _summaryCtrl,
            maxLines: 3,
            onChanged: (_) => _pushBasicInfo(),
            decoration: const InputDecoration(
              labelText: 'Professional Summary',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          Text('Skills', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _skillCtrl,
                  onSubmitted: (val) {
                    ref.read(resumeBuilderProvider.notifier).addSkill(val);
                    _skillCtrl.clear();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Add a skill (e.g. Dart, Spring Boot)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  ref
                      .read(resumeBuilderProvider.notifier)
                      .addSkill(_skillCtrl.text);
                  _skillCtrl.clear();
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (draft.skills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in draft.skills)
                  InputChip(
                    label: Text(s),
                    onDeleted: () =>
                        ref.read(resumeBuilderProvider.notifier).removeSkill(s),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Experience (${draft.experiences.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              OutlinedButton.icon(
                onPressed: _addExperienceDialog,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Experience'),
              ),
            ],
          ),
          for (var i = 0; i < draft.experiences.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(draft.experiences[i].title),
              subtitle: Text(
                '${draft.experiences[i].company} • ${draft.experiences[i].period}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit experience',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _addExperienceDialog(
                      initial: draft.experiences[i],
                      editIndex: i,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete experience',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => ref
                        .read(resumeBuilderProvider.notifier)
                        .removeExperienceAt(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Education (${draft.education.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              OutlinedButton.icon(
                onPressed: _addEducationDialog,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Education'),
              ),
            ],
          ),
          for (var i = 0; i < draft.education.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(draft.education[i].degree),
              subtitle: Text(
                '${draft.education[i].institution} • ${draft.education[i].period}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit education',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _addEducationDialog(
                      initial: draft.education[i],
                      editIndex: i,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete education',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => ref
                        .read(resumeBuilderProvider.notifier)
                        .removeEducationAt(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Projects (${draft.projects.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              OutlinedButton.icon(
                onPressed: _addProjectDialog,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Project'),
              ),
            ],
          ),
          for (var i = 0; i < draft.projects.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(draft.projects[i].name),
              subtitle: Text(
                [
                  draft.projects[i].role,
                  draft.projects[i].period,
                ].where((value) => value.isNotEmpty).join(' • '),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit project',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _addProjectDialog(
                      initial: draft.projects[i],
                      editIndex: i,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete project',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => ref
                        .read(resumeBuilderProvider.notifier)
                        .removeProjectAt(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final err = await ref
                      .read(resumeBuilderProvider.notifier)
                      .saveToServer();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ?? 'Resume draft saved to Career Portal API.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: const Text('Save Draft'),
              ),
              OutlinedButton.icon(
                onPressed: draft.isEmpty ? null : () => _copyPlainText(draft),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy Text'),
              ),
              OutlinedButton.icon(
                onPressed: draft.isEmpty ? null : _downloadPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                label: const Text('Download PDF'),
              ),
            ],
          ),
        ],
      ),
    );

    final previewCard = AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.preview_outlined, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Live Resume Preview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          if (draft.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Start typing your details on the left to preview your structured ATS-ready resume.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else ...[
            Text(
              draft.fullName.isNotEmpty ? draft.fullName : 'Your Name',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (draft.targetRole.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                draft.targetRole,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              [
                draft.email,
                draft.phone,
                draft.location,
              ].where((s) => s.trim().isNotEmpty).join(' • '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (draft.summary.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('SUMMARY', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(draft.summary, style: Theme.of(context).textTheme.bodyLarge),
            ],
            if (draft.skills.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('SKILLS', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final s in draft.skills) Chip(label: Text(s))],
              ),
            ],
            if (draft.experiences.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'EXPERIENCE',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              for (final e in draft.experiences) ...[
                Text(
                  '${e.title} • ${e.company}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(e.period, style: Theme.of(context).textTheme.bodySmall),
                if (e.description.isNotEmpty) Text(e.description),
                const SizedBox(height: 8),
              ],
            ],
            if (draft.education.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('EDUCATION', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              for (final ed in draft.education) ...[
                Text(
                  '${ed.degree} • ${ed.institution}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(ed.period, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
              ],
            ],
            if (draft.projects.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('PROJECTS', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              for (final project in draft.projects) ...[
                Text(
                  project.name,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (project.role.isNotEmpty || project.period.isNotEmpty)
                  Text(
                    [
                      project.role,
                      project.period,
                    ].where((value) => value.isNotEmpty).join(' • '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (project.technologies.isNotEmpty)
                  Text('Technologies: ${project.technologies.join(', ')}'),
                if (project.description.isNotEmpty) Text(project.description),
                const SizedBox(height: 6),
              ],
            ],
          ],
        ],
      ),
    );

    return SingleChildScrollView(
      padding: widget.padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 940) {
            return Column(
              children: [editorCard, const SizedBox(height: 16), previewCard],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: editorCard),
              const SizedBox(width: 20),
              Expanded(child: previewCard),
            ],
          );
        },
      ),
    );
  }
}
