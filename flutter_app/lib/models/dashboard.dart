class PlatformCount {
  final String platform;
  final int count;

  PlatformCount({required this.platform, required this.count});

  factory PlatformCount.fromJson(Map<String, dynamic> json) {
    return PlatformCount(
      platform: json['platform'] as String,
      count: json['count'] as int,
    );
  }
}

class DashboardStats {
  final int totalPosts;
  final int totalImages;
  final int timeSavedMinutes;
  final double moneySavedInr;
  final int postsThisMonth;
  final int imagesThisMonth;
  final int streakCount;
  final List<PlatformCount> platformBreakdown;
  final String? milestone;
  final int joinedDaysAgo;

  DashboardStats({
    required this.totalPosts,
    required this.totalImages,
    required this.timeSavedMinutes,
    required this.moneySavedInr,
    required this.postsThisMonth,
    required this.imagesThisMonth,
    required this.streakCount,
    required this.platformBreakdown,
    this.milestone,
    required this.joinedDaysAgo,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalPosts: json['total_posts'] as int? ?? 0,
      totalImages: json['total_images'] as int? ?? 0,
      timeSavedMinutes: json['time_saved_minutes'] as int? ?? 0,
      moneySavedInr: (json['money_saved_inr'] as num?)?.toDouble() ?? 0,
      postsThisMonth: json['posts_this_month'] as int? ?? 0,
      imagesThisMonth: json['images_this_month'] as int? ?? 0,
      streakCount: json['streak_count'] as int? ?? 0,
      platformBreakdown: (json['platform_breakdown'] as List<dynamic>?)
              ?.map((e) => PlatformCount.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      milestone: json['milestone'] as String?,
      joinedDaysAgo: json['joined_days_ago'] as int? ?? 0,
    );
  }
}
