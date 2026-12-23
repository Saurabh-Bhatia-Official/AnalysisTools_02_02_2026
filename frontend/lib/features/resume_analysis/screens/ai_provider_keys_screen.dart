import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/ai_provider_key.dart';
import '../../../repositories/repositories_provider.dart';
import '../providers/analysis_provider.dart';

class AIProviderKeysScreen extends ConsumerWidget {
  const AIProviderKeysScreen({super.key});

  Future<void> _openKeyForm(
    BuildContext context,
    WidgetRef ref, {
    AIProviderKey? keyRecord,
  }) async {
    final form = await showDialog<_APIKeyFormData>(
      context: context,
      builder: (context) => _APIKeyFormDialog(keyRecord: keyRecord),
    );
    if (form == null) return;

    try {
      final repository = ref.read(aiProviderKeyRepositoryProvider);
      if (keyRecord == null) {
        await repository.addKey(
          provider: form.provider!,
          keyName: form.keyName,
          apiKey: form.apiKey!,
        );
      } else {
        await repository.updateKey(
          id: keyRecord.id,
          keyName: form.keyName,
          apiKey: form.apiKey,
        );
      }
      ref.invalidate(aiProviderKeysProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              keyRecord == null
                  ? 'AI provider key added.'
                  : 'AI provider key updated.',
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FormatException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _deleteKey(
    BuildContext context,
    WidgetRef ref,
    AIProviderKey keyRecord,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete provider key?'),
        content: Text(
          'Remove ${keyRecord.keyName} for ${keyRecord.provider.displayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(aiProviderKeyRepositoryProvider).deleteKey(keyRecord.id);
      ref.invalidate(aiProviderKeysProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('AI provider key deleted.')),
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    AIProviderKey keyRecord,
    bool active,
  ) async {
    try {
      await ref
          .read(aiProviderKeyRepositoryProvider)
          .setActive(keyRecord.id, active: active);
      ref.invalidate(aiProviderKeysProvider);
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FormatException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keysAsync = ref.watch(aiProviderKeysProvider);
    final padding = Responsive.pagePadding(context);

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'AI Provider Keys',
            subtitle: 'Manage your private API keys for OpenAI, Gemini, Claude, and Llama (Groq).',
            trailing: FilledButton.icon(
              onPressed: () => _openKeyForm(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add API Key'),
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primaryGreen,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Keys are sent securely to the backend for encrypted storage. '
                    'Only masked values are returned to this app; the full key '
                    'is never shown again.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          keysAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => ErrorStateView(
              title: 'Unable to load provider keys',
              message: error.toString(),
              onRetry: () => ref.invalidate(aiProviderKeysProvider),
            ),
            data: (keys) {
              if (keys.isEmpty) {
                return EmptyStateView(
                  icon: Icons.key_outlined,
                  title: 'No AI Provider Keys',
                  message: 'Add a key for one of the supported providers before running an analysis.',
                  actionLabel: 'Add API Key',
                  onAction: () => _openKeyForm(context, ref),
                );
              }
              return Column(
                children: [
                  for (final keyRecord in keys) ...[
                    AppCard(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 620;
                          final details = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                keyRecord.provider.displayName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                keyRecord.keyName,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                keyRecord.maskedKey,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          );
                          final actions = Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                tooltip: 'Edit provider key',
                                onPressed: () => _openKeyForm(
                                  context,
                                  ref,
                                  keyRecord: keyRecord,
                                ),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete provider key',
                                onPressed: () =>
                                    _deleteKey(context, ref, keyRecord),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          );
                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                details,
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _KeyStatusBadge(active: keyRecord.active),
                                    Switch(
                                      value: keyRecord.active,
                                      onChanged: (active) => _setActive(
                                        context,
                                        ref,
                                        keyRecord,
                                        active,
                                      ),
                                    ),
                                    const Spacer(),
                                    actions,
                                  ],
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: details),
                              _KeyStatusBadge(active: keyRecord.active),
                              Switch(
                                value: keyRecord.active,
                                onChanged: (active) =>
                                    _setActive(context, ref, keyRecord, active),
                              ),
                              actions,
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KeyStatusBadge extends StatelessWidget {
  const _KeyStatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(
        active ? Icons.check_circle_outline : Icons.pause_circle_outline,
        size: 16,
      ),
      label: Text(active ? 'Active' : 'Inactive'),
    );
  }
}

class _APIKeyFormData {
  const _APIKeyFormData({
    required this.provider,
    required this.keyName,
    required this.apiKey,
  });

  final AIProvider? provider;
  final String keyName;
  final String? apiKey;
}

class _APIKeyFormDialog extends StatefulWidget {
  const _APIKeyFormDialog({this.keyRecord});

  final AIProviderKey? keyRecord;

  @override
  State<_APIKeyFormDialog> createState() => _APIKeyFormDialogState();
}

class _APIKeyFormDialogState extends State<_APIKeyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _apiKeyController;
  AIProvider _provider = AIProvider.openAI;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.keyRecord?.keyName ?? '',
    );
    _apiKeyController = TextEditingController();
    _provider = widget.keyRecord?.provider ?? AIProvider.openAI;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _APIKeyFormData(
        provider: widget.keyRecord == null ? _provider : null,
        keyName: _nameController.text.trim(),
        apiKey: _apiKeyController.text.isEmpty ? null : _apiKeyController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.keyRecord != null;
    return AlertDialog(
      title: Text(editing ? 'Edit API Key' : 'Add API Key'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!editing)
                  DropdownButtonFormField<AIProvider>(
                    initialValue: _provider,
                    decoration: const InputDecoration(labelText: 'Provider'),
                    items: [
                for (final provider in AIProvider.values.where((provider) => provider != AIProvider.ollama))
                        DropdownMenuItem(
                          value: provider,
                          child: Text(provider.displayName),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _provider = value);
                    },
                  ),
                TextFormField(
                  controller: _nameController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Key name',
                    hintText: 'e.g. Personal OpenAI key',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name for this key.'
                      : null,
                ),
                TextFormField(
                  controller: _apiKeyController,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: editing
                        ? 'Replace API key (optional)'
                        : 'API key',
                    helperText: editing
                        ? 'Leave blank to keep the current key.'
                        : 'The full key is not displayed after saving.',
                  ),
                  validator: (value) =>
                      !editing && (value == null || value.trim().isEmpty)
                      ? 'Enter an API key.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(editing ? 'Save' : 'Add')),
      ],
    );
  }
}
