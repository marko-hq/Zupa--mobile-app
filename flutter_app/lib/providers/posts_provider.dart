import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/post.dart';
import '../models/generate.dart';
import '../providers/workspace_provider.dart';
import '../services/api_service.dart';
import '../services/sse_service.dart';

class PostsState {
  final List<SavedPost> posts;
  final List<Collection> collections;
  final int total;
  final int page;
  final int totalPages;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  // Filters
  final String? filterPlatform;
  final bool filterFavorites;
  final String? filterCollectionId;
  final String searchQuery;

  const PostsState({
    this.posts = const [],
    this.collections = const [],
    this.total = 0,
    this.page = 1,
    this.totalPages = 1,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.filterPlatform,
    this.filterFavorites = false,
    this.filterCollectionId,
    this.searchQuery = '',
  });

  PostsState copyWith({
    List<SavedPost>? posts,
    List<Collection>? collections,
    int? total,
    int? page,
    int? totalPages,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    String? filterPlatform,
    bool? filterFavorites,
    String? filterCollectionId,
    String? searchQuery,
    bool clearError = false,
    bool clearFilterPlatform = false,
    bool clearFilterCollection = false,
  }) =>
      PostsState(
        posts: posts ?? this.posts,
        collections: collections ?? this.collections,
        total: total ?? this.total,
        page: page ?? this.page,
        totalPages: totalPages ?? this.totalPages,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        error: clearError ? null : (error ?? this.error),
        filterPlatform: clearFilterPlatform
            ? null
            : (filterPlatform ?? this.filterPlatform),
        filterFavorites: filterFavorites ?? this.filterFavorites,
        filterCollectionId: clearFilterCollection
            ? null
            : (filterCollectionId ?? this.filterCollectionId),
        searchQuery: searchQuery ?? this.searchQuery,
      );
}

class PostsNotifier extends Notifier<PostsState> {
  final _api = ApiService();

  @override
  PostsState build() => const PostsState();

  Future<void> loadPosts({bool refresh = false}) async {
    if (state.isLoading) return;

    final page = refresh ? 1 : state.page;
    state = state.copyWith(
      isLoading: refresh || page == 1,
      isLoadingMore: page > 1,
      clearError: true,
    );

    try {
      final response = await _api.getPosts(
        platform: state.filterPlatform,
        isFavorited: state.filterFavorites ? true : null,
        collectionId: state.filterCollectionId,
        search: state.searchQuery.isNotEmpty ? state.searchQuery : null,
        page: page,
      );

      final posts = refresh || page == 1
          ? response.posts
          : [...state.posts, ...response.posts];

      state = state.copyWith(
        posts: posts,
        total: response.total,
        page: response.page + 1,
        totalPages: response.totalPages,
        isLoading: false,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: e.toString(),
      );
    }
  }

  Future<void> loadCollections() async {
    try {
      final collections = await _api.getCollections();
      state = state.copyWith(collections: collections);
    } catch (_) {}
  }

  Future<void> toggleFavorite(String postId, bool isFavorited) async {
    // Optimistic update
    final posts = state.posts
        .map((p) => p.id == postId ? p.copyWith(isFavorited: isFavorited) : p)
        .toList();
    state = state.copyWith(posts: posts);

    try {
      final updated = await _api.toggleFavorite(postId, isFavorited);
      final updatedPosts = state.posts
          .map((p) => p.id == postId ? updated : p)
          .toList();
      state = state.copyWith(posts: updatedPosts);
    } catch (e) {
      // Revert
      final reverted = state.posts
          .map((p) =>
              p.id == postId ? p.copyWith(isFavorited: !isFavorited) : p)
          .toList();
      state = state.copyWith(posts: reverted, error: e.toString());
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _api.deletePost(postId);
      final posts = state.posts.where((p) => p.id != postId).toList();
      state = state.copyWith(
        posts: posts,
        total: state.total - 1,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void setFilter({
    String? platform,
    bool? favorites,
    String? collectionId,
    String? search,
  }) {
    state = state.copyWith(
      filterPlatform: platform,
      clearFilterPlatform: platform == null,
      filterFavorites: favorites ?? false,
      filterCollectionId: collectionId,
      clearFilterCollection: collectionId == null,
      searchQuery: search ?? '',
      page: 1,
    );
    loadPosts(refresh: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final postsProvider =
    NotifierProvider<PostsNotifier, PostsState>(PostsNotifier.new);

// ─── Generation State ─────────────────────────────────────────────────────

class GenerationNotifier extends Notifier<GenerationState> {
  final _sse = SseService();
  final _api = ApiService();
  GenerateRequest? _lastRequest;

  @override
  GenerationState build() => const GenerationState();

  Future<void> generate(GenerateRequest request) async {
    _lastRequest = request;
    final prevAiImages = state.aiGeneratedImages;
    final currentHistory = state.history;
    state = GenerationState(
      isStreaming: true,
      aiGeneratedImages: prevAiImages,
      history: currentHistory,
    );

    await _sse.generate(
      request: request,
      callbacks: SseCallbacks(
        onStarted: (platforms) {
          state = state.copyWith(isStreaming: true);
        },
        onPlatformPost: (post) {
          final posts = [...state.posts, post];
          final indices = Map<String, int>.from(state.selectedVariationIndices);
          indices[post.platform] = 0; // Default to first variation
          state = state.copyWith(
            posts: posts,
            selectedVariationIndices: indices,
          );
        },
        onImages: (images, recommendations) {
          state = state.copyWith(
            images: images,
            platformImageRecommendations: recommendations,
          );
        },
        onDuplicate: (posts, images) {
          if (posts.isEmpty) {
            // Cached data was empty (previous generation failed) —
            // auto force-regenerate instead of showing empty state
            forceRegenerate();
            return;
          }
          final indices = <String, int>{};
          for (final post in posts) {
            indices[post.platform] = 0;
          }
          state = GenerationState(
            posts: posts,
            images: images ?? [],
            isDuplicate: true,
            selectedVariationIndices: indices,
            aiGeneratedImages: state.aiGeneratedImages,
            history: state.history,
          );
        },
        onComplete: (analysis, principles) {
          final completedState = state.copyWith(
            isStreaming: false,
            analysis: analysis,
            principlesUsed: principles,
          );
          _pushToHistory(completedState);

          // Auto-save generation session to backend (fire-and-forget)
          // This feeds dashboard stats and generation history
          _saveGenerationSession(request, completedState);

          // Auto-trigger AI image generation if imageMode is ai_generate
          if (request.imageMode == ImageMode.aiGenerate) {
            _autoGenerateAIImages(request);
          }
        },
        onError: (error) {
          state = state.copyWith(isStreaming: false, error: error);
        },
      ),
    );
  }

  void setVariationIndex(String platform, int index) {
    final indices = Map<String, int>.from(state.selectedVariationIndices);
    indices[platform] = index;
    state = state.copyWith(selectedVariationIndices: indices);
  }

  Future<SavedPost?> savePost({
    required String platform,
    required String content,
    required String originalText,
    required List<String> principlesUsed,
    required String explanation,
    required List<String> hashtags,
    required String toneUsed,
    String? collectionId,
  }) async {
    try {
      final post = await _api.savePost({
        'platform': platform,
        'content': content,
        'original_text': originalText,
        'principles_used': principlesUsed,
        'explanation': explanation,
        'hashtags': hashtags,
        'tone_used': toneUsed,
        'is_favorited': false,
        if (collectionId != null) 'collection_id': collectionId,
      });
      return post;
    } catch (_) {
      return null;
    }
  }

  Future<void> forceRegenerate() async {
    if (_lastRequest == null) return;
    await generate(_lastRequest!.copyWith(forceRegenerate: true));
  }

  // ─── AI Image Actions ─────────────────────────────────────────────────────

  void setAIGeneratedImage(String platform, AIGeneratedImage? image) {
    final images =
        Map<String, AIGeneratedImage?>.from(state.aiGeneratedImages)
          ..[platform] = image;
    state = state.copyWith(aiGeneratedImages: images);
  }

  void setTextOverlay(String platform, TextOverlay? overlay) {
    final current = state.aiGeneratedImages[platform];
    if (current == null) return;
    final updated = current.copyWith(
        textOverlay: overlay, clearTextOverlay: overlay == null);
    final images =
        Map<String, AIGeneratedImage?>.from(state.aiGeneratedImages)
          ..[platform] = updated;
    state = state.copyWith(aiGeneratedImages: images);
  }

  void clearAIImages() {
    state = state.copyWith(
        aiGeneratedImages: {}, aiImageLoading: {}, aiImageError: {});
  }

  Future<void> generateAIImageForPlatform(
    String platform,
    String prompt, {
    String? postContent,
    String? serviceId,
    String? stylePreference,
  }) async {
    state = state.copyWith(
      aiImageLoading: {...state.aiImageLoading, platform: true},
      aiImageError: {...state.aiImageError, platform: null},
    );
    try {
      // Use provided postContent, or derive from current state
      if (postContent == null) {
        final post =
            state.posts.where((p) => p.platform == platform).firstOrNull;
        final idx = state.selectedVariationIndices[platform] ?? 0;
        postContent = (post != null && post.variations.isNotEmpty)
            ? post.variations[idx.clamp(0, post.variations.length - 1)].content
            : null;
      }

      final result = await _api.generateAiImage(
        platform: platform,
        prompt: prompt,
        postContent: postContent,
        serviceId: serviceId,
        imageStylePreference: stylePreference,
      );
      final imageData = result['image'] as Map<String, dynamic>?;
      if (imageData == null) throw 'Invalid response';
      final aiImage = AIGeneratedImage.fromJson(imageData);

      if (aiImage.success && aiImage.imageBase64 != null) {
        final hookText = (postContent ?? '')
            .split('\n')
            .firstWhere((l) => l.trim().isNotEmpty,
                orElse: () => 'Your text here');
        final imageWithOverlay = aiImage.copyWith(
          textOverlay:
              TextOverlay(text: hookText, x: 50, y: 10, fontSize: 16),
        );
        _api.cacheAIImage(platform, {
          'image_base64': aiImage.imageBase64,
          'image_prompt': aiImage.imagePrompt,
          'mime_type': aiImage.mimeType ?? 'image/png',
        }); // fire-and-forget
        state = state.copyWith(
          aiGeneratedImages: {
            ...state.aiGeneratedImages,
            platform: imageWithOverlay
          },
          aiImageLoading: {...state.aiImageLoading, platform: false},
        );
      } else {
        state = state.copyWith(
          aiImageLoading: {...state.aiImageLoading, platform: false},
          aiImageError: {
            ...state.aiImageError,
            platform: aiImage.error ?? 'Failed'
          },
        );
      }
    } catch (e) {
      state = state.copyWith(
        aiImageLoading: {...state.aiImageLoading, platform: false},
        aiImageError: {...state.aiImageError, platform: e.toString()},
      );
    }
  }

  Future<void> editAIImageForPlatform(
      String platform, String instruction, int maxEditsAllowed) async {
    final current = state.aiGeneratedImages[platform];
    if (current == null || current.imageBase64 == null) return;
    if (current.editCount >= maxEditsAllowed) {
      state = state.copyWith(aiImageError: {
        ...state.aiImageError,
        platform: 'Max edits reached ($maxEditsAllowed)',
      });
      return;
    }
    state = state.copyWith(
      aiImageLoading: {...state.aiImageLoading, platform: true},
      aiImageError: {...state.aiImageError, platform: null},
    );
    try {
      final result = await _api.editAiImage(
        originalPrompt: current.imagePrompt,
        editInstruction: instruction,
        platform: platform,
        currentEditCount: current.editCount,
        previousImageBase64: current.imageBase64,
      );
      final imageData = result['image'] as Map<String, dynamic>?;
      if (imageData == null) throw 'Invalid response';
      final edited = AIGeneratedImage.fromJson(imageData).copyWith(
        editCount: current.editCount + 1,
        textOverlay: current.textOverlay, // preserve existing overlay
      );
      state = state.copyWith(
        aiGeneratedImages: {...state.aiGeneratedImages, platform: edited},
        aiImageLoading: {...state.aiImageLoading, platform: false},
      );
    } catch (e) {
      state = state.copyWith(
        aiImageLoading: {...state.aiImageLoading, platform: false},
        aiImageError: {...state.aiImageError, platform: e.toString()},
      );
    }
  }

  /// Auto-save generation session to backend history.
  /// This is what populates dashboard stats (platform breakdown, total posts, etc.)
  void _saveGenerationSession(
      GenerateRequest request, GenerationState completedState) {
    final workspace = ref.read(activeWorkspaceProvider);
    if (workspace == null) return;

    // Build generated_data in the format the backend expects
    final generatedData = <String, dynamic>{};
    for (final post in completedState.posts) {
      generatedData[post.platform] = {
        'variants': post.variations.map((v) => v.content).toList(),
        'hashtags': post.variations.map((v) => v.hashtags).toList(),
        'hookTypes':
            post.variations.map((v) => v.hookType).toList(),
        'principlesUsed': post.principlesUsed,
        'explanation': post.explanation,
      };
    }

    final platformTones = <String, String?>{};
    if (request.platformTones != null) {
      for (final pt in request.platformTones!) {
        platformTones[pt.platform] = pt.tone;
      }
    }

    _api.saveGenerationSession(workspace.id, {
      'prompt_text': request.text,
      'platforms': request.platforms,
      'platform_tones': platformTones,
      if (request.serviceId != null) 'service_ids': [request.serviceId],
      if (request.personaIds != null) 'persona_ids': request.personaIds,
      'include_images': request.imageMode != ImageMode.none,
      'force_regenerate': request.forceRegenerate,
      'generated_data': generatedData,
      if (completedState.principlesUsed.isNotEmpty)
        'shared_principles': completedState.principlesUsed,
    }); // fire-and-forget
  }

  /// Auto-generate AI images for all platforms after generation completes.
  /// Mirrors the web app behavior: uses post content for context, no manual prompt.
  void _autoGenerateAIImages(GenerateRequest request) {
    for (final post in state.posts) {
      final idx = state.selectedVariationIndices[post.platform] ?? 0;
      final postContent = post.variations.isNotEmpty
          ? post.variations[idx.clamp(0, post.variations.length - 1)].content
          : null;
      generateAIImageForPlatform(
        post.platform,
        request.text,
        postContent: postContent,
        serviceId: request.serviceId,
        stylePreference: request.imageStylePreference,
      );
    }
  }

  void _pushToHistory(GenerationState completedState) {
    if (completedState.posts.isEmpty || _lastRequest == null) return;
    final entry = GenerationHistoryEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      promptText: _lastRequest!.text,
      platforms: _lastRequest!.platforms,
      posts: completedState.posts,
      images: completedState.images,
      platformImageRecommendations: completedState.platformImageRecommendations,
      isDuplicate: completedState.isDuplicate,
      analysis: completedState.analysis,
      principlesUsed: completedState.principlesUsed,
      selectedVariationIndices: completedState.selectedVariationIndices,
      aiGeneratedImages: completedState.aiGeneratedImages,
    );
    state = completedState.copyWith(
      history: [entry, ...completedState.history].take(5).toList(),
    );
  }

  void restoreFromHistory(GenerationHistoryEntry entry) {
    state = GenerationState(
      posts: entry.posts,
      images: entry.images,
      platformImageRecommendations: entry.platformImageRecommendations,
      isDuplicate: entry.isDuplicate,
      analysis: entry.analysis,
      principlesUsed: entry.principlesUsed,
      selectedVariationIndices: entry.selectedVariationIndices,
      aiGeneratedImages: entry.aiGeneratedImages,
      history: state.history,
    );
  }

  void cancel() {
    _sse.cancel();
    state = state.copyWith(isStreaming: false);
  }

  void reset() {
    _sse.cancel();
    state = GenerationState(history: state.history);
  }
}

final generationProvider =
    NotifierProvider<GenerationNotifier, GenerationState>(GenerationNotifier.new);
