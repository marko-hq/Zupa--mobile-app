class SavedPost {
  final String id;
  final String platform;
  final String content;
  final String originalText;
  final List<String> principlesUsed;
  final String? explanation;
  final List<String> hashtags;
  final String? toneUsed;
  final bool isFavorited;
  final String? collectionId;
  final String? imageBase64;
  final String? imageMimeType;
  final String createdAt;

  const SavedPost({
    required this.id,
    required this.platform,
    required this.content,
    required this.originalText,
    required this.principlesUsed,
    this.explanation,
    required this.hashtags,
    this.toneUsed,
    required this.isFavorited,
    this.collectionId,
    this.imageBase64,
    this.imageMimeType,
    required this.createdAt,
  });

  factory SavedPost.fromJson(Map<String, dynamic> json) => SavedPost(
        id: json['id'] as String,
        platform: json['platform'] as String,
        content: json['content'] as String,
        originalText: json['original_text'] as String? ?? '',
        principlesUsed: (json['principles_used'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        explanation: json['explanation'] as String?,
        hashtags: (json['hashtags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        toneUsed: json['tone_used'] as String?,
        isFavorited: json['is_favorited'] as bool? ?? false,
        collectionId: json['collection_id'] as String?,
        imageBase64: json['image_base64'] as String?,
        imageMimeType: json['image_mime_type'] as String?,
        createdAt: json['created_at'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'platform': platform,
        'content': content,
        'original_text': originalText,
        'principles_used': principlesUsed,
        'explanation': explanation,
        'hashtags': hashtags,
        'tone_used': toneUsed,
        'is_favorited': isFavorited,
        'collection_id': collectionId,
        'image_base64': imageBase64,
        'image_mime_type': imageMimeType,
        'created_at': createdAt,
      };

  SavedPost copyWith({
    bool? isFavorited,
    String? collectionId,
  }) =>
      SavedPost(
        id: id,
        platform: platform,
        content: content,
        originalText: originalText,
        principlesUsed: principlesUsed,
        explanation: explanation,
        hashtags: hashtags,
        toneUsed: toneUsed,
        isFavorited: isFavorited ?? this.isFavorited,
        collectionId: collectionId ?? this.collectionId,
        imageBase64: imageBase64,
        imageMimeType: imageMimeType,
        createdAt: createdAt,
      );
}

class Collection {
  final String id;
  final String name;
  final String? description;
  final int postCount;
  final String createdAt;
  final String updatedAt;

  const Collection({
    required this.id,
    required this.name,
    this.description,
    required this.postCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Collection.fromJson(Map<String, dynamic> json) => Collection(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        postCount: json['post_count'] as int? ?? 0,
        createdAt: json['created_at'] as String? ?? '',
        updatedAt: json['updated_at'] as String? ?? '',
      );
}

class PostsResponse {
  final List<SavedPost> posts;
  final int total;
  final int page;
  final int perPage;
  final int totalPages;

  const PostsResponse({
    required this.posts,
    required this.total,
    required this.page,
    required this.perPage,
    required this.totalPages,
  });

  factory PostsResponse.fromJson(Map<String, dynamic> json) => PostsResponse(
        posts: (json['posts'] as List<dynamic>)
            .map((e) => SavedPost.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int? ?? 0,
        page: json['page'] as int? ?? 1,
        perPage: json['per_page'] as int? ?? 20,
        totalPages: json['total_pages'] as int? ?? 1,
      );
}
