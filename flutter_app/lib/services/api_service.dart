import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants.dart';
import '../models/user.dart';
import '../models/workspace.dart';
import '../models/post.dart';
import '../models/subscription.dart';
import '../models/prompt.dart';

// In-memory token — avoids async reads in interceptors
String? _token;

void setApiToken(String? token) {
  _token = token;
}

String? getApiToken() => _token;

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  // Callback for 401 handling — set by auth provider
  void Function()? onUnauthorized;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: kApiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await _storage.delete(key: kSecureStorageTokenKey);
            setApiToken(null);
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List) return detail.map((d) => d['msg']).join(', ');
    }
    return e.message ?? 'An error occurred';
  }

  // ─── Auth ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      final res = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
        'remember_me': rememberMe,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final res = await _dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        'full_name': fullName,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException catch (_) {
      // Always clear local token even if server call fails
    }
  }

  Future<User> getMe() async {
    try {
      final res = await _dio.get('/auth/me');
      return User.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<User> updateMe({String? fullName, String? avatarUrl}) async {
    try {
      final res = await _dio.patch('/auth/me', data: {
        if (fullName != null) 'full_name': fullName,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      });
      return User.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> verifyEmail(String token) async {
    try {
      final res =
          await _dio.post('/auth/verify-email', data: {'token': token});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> resendVerification(String email) async {
    try {
      final res = await _dio
          .post('/auth/resend-verification', data: {'email': email});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final res =
          await _dio.post('/auth/forgot-password', data: {'email': email});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      final res = await _dio.post('/auth/reset-password',
          data: {'token': token, 'new_password': newPassword});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final res = await _dio.post('/auth/change-password', data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<SubscriptionInfo> getSubscription() async {
    try {
      final res = await _dio.get('/auth/subscription');
      return SubscriptionInfo.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> submitFingerprint(String fingerprint) async {
    try {
      final res = await _dio
          .post('/auth/submit-fingerprint', data: {'fingerprint': fingerprint});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> getTrialStatus() async {
    try {
      final res = await _dio.get('/auth/trial-status');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<UserPreferences> getPreferences() async {
    try {
      final res = await _dio.get('/auth/preferences');
      return UserPreferences.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<UserPreferences> updatePreferences(
      Map<String, dynamic> prefs) async {
    try {
      final res = await _dio.patch('/auth/preferences', data: prefs);
      return UserPreferences.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Tones ────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTones() async {
    try {
      final res = await _dio.get('/tones');
      final data = res.data as Map<String, dynamic>;
      return (data['tones'] as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Workspaces ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getWorkspaces() async {
    try {
      final res = await _dio.get('/workspaces');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> getActiveWorkspace() async {
    try {
      final res = await _dio.get('/workspaces/active');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> getWorkspace(String workspaceId) async {
    try {
      final res = await _dio.get('/workspaces/$workspaceId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Workspace> createWorkspace(Map<String, dynamic> data) async {
    try {
      final res = await _dio.post('/workspaces', data: data);
      return Workspace.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Workspace> updateWorkspace(
      String workspaceId, Map<String, dynamic> data) async {
    try {
      final res = await _dio.patch('/workspaces/$workspaceId', data: data);
      return Workspace.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> deleteWorkspace(String workspaceId) async {
    try {
      await _dio.delete('/workspaces/$workspaceId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> activateWorkspace(String workspaceId) async {
    try {
      final res =
          await _dio.post('/workspaces/$workspaceId/activate');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<List<WorkspaceService>> getWorkspaceServices(
      String workspaceId) async {
    try {
      final res = await _dio.get('/workspaces/$workspaceId/services');
      final data = res.data as Map<String, dynamic>;
      return (data['services'] as List<dynamic>)
          .map((e) =>
              WorkspaceService.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<WorkspaceService> createWorkspaceService(
      String workspaceId, Map<String, dynamic> data) async {
    try {
      final res =
          await _dio.post('/workspaces/$workspaceId/services', data: data);
      return WorkspaceService.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<List<WorkspacePersona>> getWorkspacePersonas(
      String workspaceId) async {
    try {
      final res = await _dio.get('/workspaces/$workspaceId/personas');
      final data = res.data as Map<String, dynamic>;
      return (data['personas'] as List<dynamic>)
          .map((e) =>
              WorkspacePersona.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Posts ────────────────────────────────────────────────────────────────

  Future<SavedPost> savePost(Map<String, dynamic> data) async {
    try {
      final res = await _dio.post('/posts', data: data);
      return SavedPost.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<PostsResponse> getPosts({
    String? platform,
    bool? isFavorited,
    String? collectionId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final res = await _dio.get('/posts', queryParameters: {
        if (platform != null) 'platform': platform,
        if (isFavorited != null) 'is_favorited': isFavorited,
        if (collectionId != null) 'collection_id': collectionId,
        if (search != null && search.isNotEmpty) 'search': search,
        'page': page,
        'per_page': perPage,
      });
      return PostsResponse.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<SavedPost> toggleFavorite(
      String postId, bool isFavorited) async {
    try {
      final res = await _dio.patch('/posts/$postId/favorite',
          data: {'is_favorited': isFavorited});
      return SavedPost.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<SavedPost> updatePostCollection(
      String postId, String? collectionId) async {
    try {
      final res = await _dio.patch('/posts/$postId/collection',
          data: {'collection_id': collectionId});
      return SavedPost.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _dio.delete('/posts/$postId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Collections ─────────────────────────────────────────────────────────

  Future<List<Collection>> getCollections() async {
    try {
      final res = await _dio.get('/collections');
      final data = res.data as Map<String, dynamic>;
      return (data['collections'] as List<dynamic>)
          .map((e) => Collection.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Collection> createCollection(String name,
      {String? description}) async {
    try {
      final res = await _dio.post('/collections', data: {
        'name': name,
        if (description != null) 'description': description,
      });
      return Collection.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> deleteCollection(String collectionId) async {
    try {
      await _dio.delete('/collections/$collectionId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Prompts ─────────────────────────────────────────────────────────────

  Future<PromptsResponse> getPrompts() async {
    try {
      final res = await _dio.get('/prompts');
      return PromptsResponse.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> savePrompt(String promptText,
      {String? displayName}) async {
    try {
      final res = await _dio.post('/prompts', data: {
        'prompt_text': promptText,
        if (displayName != null) 'display_name': displayName,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> deletePrompt(String promptId) async {
    try {
      await _dio.delete('/prompts/$promptId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> reorderPrompts(List<String> promptIds) async {
    try {
      await _dio.put('/prompts/reorder', data: {'prompt_ids': promptIds});
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Social ───────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getSocialPlatforms() async {
    try {
      final res = await _dio.get('/social/platforms');
      return (res.data as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getSocialAccounts() async {
    try {
      final res = await _dio.get('/social/accounts');
      return (res.data as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> disconnectSocialAccount(String accountId) async {
    try {
      await _dio.delete('/social/accounts/$accountId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> getSocialConnectUrl(String platform) async {
    try {
      final res = await _dio.get('/social/connect/$platform');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> getUserSocialKeys() async {
    try {
      final res = await _dio.get('/social/keys');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> updateUserSocialKeys(
      Map<String, dynamic> keys) async {
    try {
      final res = await _dio.patch('/social/keys', data: keys);
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Workspace Research ───────────────────────────────────────────────────

  Future<Workspace> researchCompany(
      String workspaceId, String url) async {
    try {
      final res = await _dio.post('/workspaces/$workspaceId/research',
          data: {'url': url});
      return Workspace.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Services ─────────────────────────────────────────────────────────────

  Future<void> deleteWorkspaceService(
      String workspaceId, String serviceId) async {
    try {
      await _dio.delete('/workspaces/$workspaceId/services/$serviceId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── Personas ─────────────────────────────────────────────────────────────

  Future<WorkspacePersona> createPersona(
      String workspaceId, Map<String, dynamic> data) async {
    try {
      final res =
          await _dio.post('/workspaces/$workspaceId/personas', data: data);
      return WorkspacePersona.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<WorkspacePersona> updatePersona(
      String workspaceId, String personaId, Map<String, dynamic> data) async {
    try {
      final res = await _dio.patch(
          '/workspaces/$workspaceId/personas/$personaId',
          data: data);
      return WorkspacePersona.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<void> deletePersona(String workspaceId, String personaId) async {
    try {
      await _dio.delete('/workspaces/$workspaceId/personas/$personaId');
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<WorkspacePersona> setPrimaryPersona(
      String workspaceId, String personaId) async {
    try {
      final res = await _dio
          .post('/workspaces/$workspaceId/personas/$personaId/set-primary');
      return WorkspacePersona.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<List<WorkspacePersona>> generatePersonas(String workspaceId) async {
    try {
      final res =
          await _dio.post('/workspaces/$workspaceId/personas/generate');
      final data = res.data as Map<String, dynamic>;
      return (data['personas'] as List<dynamic>)
          .map((e) => WorkspacePersona.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // ─── AI Images ────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> generateAiImage({
    required String platform,
    required String prompt,
    String? postContent,
    String? serviceId,
    String? imageStylePreference,
  }) async {
    try {
      final res = await _dio.post('/ai-image/generate', data: {
        'text': prompt,
        'platform': platform,
        if (postContent != null) 'post_content': postContent,
        if (serviceId != null) 'service_id': serviceId,
        if (imageStylePreference != null)
          'image_style_preference': imageStylePreference,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  Future<Map<String, dynamic>> editAiImage({
    required String originalPrompt,
    required String editInstruction,
    required String platform,
    required int currentEditCount,
    String? previousImageBase64,
  }) async {
    try {
      final res = await _dio.post('/ai-image/edit', data: {
        'original_prompt': originalPrompt,
        'edit_instruction': editInstruction,
        'platform': platform,
        'current_edit_count': currentEditCount,
        if (previousImageBase64 != null)
          'previous_image_base64': previousImageBase64,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _extractError(e);
    }
  }

  // fire-and-forget: cache AI image server-side
  Future<void> cacheAIImage(
      String platform, Map<String, dynamic> image) async {
    try {
      await _dio.post('/ai-image/cache', data: {
        'platform': platform,
        'image_base64': image['image_base64'],
        'image_prompt': image['image_prompt'],
        'mime_type': image['mime_type'] ?? 'image/png',
        if (image['edit_count'] != null) 'edit_count': image['edit_count'],
      });
    } on DioException catch (_) {
      // non-critical, ignore
    }
  }
}
