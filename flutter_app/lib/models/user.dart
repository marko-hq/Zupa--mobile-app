class User {
  final String id;
  final String email;
  final String? fullName;
  final String? avatarUrl;
  final bool isVerified;
  final bool hasPassword;
  final String subscriptionTier;
  final bool isPro;
  final bool isBasicPlus;
  final bool isTrial;
  final int trialDaysRemaining;
  final bool trialEnded;
  final bool isAdmin;
  final String createdAt;
  final String? trialStatus;

  const User({
    required this.id,
    required this.email,
    this.fullName,
    this.avatarUrl,
    required this.isVerified,
    required this.hasPassword,
    required this.subscriptionTier,
    required this.isPro,
    required this.isBasicPlus,
    required this.isTrial,
    required this.trialDaysRemaining,
    required this.trialEnded,
    required this.isAdmin,
    required this.createdAt,
    this.trialStatus,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        email: json['email'] as String,
        fullName: json['full_name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        isVerified: json['is_verified'] as bool? ?? false,
        hasPassword: json['has_password'] as bool? ?? true,
        subscriptionTier: json['subscription_tier'] as String? ?? 'basic',
        isPro: json['is_pro'] as bool? ?? false,
        isBasicPlus: json['is_basic_plus'] as bool? ?? false,
        isTrial: json['is_trial'] as bool? ?? false,
        trialDaysRemaining: json['trial_days_remaining'] as int? ?? 0,
        trialEnded: json['trial_ended'] as bool? ?? false,
        isAdmin: json['is_admin'] as bool? ?? false,
        createdAt: json['created_at'] as String? ?? '',
        trialStatus: json['trial_status'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'avatar_url': avatarUrl,
        'is_verified': isVerified,
        'has_password': hasPassword,
        'subscription_tier': subscriptionTier,
        'is_pro': isPro,
        'is_basic_plus': isBasicPlus,
        'is_trial': isTrial,
        'trial_days_remaining': trialDaysRemaining,
        'trial_ended': trialEnded,
        'is_admin': isAdmin,
        'created_at': createdAt,
        'trial_status': trialStatus,
      };

  User copyWith({
    String? fullName,
    String? avatarUrl,
    String? trialStatus,
    bool? isVerified,
  }) =>
      User(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        isVerified: isVerified ?? this.isVerified,
        hasPassword: hasPassword,
        subscriptionTier: subscriptionTier,
        isPro: isPro,
        isBasicPlus: isBasicPlus,
        isTrial: isTrial,
        trialDaysRemaining: trialDaysRemaining,
        trialEnded: trialEnded,
        isAdmin: isAdmin,
        createdAt: createdAt,
        trialStatus: trialStatus ?? this.trialStatus,
      );
}

class UserPreferences {
  final String? defaultTone;
  final List<String> defaultPlatforms;
  final bool emailNotifications;
  final bool marketingEmails;
  final bool enterToSend;

  const UserPreferences({
    this.defaultTone,
    this.defaultPlatforms = const [],
    this.emailNotifications = true,
    this.marketingEmails = false,
    this.enterToSend = false,
  });

  factory UserPreferences.fromJson(Map<String, dynamic> json) =>
      UserPreferences(
        defaultTone: json['default_tone'] as String?,
        defaultPlatforms: (json['default_platforms'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        emailNotifications: json['email_notifications'] as bool? ?? true,
        marketingEmails: json['marketing_emails'] as bool? ?? false,
        enterToSend: json['enter_to_send'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'default_tone': defaultTone,
        'default_platforms': defaultPlatforms,
        'email_notifications': emailNotifications,
        'marketing_emails': marketingEmails,
        'enter_to_send': enterToSend,
      };
}
