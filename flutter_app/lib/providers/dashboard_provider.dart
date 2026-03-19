import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard.dart';
import '../services/api_service.dart';

class DashboardState {
  final DashboardStats? stats;
  final bool isLoading;
  final String? error;

  const DashboardState({
    this.stats,
    this.isLoading = false,
    this.error,
  });

  DashboardState copyWith({
    DashboardStats? stats,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    return const DashboardState();
  }

  Future<void> loadStats() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final stats = await ApiService().getDashboardStats();
      state = state.copyWith(stats: stats, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final dashboardProvider =
    NotifierProvider<DashboardNotifier, DashboardState>(DashboardNotifier.new);

// Currency info for locale-based money display
class CurrencyInfo {
  final String code;
  final String symbol;
  final double amountPerPost;
  final String locale;

  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.amountPerPost,
    required this.locale,
  });
}

const _currencyMap = <String, CurrencyInfo>{
  'IN': CurrencyInfo(code: 'INR', symbol: '\u20B9', amountPerPost: 2000, locale: 'en_IN'),
  'US': CurrencyInfo(code: 'USD', symbol: '\$', amountPerPost: 25, locale: 'en_US'),
  'GB': CurrencyInfo(code: 'GBP', symbol: '\u00A3', amountPerPost: 20, locale: 'en_GB'),
  'AE': CurrencyInfo(code: 'AED', symbol: 'AED', amountPerPost: 200, locale: 'en_AE'),
  'CA': CurrencyInfo(code: 'CAD', symbol: 'CA\$', amountPerPost: 30, locale: 'en_CA'),
  'AU': CurrencyInfo(code: 'AUD', symbol: 'A\$', amountPerPost: 35, locale: 'en_AU'),
  'DE': CurrencyInfo(code: 'EUR', symbol: '\u20AC', amountPerPost: 22, locale: 'de_DE'),
  'FR': CurrencyInfo(code: 'EUR', symbol: '\u20AC', amountPerPost: 22, locale: 'fr_FR'),
  'SG': CurrencyInfo(code: 'SGD', symbol: 'S\$', amountPerPost: 35, locale: 'en_SG'),
  'JP': CurrencyInfo(code: 'JPY', symbol: '\u00A5', amountPerPost: 3000, locale: 'ja_JP'),
};

const _defaultCurrency = CurrencyInfo(
  code: 'USD',
  symbol: '\$',
  amountPerPost: 25,
  locale: 'en_US',
);

CurrencyInfo detectCurrency() {
  final locale = PlatformDispatcher.instance.locale;
  final region = locale.countryCode?.toUpperCase() ?? 'US';
  return _currencyMap[region] ?? _defaultCurrency;
}

String formatCurrency(double amount, CurrencyInfo info) {
  final rounded = amount.round();
  return '${info.symbol}$rounded';
}
