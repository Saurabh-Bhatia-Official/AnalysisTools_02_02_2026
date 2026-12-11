import 'package:flutter/material.dart';
import '../../../models/user_profile.dart';

/// Modal dialog for editing authenticated user profile details and preferences.
class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _headlineCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _skillsCtrl;
  late final TextEditingController _rolesCtrl;
  late final TextEditingController _locationsPrefCtrl;
  late bool _remoteOnly;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _headlineCtrl = TextEditingController(text: p.headline ?? '');
    _phoneCtrl = TextEditingController(text: p.phone ?? '');
    _locationCtrl = TextEditingController(text: p.location ?? '');
    _skillsCtrl = TextEditingController(text: p.skills.join(', '));
    _rolesCtrl = TextEditingController(
      text: p.jobPreferences.targetRoles.join(', '),
    );
    _locationsPrefCtrl = TextEditingController(
      text: p.jobPreferences.preferredLocations.join(', '),
    );
    _remoteOnly = p.jobPreferences.remoteOnly;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _skillsCtrl.dispose();
    _rolesCtrl.dispose();
    _locationsPrefCtrl.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String input) => input
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profile & Preferences'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? 'Full name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _headlineCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Professional Headline',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _skillsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Skills (comma-separated)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _rolesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Target Roles (comma-separated)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationsPrefCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Preferred Locations (comma-separated)',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Remote Only'),
                  value: _remoteOnly,
                  onChanged: (v) => setState(() => _remoteOnly = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              widget.profile.copyWith(
                fullName: _nameCtrl.text.trim(),
                headline: _headlineCtrl.text.trim(),
                phone: _phoneCtrl.text.trim(),
                location: _locationCtrl.text.trim(),
                skills: _splitCsv(_skillsCtrl.text),
                jobPreferences: widget.profile.jobPreferences.copyWith(
                  targetRoles: _splitCsv(_rolesCtrl.text),
                  preferredLocations: _splitCsv(_locationsPrefCtrl.text),
                  remoteOnly: _remoteOnly,
                ),
              ),
            );
          },
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}
