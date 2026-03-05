class ImageMode {
  static const String none = 'none';
  static const String stock = 'stock';
  static const String aiGenerate = 'ai_generate';
}

class TextOverlay {
  final String text;
  final double x; // percentage 0–100, center-anchored left offset
  final double y; // percentage 0–100, top offset
  final double? fontSize; // default 16
  final String? bgColor; // CSS rgba/hex, default 'rgba(0,0,0,0.65)'
  final double? width; // % of container width; null = auto

  const TextOverlay({
    required this.text,
    required this.x,
    required this.y,
    this.fontSize,
    this.bgColor,
    this.width,
  });

  TextOverlay copyWith({
    String? text,
    double? x,
    double? y,
    double? fontSize,
    String? bgColor,
    double? width,
    bool clearWidth = false,
  }) =>
      TextOverlay(
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        fontSize: fontSize ?? this.fontSize,
        bgColor: bgColor ?? this.bgColor,
        width: clearWidth ? null : (width ?? this.width),
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'x': x,
        'y': y,
        if (fontSize != null) 'font_size': fontSize,
        if (bgColor != null) 'bg_color': bgColor,
        if (width != null) 'width': width,
      };

  factory TextOverlay.fromJson(Map<String, dynamic> json) => TextOverlay(
        text: json['text'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        fontSize: (json['font_size'] as num?)?.toDouble(),
        bgColor: json['bg_color'] as String?,
        width: (json['width'] as num?)?.toDouble(),
      );
}

class AIGeneratedImage {
  final String? imageBase64;
  final String? imageUrl;
  final String imagePrompt;
  final String? mimeType;
  final bool success;
  final String? error;
  final int editCount; // starts at 0
  final TextOverlay? textOverlay;

  const AIGeneratedImage({
    this.imageBase64,
    this.imageUrl,
    required this.imagePrompt,
    this.mimeType,
    required this.success,
    this.error,
    this.editCount = 0,
    this.textOverlay,
  });

  AIGeneratedImage copyWith({
    String? imageBase64,
    String? imageUrl,
    String? imagePrompt,
    String? mimeType,
    bool? success,
    String? error,
    int? editCount,
    TextOverlay? textOverlay,
    bool clearTextOverlay = false,
    bool clearError = false,
  }) =>
      AIGeneratedImage(
        imageBase64: imageBase64 ?? this.imageBase64,
        imageUrl: imageUrl ?? this.imageUrl,
        imagePrompt: imagePrompt ?? this.imagePrompt,
        mimeType: mimeType ?? this.mimeType,
        success: success ?? this.success,
        error: clearError ? null : (error ?? this.error),
        editCount: editCount ?? this.editCount,
        textOverlay:
            clearTextOverlay ? null : (textOverlay ?? this.textOverlay),
      );

  factory AIGeneratedImage.fromJson(Map<String, dynamic> json) =>
      AIGeneratedImage(
        imageBase64: json['image_base64'] as String?,
        imageUrl: json['image_url'] as String?,
        imagePrompt: json['image_prompt'] as String? ?? '',
        mimeType: json['mime_type'] as String?,
        success: json['success'] as bool? ?? false,
        error: json['error'] as String?,
        editCount: json['edit_count'] as int? ?? 0,
        textOverlay: json['text_overlay'] != null
            ? TextOverlay.fromJson(
                json['text_overlay'] as Map<String, dynamic>)
            : null,
      );
}

class PlatformTone {
  final String platform;
  final String tone;

  const PlatformTone({required this.platform, required this.tone});

  Map<String, dynamic> toJson() => {'platform': platform, 'tone': tone};
}

class GenerateRequest {
  final String text;
  final List<String> platforms;
  final List<PlatformTone>? platformTones;
  final String imageMode;
  final String? serviceId;
  final List<String>? serviceIds;
  final String? personaId;
  final List<String>? personaIds;
  final bool forceRegenerate;
  final String? imageStylePreference;

  const GenerateRequest({
    required this.text,
    required this.platforms,
    this.platformTones,
    this.imageMode = ImageMode.none,
    this.serviceId,
    this.serviceIds,
    this.personaId,
    this.personaIds,
    this.forceRegenerate = false,
    this.imageStylePreference,
  });

  GenerateRequest copyWith({
    String? text,
    List<String>? platforms,
    List<PlatformTone>? platformTones,
    String? imageMode,
    String? serviceId,
    List<String>? serviceIds,
    String? personaId,
    List<String>? personaIds,
    bool? forceRegenerate,
    String? imageStylePreference,
  }) =>
      GenerateRequest(
        text: text ?? this.text,
        platforms: platforms ?? this.platforms,
        platformTones: platformTones ?? this.platformTones,
        imageMode: imageMode ?? this.imageMode,
        serviceId: serviceId ?? this.serviceId,
        serviceIds: serviceIds ?? this.serviceIds,
        personaId: personaId ?? this.personaId,
        personaIds: personaIds ?? this.personaIds,
        forceRegenerate: forceRegenerate ?? this.forceRegenerate,
        imageStylePreference: imageStylePreference ?? this.imageStylePreference,
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'platforms': platforms,
        if (platformTones != null)
          'platform_tones': platformTones!.map((t) => t.toJson()).toList(),
        'image_mode': imageMode,
        if (serviceId != null) 'service_id': serviceId,
        if (serviceIds != null) 'service_ids': serviceIds,
        if (personaId != null) 'persona_id': personaId,
        if (personaIds != null) 'persona_ids': personaIds,
        'force_regenerate': forceRegenerate,
        if (imageStylePreference != null)
          'image_style_preference': imageStylePreference,
      };
}

class PostVariation {
  final String content;
  final String hookType;
  final List<String> hashtags;

  const PostVariation({
    required this.content,
    required this.hookType,
    required this.hashtags,
  });

  factory PostVariation.fromJson(Map<String, dynamic> json) => PostVariation(
        content: json['content'] as String,
        hookType: json['hook_type'] as String? ?? 'bold_statement',
        hashtags: (json['hashtags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
      );
}

class PlatformPostWithVariations {
  final String platform;
  final List<PostVariation> variations;
  final List<String> principlesUsed;
  final String toneUsed;
  final String explanation;
  final int? recommendedImageIndex;

  const PlatformPostWithVariations({
    required this.platform,
    required this.variations,
    required this.principlesUsed,
    required this.toneUsed,
    required this.explanation,
    this.recommendedImageIndex,
  });

  factory PlatformPostWithVariations.fromJson(Map<String, dynamic> json) =>
      PlatformPostWithVariations(
        platform: json['platform'] as String,
        variations: (json['variations'] as List<dynamic>)
            .map((e) => PostVariation.fromJson(e as Map<String, dynamic>))
            .toList(),
        principlesUsed: (json['principles_used'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        toneUsed: json['tone_used'] as String? ?? '',
        explanation: json['explanation'] as String? ?? '',
        recommendedImageIndex: json['recommended_image_index'] as int?,
      );
}

class UnifiedImage {
  final String id;
  final String url;
  final String thumbnail;
  final String photographer;
  final String photographerUrl;
  final String downloadUrl;
  final int width;
  final int height;
  final String? description;
  final String source;
  final String attribution;

  const UnifiedImage({
    required this.id,
    required this.url,
    required this.thumbnail,
    required this.photographer,
    required this.photographerUrl,
    required this.downloadUrl,
    required this.width,
    required this.height,
    this.description,
    required this.source,
    required this.attribution,
  });

  factory UnifiedImage.fromJson(Map<String, dynamic> json) => UnifiedImage(
        id: json['id'] as String,
        url: json['url'] as String,
        thumbnail: json['thumbnail'] as String? ?? json['url'] as String,
        photographer: json['photographer'] as String? ?? '',
        photographerUrl: json['photographer_url'] as String? ?? '',
        downloadUrl: json['download_url'] as String? ?? json['url'] as String,
        width: json['width'] as int? ?? 0,
        height: json['height'] as int? ?? 0,
        description: json['description'] as String?,
        source: json['source'] as String? ?? 'pexels',
        attribution: json['attribution'] as String? ?? '',
      );
}

class GenerationHistoryEntry {
  final String id;
  final DateTime timestamp;
  final String promptText;
  final List<String> platforms;
  final List<PlatformPostWithVariations> posts;
  final List<UnifiedImage> images;
  final Map<String, int> platformImageRecommendations;
  final bool isDuplicate;
  final Map<String, String> analysis;
  final List<String> principlesUsed;
  final Map<String, int> selectedVariationIndices;
  final Map<String, AIGeneratedImage?> aiGeneratedImages;

  const GenerationHistoryEntry({
    required this.id,
    required this.timestamp,
    required this.promptText,
    required this.platforms,
    required this.posts,
    required this.images,
    required this.platformImageRecommendations,
    required this.isDuplicate,
    required this.analysis,
    required this.principlesUsed,
    required this.selectedVariationIndices,
    required this.aiGeneratedImages,
  });
}

class GenerationState {
  final bool isStreaming;
  final List<PlatformPostWithVariations> posts;
  final List<UnifiedImage> images;
  final Map<String, int> platformImageRecommendations;
  final String? error;
  final bool isDuplicate;
  final Map<String, String> analysis;
  final List<String> principlesUsed;
  final Map<String, int> selectedVariationIndices;
  final Map<String, AIGeneratedImage?> aiGeneratedImages; // keyed by platform
  final Map<String, bool> aiImageLoading;
  final Map<String, String?> aiImageError;
  final List<GenerationHistoryEntry> history;

  const GenerationState({
    this.isStreaming = false,
    this.posts = const [],
    this.images = const [],
    this.platformImageRecommendations = const {},
    this.error,
    this.isDuplicate = false,
    this.analysis = const {},
    this.principlesUsed = const [],
    this.selectedVariationIndices = const {},
    this.aiGeneratedImages = const {},
    this.aiImageLoading = const {},
    this.aiImageError = const {},
    this.history = const [],
  });

  GenerationState copyWith({
    bool? isStreaming,
    List<PlatformPostWithVariations>? posts,
    List<UnifiedImage>? images,
    Map<String, int>? platformImageRecommendations,
    String? error,
    bool? isDuplicate,
    Map<String, String>? analysis,
    List<String>? principlesUsed,
    Map<String, int>? selectedVariationIndices,
    Map<String, AIGeneratedImage?>? aiGeneratedImages,
    Map<String, bool>? aiImageLoading,
    Map<String, String?>? aiImageError,
    List<GenerationHistoryEntry>? history,
  }) =>
      GenerationState(
        isStreaming: isStreaming ?? this.isStreaming,
        posts: posts ?? this.posts,
        images: images ?? this.images,
        platformImageRecommendations:
            platformImageRecommendations ?? this.platformImageRecommendations,
        error: error,
        isDuplicate: isDuplicate ?? this.isDuplicate,
        analysis: analysis ?? this.analysis,
        principlesUsed: principlesUsed ?? this.principlesUsed,
        selectedVariationIndices:
            selectedVariationIndices ?? this.selectedVariationIndices,
        aiGeneratedImages: aiGeneratedImages ?? this.aiGeneratedImages,
        aiImageLoading: aiImageLoading ?? this.aiImageLoading,
        aiImageError: aiImageError ?? this.aiImageError,
        history: history ?? this.history,
      );
}

class ToneOption {
  final String id;
  final String name;
  final String description;

  const ToneOption({
    required this.id,
    required this.name,
    required this.description,
  });

  factory ToneOption.fromJson(Map<String, dynamic> json) => ToneOption(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
      );
}
