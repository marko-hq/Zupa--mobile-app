class SubscriptionInfo {
  final String tier;
  final bool isPro;
  final bool isBasicPlus;
  final bool isTrial;
  final int trialDaysRemaining;
  final String? trialEndsAt;
  final String? subscriptionEndsAt;
  final bool trialEnded;
  final String? subscriptionStatus;
  final String? billingCycle;
  final bool cancelAtPeriodEnd;
  final String? pendingTier;
  final String? razorpaySubscriptionId;

  // Usage limits
  final int generationLimit;
  final int generationsUsed;
  final int generationsRemaining;
  final int platformsPerGeneration;
  final int variationsPerPlatform;
  final int imageLimit;
  final int workspaceLimit;
  final int promptLimit;
  final int aiImagesLimit;
  final int aiImagesUsed;
  final int aiImagesRemaining;
  final int aiImageEditsPerImage;

  // Feature flags
  final bool canUseCompanyIntelligence;
  final bool canUseLearningSystem;
  final bool canUseAiImages;
  final bool canUseContextAwareImages;
  final bool canUseServiceSpecificPosts;
  final bool canPostLinkedin;
  final bool canPostInstagram;
  final bool canPostFacebook;
  final bool canPostTwitter;

  const SubscriptionInfo({
    required this.tier,
    required this.isPro,
    required this.isBasicPlus,
    required this.isTrial,
    required this.trialDaysRemaining,
    this.trialEndsAt,
    this.subscriptionEndsAt,
    required this.trialEnded,
    this.subscriptionStatus,
    this.billingCycle,
    this.cancelAtPeriodEnd = false,
    this.pendingTier,
    this.razorpaySubscriptionId,
    required this.generationLimit,
    required this.generationsUsed,
    required this.generationsRemaining,
    required this.platformsPerGeneration,
    required this.variationsPerPlatform,
    required this.imageLimit,
    required this.workspaceLimit,
    required this.promptLimit,
    required this.aiImagesLimit,
    required this.aiImagesUsed,
    required this.aiImagesRemaining,
    required this.aiImageEditsPerImage,
    required this.canUseCompanyIntelligence,
    required this.canUseLearningSystem,
    required this.canUseAiImages,
    required this.canUseContextAwareImages,
    required this.canUseServiceSpecificPosts,
    required this.canPostLinkedin,
    required this.canPostInstagram,
    required this.canPostFacebook,
    required this.canPostTwitter,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) =>
      SubscriptionInfo(
        tier: json['tier'] as String? ?? 'basic',
        isPro: json['is_pro'] as bool? ?? false,
        isBasicPlus: json['is_basic_plus'] as bool? ?? false,
        isTrial: json['is_trial'] as bool? ?? false,
        trialDaysRemaining: json['trial_days_remaining'] as int? ?? 0,
        trialEndsAt: json['trial_ends_at'] as String?,
        subscriptionEndsAt: json['subscription_ends_at'] as String?,
        trialEnded: json['trial_ended'] as bool? ?? false,
        subscriptionStatus: json['subscription_status'] as String?,
        billingCycle: json['billing_cycle'] as String?,
        cancelAtPeriodEnd: json['cancel_at_period_end'] as bool? ?? false,
        pendingTier: json['pending_tier'] as String?,
        razorpaySubscriptionId: json['razorpay_subscription_id'] as String?,
        generationLimit: json['generation_limit'] as int? ?? 5,
        generationsUsed: json['generations_used'] as int? ?? 0,
        generationsRemaining: json['generations_remaining'] as int? ?? 5,
        platformsPerGeneration: json['platforms_per_generation'] as int? ?? 1,
        variationsPerPlatform: json['variations_per_platform'] as int? ?? 1,
        imageLimit: json['image_limit'] as int? ?? 0,
        workspaceLimit: json['workspace_limit'] as int? ?? 1,
        promptLimit: json['prompt_limit'] as int? ?? 5,
        aiImagesLimit: json['ai_images_limit'] as int? ?? 0,
        aiImagesUsed: json['ai_images_used'] as int? ?? 0,
        aiImagesRemaining: json['ai_images_remaining'] as int? ?? 0,
        aiImageEditsPerImage: json['ai_image_edits_per_image'] as int? ?? 0,
        canUseCompanyIntelligence:
            json['can_use_company_intelligence'] as bool? ?? false,
        canUseLearningSystem: json['can_use_learning_system'] as bool? ?? false,
        canUseAiImages: json['can_use_ai_images'] as bool? ?? false,
        canUseContextAwareImages:
            json['can_use_context_aware_images'] as bool? ?? false,
        canUseServiceSpecificPosts:
            json['can_use_service_specific_posts'] as bool? ?? false,
        canPostLinkedin: json['can_post_linkedin'] as bool? ?? false,
        canPostInstagram: json['can_post_instagram'] as bool? ?? false,
        canPostFacebook: json['can_post_facebook'] as bool? ?? false,
        canPostTwitter: json['can_post_twitter'] as bool? ?? false,
      );

  String get tierDisplayName {
    switch (tier) {
      case 'basic_plus':
        return 'Basic+';
      case 'pro':
        return 'Pro';
      default:
        return 'Basic';
    }
  }
}
