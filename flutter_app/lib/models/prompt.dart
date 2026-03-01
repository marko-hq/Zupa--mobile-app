class SavedPrompt {
  final String id;
  final String promptText;
  final String displayName;
  final int displayOrder;
  final String createdAt;
  final String updatedAt;

  const SavedPrompt({
    required this.id,
    required this.promptText,
    required this.displayName,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SavedPrompt.fromJson(Map<String, dynamic> json) => SavedPrompt(
        id: json['id'] as String,
        promptText: json['prompt_text'] as String,
        displayName: json['display_name'] as String? ?? json['prompt_text'] as String,
        displayOrder: json['display_order'] as int? ?? 0,
        createdAt: json['created_at'] as String? ?? '',
        updatedAt: json['updated_at'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'prompt_text': promptText,
        'display_name': displayName,
        'display_order': displayOrder,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class PromptsResponse {
  final List<SavedPrompt> prompts;
  final int totalCount;
  final int limit;
  final bool canSaveMore;

  const PromptsResponse({
    required this.prompts,
    required this.totalCount,
    required this.limit,
    required this.canSaveMore,
  });

  factory PromptsResponse.fromJson(Map<String, dynamic> json) =>
      PromptsResponse(
        prompts: (json['prompts'] as List<dynamic>)
            .map((e) => SavedPrompt.fromJson(e as Map<String, dynamic>))
            .toList(),
        totalCount: json['total_count'] as int? ?? 0,
        limit: json['limit'] as int? ?? 5,
        canSaveMore: json['can_save_more'] as bool? ?? false,
      );
}
