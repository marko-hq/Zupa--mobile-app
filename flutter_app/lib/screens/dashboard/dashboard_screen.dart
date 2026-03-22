import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../models/dashboard.dart';
import '../../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late final CurrencyInfo _currency;

  @override
  void initState() {
    super.initState();
    _currency = detectCurrency();
    Future.microtask(() => ref.read(dashboardProvider.notifier).loadStats());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: false,
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
              ? _ErrorView(
                  error: state.error!,
                  onRetry: () =>
                      ref.read(dashboardProvider.notifier).loadStats(),
                )
              : state.stats == null
                  ? const SizedBox.shrink()
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(dashboardProvider.notifier).loadStats(),
                      child: _DashboardBody(
                        stats: state.stats!,
                        currency: _currency,
                      ),
                    ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: kErrorColor),
            const SizedBox(height: 16),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  final DashboardStats stats;
  final CurrencyInfo currency;
  const _DashboardBody({required this.stats, required this.currency});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hoursSaved = (stats.timeSavedMinutes / 60).round();
    final moneySaved = stats.totalPosts * currency.amountPerPost;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Subtitle
        Text(
          'Your content creation impact at a glance.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),

        // Milestone Banner
        _MilestoneBanner(
          milestone: stats.milestone,
          totalPosts: stats.totalPosts,
          hoursSaved: hoursSaved,
          moneySaved: moneySaved,
          currency: currency,
        ),
        const SizedBox(height: 16),

        // Stats Cards — 2 column grid
        _StatsGrid(
          hoursSaved: hoursSaved,
          moneySaved: moneySaved,
          currency: currency,
          stats: stats,
        ),
        const SizedBox(height: 16),

        // Platform Breakdown
        _PlatformBreakdown(data: stats.platformBreakdown),
        const SizedBox(height: 16),

        // Recent Posts Widget
        const _RecentPostsWidget(),
        const SizedBox(height: 16),

        // Marketing Calendar
        _MarketingCalendar(),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ─── Milestone Banner ─────────────────────────────────────────────────────

class _MilestoneBanner extends StatelessWidget {
  final String? milestone;
  final int totalPosts;
  final int hoursSaved;
  final double moneySaved;
  final CurrencyInfo currency;

  const _MilestoneBanner({
    required this.milestone,
    required this.totalPosts,
    required this.hoursSaved,
    required this.moneySaved,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (totalPosts == 0) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF3B2D5B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF5B4D7B)),
        ),
        child: Column(
          children: [
            Text(
              'Your stats will light up after your first generation.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Generate your first post \u2192',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFFB794F6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Text('\uD83C\uDFC6', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (milestone != null)
                  Text(
                    milestone!.toUpperCase(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  'You\'ve saved ~${hoursSaved}h of writing and ${formatCurrency(moneySaved, currency)} in copywriting costs!',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Grid ───────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final int hoursSaved;
  final double moneySaved;
  final CurrencyInfo currency;
  final DashboardStats stats;

  const _StatsGrid({
    required this.hoursSaved,
    required this.moneySaved,
    required this.currency,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final streakEmoji = stats.streakCount >= 3 ? ' \uD83D\uDD25' : '';

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _StatCard(
          label: 'Hours Saved',
          value: '${hoursSaved}h',
          subtext: '~back in your day!',
          icon: Icons.access_time,
          iconColor: const Color(0xFF8B5CF6),
        ),
        _StatCard(
          label: 'Money Saved',
          value: formatCurrency(moneySaved, currency),
          subtext: 'vs. hiring a marketing resource',
          icon: Icons.attach_money,
          iconColor: kSuccessColor,
        ),
        _StatCard(
          label: 'Total Posts',
          value: '${stats.totalPosts}',
          subtext: 'and counting...',
          icon: Icons.description_outlined,
          iconColor: const Color(0xFF3B82F6),
        ),
        _StatCard(
          label: 'Total Images',
          value: '${stats.totalImages}',
          subtext: 'AI-generated',
          icon: Icons.image_outlined,
          iconColor: const Color(0xFFF97316),
        ),
        _StatCard(
          label: 'Streak',
          value: '${stats.streakCount} day${stats.streakCount != 1 ? 's' : ''}$streakEmoji',
          subtext: 'consecutive days',
          icon: Icons.local_fire_department,
          iconColor: kErrorColor,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final IconData icon;
  final Color iconColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.subtext,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = (MediaQuery.of(context).size.width - 44) / 2;

    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: kTextMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtext,
            style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
          ),
        ],
      ),
    );
  }
}

// ─── Platform Breakdown ───────────────────────────────────────────────────

class _PlatformBreakdown extends StatelessWidget {
  final List<PlatformCount> data;
  const _PlatformBreakdown({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = data.fold<int>(0, (sum, d) => sum + d.count);
    final sorted = [...data]..sort((a, b) => b.count.compareTo(a.count));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Posts by Platform',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Based on saved posts',
            style: theme.textTheme.bodySmall?.copyWith(
              color: kTextMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text(
              'No saved posts yet. Save posts from the Generate screen to see your platform breakdown.',
              style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
            )
          else
            ...sorted.map((item) {
              final pct = total > 0 ? (item.count / total * 100).round() : 0;
              final color = kPlatformColors[item.platform.toLowerCase()] ??
                  const Color(0xFF8B5CF6);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _capitalize(item.platform),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${item.count} posts',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pct / 100,
                        backgroundColor: kBorderDark,
                        valueColor: AlwaysStoppedAnimation(color),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

// ─── Recent Posts Widget ──────────────────────────────────────────────────

class _RecentPostsWidget extends StatelessWidget {
  const _RecentPostsWidget();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        children: [
          Text(
            'Recent Posts',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '\uD83D\uDCDD',
            style: TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 8),
          Text(
            'View and manage all your generated content in one place.',
            style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => GoRouter.of(context).go('/posts'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                foregroundColor: Colors.white,
              ),
              child: const Text('Go to Posts'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Marketing Calendar ───────────────────────────────────────────────────

class _MarketingCalendar extends StatefulWidget {
  @override
  State<_MarketingCalendar> createState() => _MarketingCalendarState();
}

class _MarketingCalendarState extends State<_MarketingCalendar> {
  late DateTime _currentMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month, 1);
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstDayOfWeek = DateTime(year, month, 1).weekday % 7; // 0=Sun

    const dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];

    return Container(
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Marketing Calendar',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, size: 20),
                      onPressed: _prevMonth,
                      visualDensity: VisualDensity.compact,
                    ),
                    Text(
                      '${monthNames[month - 1]} $year',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, size: 20),
                      onPressed: _nextMonth,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: kBorderDark),

          // Day labels
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: dayLabels.map((d) {
                return Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: kTextMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Day grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.2,
              ),
              itemCount: firstDayOfWeek + daysInMonth,
              itemBuilder: (context, index) {
                if (index < firstDayOfWeek) {
                  return const SizedBox.shrink();
                }
                final day = index - firstDayOfWeek + 1;
                final isToday = now.year == year &&
                    now.month == month &&
                    now.day == day;

                return Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: isToday
                        ? BoxDecoration(
                            color: const Color(0xFF7C3AED),
                            borderRadius: BorderRadius.circular(16),
                          )
                        : null,
                    alignment: Alignment.center,
                    child: Text(
                      '$day',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isToday ? Colors.white : kTextPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
