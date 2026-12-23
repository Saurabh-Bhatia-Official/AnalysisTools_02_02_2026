enum AIProvider {
  openAI,
  gemini,
  claude,
  llama,
  ollama;

  String get apiValue => switch (this) {
    AIProvider.openAI => 'OPENAI',
    AIProvider.gemini => 'GEMINI',
    AIProvider.claude => 'ANTHROPIC',
    AIProvider.llama => 'META_LLAMA',
    AIProvider.ollama => 'OLLAMA',
  };

  String get displayName => switch (this) {
    AIProvider.openAI => 'OpenAI',
    AIProvider.gemini => 'Gemini',
    AIProvider.claude => 'Claude',
    AIProvider.llama => 'Llama (Groq)',
    AIProvider.ollama => 'Ollama (local)',
  };

  static AIProvider fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'OPENAI' => AIProvider.openAI,
      'GEMINI' => AIProvider.gemini,
      'ANTHROPIC' => AIProvider.claude,
      'META_LLAMA' => AIProvider.llama,
      'OLLAMA' => AIProvider.ollama,
      _ => throw FormatException('Unsupported AI provider: $value'),
    };
  }
}

class AIProviderKey {
  const AIProviderKey({
    required this.id,
    required this.provider,
    required this.keyName,
    required this.maskedKey,
    required this.active,
    this.createdAt,
  });

  final String id;
  final AIProvider provider;
  final String keyName;
  final String maskedKey;
  final bool active;
  final DateTime? createdAt;

  factory AIProviderKey.fromJson(Map<String, dynamic> json) {
    return AIProviderKey(
      id: json['id']?.toString() ?? '',
      provider: AIProvider.fromApiValue(json['provider']?.toString() ?? ''),
      keyName: json['keyName']?.toString() ?? '',
      maskedKey: json['maskedKey']?.toString() ?? '',
      active: json['active'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class ResumeAnalysisOptions {
  const ResumeAnalysisOptions({
    required this.provider,
    this.apiKeyId,
    required this.model,
    this.analysisType = 'COMPLETE',
    this.jobDescription,
    this.jobId,
  });

  final AIProvider provider;
  final String? apiKeyId;
  final String model;
  final String analysisType;
  final String? jobDescription;
  final String? jobId;

  Map<String, dynamic> toJson(String resumeId) {
    final parsedKeyId = apiKeyId == null ? null : int.tryParse(apiKeyId!);
    if (provider != AIProvider.ollama && parsedKeyId == null) {
      throw const FormatException('The selected AI API key has an invalid ID.');
    }

    return {
      'provider': provider.apiValue,
      if (parsedKeyId != null) 'apiKeyId': parsedKeyId,
      'model': model,
      'resumeId': int.tryParse(resumeId) ?? resumeId,
      'analysisType': analysisType,
      if (jobDescription != null && jobDescription!.trim().isNotEmpty)
        'jobDescription': jobDescription!.trim(),
      if (jobId != null) 'jobId': int.tryParse(jobId!) ?? jobId,
    };
  }
}
