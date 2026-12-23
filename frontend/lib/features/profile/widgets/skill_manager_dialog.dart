import 'package:flutter/material.dart';

class SkillManagerDialog extends StatefulWidget {
  const SkillManagerDialog({super.key, required this.skills});

  final List<String> skills;

  @override
  State<SkillManagerDialog> createState() => _SkillManagerDialogState();
}

class _SkillManagerDialogState extends State<SkillManagerDialog> {
  final _skillController = TextEditingController();
  late final List<String> _skills;
  String? _error;

  @override
  void initState() {
    super.initState();
    _skills = List<String>.of(widget.skills);
  }

  @override
  void dispose() {
    _skillController.dispose();
    super.dispose();
  }

  void _addSkill() {
    final skill = _skillController.text.trim();
    if (skill.isEmpty) {
      setState(() => _error = 'Enter a skill name.');
      return;
    }
    if (_skills.any(
      (existing) => existing.toLowerCase() == skill.toLowerCase(),
    )) {
      setState(() => _error = 'That skill is already in your profile.');
      return;
    }
    setState(() {
      _skills.add(skill);
      _skillController.clear();
      _error = null;
    });
  }

  Future<void> _renameSkill(String current) async {
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit skill'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Skill name'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || updated == null) return;
    if (updated.isEmpty) {
      setState(() => _error = 'Skill name cannot be empty.');
      return;
    }
    if (_skills.any(
      (skill) =>
          skill != current && skill.toLowerCase() == updated.toLowerCase(),
    )) {
      setState(() => _error = 'That skill is already in your profile.');
      return;
    }
    setState(() {
      _skills[_skills.indexOf(current)] = updated;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Manage skills'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _skillController,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Add a skill',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _addSkill(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Add skill',
                  onPressed: _addSkill,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Flexible(
              child: _skills.isEmpty
                  ? const Center(child: Text('No skills added yet.'))
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final skill in _skills)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(skill),
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  tooltip: 'Edit $skill',
                                  onPressed: () => _renameSkill(skill),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: 'Remove $skill',
                                  onPressed: () => setState(() {
                                    _skills.remove(skill);
                                    _error = null;
                                  }),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, List<String>.of(_skills)),
          child: const Text('Save skills'),
        ),
      ],
    );
  }
}
