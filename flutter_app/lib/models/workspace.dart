class Workspace {
  final String id;
  final String name;
  final String? companyUrl;
  final String? logoUrl;
  final String? companyName;
  final String? industry;
  final String? description;
  final String? targetAudience;
  final String? brandVoice;
  final String? defaultTone;
  final List<String> brandColors;
  final String? primaryColor;
  final String? visualStyle;
  final String? visualMood;
  final String? photographyStyle;
  final String? logoDescription;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const Workspace({
    required this.id,
    required this.name,
    this.companyUrl,
    this.logoUrl,
    this.companyName,
    this.industry,
    this.description,
    this.targetAudience,
    this.brandVoice,
    this.defaultTone,
    this.brandColors = const [],
    this.primaryColor,
    this.visualStyle,
    this.visualMood,
    this.photographyStyle,
    this.logoDescription,
    this.isActive = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Workspace.fromJson(Map<String, dynamic> json) => Workspace(
        id: json['id'] as String,
        name: json['name'] as String,
        companyUrl: json['company_url'] as String?,
        logoUrl: json['logo_url'] as String?,
        companyName: json['company_name'] as String?,
        industry: json['industry'] as String?,
        description: json['description'] as String?,
        targetAudience: json['target_audience'] as String?,
        brandVoice: json['brand_voice'] as String?,
        defaultTone: json['default_tone'] as String?,
        brandColors: (json['brand_colors'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        primaryColor: json['primary_color'] as String?,
        visualStyle: json['visual_style'] as String?,
        visualMood: json['visual_mood'] as String?,
        photographyStyle: json['photography_style'] as String?,
        logoDescription: json['logo_description'] as String?,
        isActive: json['is_active'] as bool? ?? false,
        createdAt: json['created_at'] as String? ?? '',
        updatedAt: json['updated_at'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'company_url': companyUrl,
        'logo_url': logoUrl,
        'company_name': companyName,
        'industry': industry,
        'description': description,
        'target_audience': targetAudience,
        'brand_voice': brandVoice,
        'default_tone': defaultTone,
        'brand_colors': brandColors,
        'primary_color': primaryColor,
        'visual_style': visualStyle,
        'visual_mood': visualMood,
        'photography_style': photographyStyle,
        'logo_description': logoDescription,
        'is_active': isActive,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class WorkspaceService {
  final String id;
  final String name;
  final String? description;
  final int displayOrder;
  final String createdAt;

  const WorkspaceService({
    required this.id,
    required this.name,
    this.description,
    required this.displayOrder,
    required this.createdAt,
  });

  factory WorkspaceService.fromJson(Map<String, dynamic> json) =>
      WorkspaceService(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        displayOrder: json['display_order'] as int? ?? 0,
        createdAt: json['created_at'] as String? ?? '',
      );
}

class WorkspacePersona {
  final String id;
  final String name;
  final String? description;
  final String? ageRange;
  final List<String> jobTitles;
  final String? seniorityLevel;
  final List<String> industries;
  final String? locationTendency;
  final List<String> motivations;
  final List<String> frustrations;
  final List<String> values;
  final List<String> aspirations;
  final bool isPrimary;
  final String createdAt;

  const WorkspacePersona({
    required this.id,
    required this.name,
    this.description,
    this.ageRange,
    this.jobTitles = const [],
    this.seniorityLevel,
    this.industries = const [],
    this.locationTendency,
    this.motivations = const [],
    this.frustrations = const [],
    this.values = const [],
    this.aspirations = const [],
    this.isPrimary = false,
    required this.createdAt,
  });

  factory WorkspacePersona.fromJson(Map<String, dynamic> json) =>
      WorkspacePersona(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        ageRange: json['age_range'] as String?,
        jobTitles: (json['job_titles'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        seniorityLevel: json['seniority_level'] as String?,
        industries: (json['industries'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        locationTendency: json['location_tendency'] as String?,
        motivations: (json['motivations'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        frustrations: (json['frustrations'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        values: (json['values'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        aspirations: (json['aspirations'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        isPrimary: json['is_primary'] as bool? ?? false,
        createdAt: json['created_at'] as String? ?? '',
      );

  WorkspacePersona copyWith({
    String? name,
    String? description,
    String? ageRange,
    List<String>? jobTitles,
    String? seniorityLevel,
    List<String>? industries,
    String? locationTendency,
    List<String>? motivations,
    List<String>? frustrations,
    List<String>? values,
    List<String>? aspirations,
    bool? isPrimary,
  }) =>
      WorkspacePersona(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        ageRange: ageRange ?? this.ageRange,
        jobTitles: jobTitles ?? this.jobTitles,
        seniorityLevel: seniorityLevel ?? this.seniorityLevel,
        industries: industries ?? this.industries,
        locationTendency: locationTendency ?? this.locationTendency,
        motivations: motivations ?? this.motivations,
        frustrations: frustrations ?? this.frustrations,
        values: values ?? this.values,
        aspirations: aspirations ?? this.aspirations,
        isPrimary: isPrimary ?? this.isPrimary,
        createdAt: createdAt,
      );
}

class WorkspaceLimits {
  final int currentCount;
  final int maxAllowed;
  final bool canCreate;
  final String tier;

  const WorkspaceLimits({
    required this.currentCount,
    required this.maxAllowed,
    required this.canCreate,
    required this.tier,
  });

  factory WorkspaceLimits.fromJson(Map<String, dynamic> json) =>
      WorkspaceLimits(
        currentCount: json['current_count'] as int? ?? 0,
        maxAllowed: json['max_allowed'] as int? ?? 1,
        canCreate: json['can_create'] as bool? ?? false,
        tier: json['tier'] as String? ?? 'basic',
      );
}
