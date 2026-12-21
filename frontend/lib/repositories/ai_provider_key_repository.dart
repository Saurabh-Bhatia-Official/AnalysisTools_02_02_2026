import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/ai_provider_key.dart';

class AIProviderKeyRepository {
  AIProviderKeyRepository(this._api);

  final ApiClient _api;

  Future<List<AIProviderKey>> fetchKeys() async {
    final data = await _api.get(ApiEndpoints.aiProviderKeys);
    if (data is! List) {
      throw const FormatException('Unexpected AI API key response from API.');
    }
    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Unexpected AI API key item from API.');
      }
      return AIProviderKey.fromJson(item);
    }).toList();
  }

  Future<AIProviderKey> addKey({
    required AIProvider provider,
    required String keyName,
    required String apiKey,
  }) async {
    final data = await _api.post(
      ApiEndpoints.aiProviderKeys,
      data: {
        'provider': provider.apiValue,
        'keyName': keyName.trim(),
        'apiKey': apiKey,
      },
    );
    return _parseKey(data);
  }

  Future<AIProviderKey> updateKey({
    required String id,
    required String keyName,
    String? apiKey,
  }) async {
    final data = await _api.put(
      ApiEndpoints.aiProviderKey(id),
      data: {
        'keyName': keyName.trim(),
        if (apiKey != null && apiKey.trim().isNotEmpty) 'apiKey': apiKey,
      },
    );
    return _parseKey(data);
  }

  Future<void> deleteKey(String id) async {
    await _api.delete(ApiEndpoints.aiProviderKey(id));
  }

  Future<AIProviderKey> setActive(String id, {required bool active}) async {
    final data = await _api.patch(
      ApiEndpoints.aiProviderKeyStatus(id, active: active),
    );
    return _parseKey(data);
  }

  AIProviderKey _parseKey(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected AI API key response from API.');
    }
    return AIProviderKey.fromJson(data);
  }
}
