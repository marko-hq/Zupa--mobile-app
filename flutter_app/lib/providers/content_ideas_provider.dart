import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';

class ContentIdea {
  final String id;
  final String headline;
  final String description;
  final String sourceContext;
  final String structuredPrompt;
  final List<String> tags;

  ContentIdea({
    required this.id,
    required this.headline,
    required this.description,
    required this.sourceContext,
    required this.structuredPrompt,
    required this.tags,
  });

  factory ContentIdea.fromJson(Map<String, dynamic> json) {
    return ContentIdea(
      id: json['id'] as String? ?? '',
      headline: json['headline'] as String? ?? '',
      description: json['description'] as String? ?? '',
      sourceContext: json['source_context'] as String? ?? '',
      structuredPrompt: json['structured_prompt'] as String? ?? '',
      tags: (json['tags'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }
}

class ContentIdeasState {
  final List<ContentIdea> ideas;
  final int refreshesRemaining;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;

  const ContentIdeasState({
    this.ideas = const [],
    this.refreshesRemaining = 0,
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
  });

  ContentIdeasState copyWith({
    List<ContentIdea>? ideas,
    int? refreshesRemaining,
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) {
    return ContentIdeasState(
      ideas: ideas ?? this.ideas,
      refreshesRemaining: refreshesRemaining ?? this.refreshesRemaining,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ContentIdeasNotifier extends Notifier<ContentIdeasState> {
  Timer? _pollTimer;

  @override
  ContentIdeasState build() {
    ref.onDispose(() => _pollTimer?.cancel());
    return const ContentIdeasState();
  }

  void _parseResponse(Map<String, dynamic> data) {
    final ideas = (data['ideas'] as List<dynamic>?)
            ?.map((e) => ContentIdea.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
    final remaining = data['refreshes_remaining'] as int? ?? 0;
    state = state.copyWith(
      ideas: ideas,
      refreshesRemaining: remaining,
      isLoading: false,
      isRefreshing: false,
      clearError: true,
    );
  }

  Future<void> loadIdeas() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiService().getContentIdeas();
      _parseResponse(data);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('not onboarded') || msg.contains('No active workspace')) {
        state = state.copyWith(isLoading: false, ideas: []);
      } else if (msg.contains('being generated') || msg.contains('503')) {
        _startPolling();
      } else if (msg.contains('timed out') || msg.contains('timeout')) {
        // Timeout likely means ideas are being generated — poll
        _startPolling();
      } else if (msg.contains('FormatException') ||
          msg.contains('delimiter') ||
          msg.contains('Unexpected character')) {
        // JSON parsing error from malformed backend response — retry silently
        _startPolling();
      } else {
        state = state.copyWith(isLoading: false, error: msg);
      }
    }
  }

  Future<void> refresh() async {
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final data = await ApiService().refreshContentIdeas();
      _parseResponse(data);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('being generated') ||
          msg.contains('503') ||
          msg.contains('timed out') ||
          msg.contains('timeout')) {
        state = state.copyWith(isRefreshing: false);
        _startPolling();
      } else {
        state = state.copyWith(isRefreshing: false, error: msg);
      }
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    state = state.copyWith(isLoading: true);
    int attempts = 0;
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      attempts++;
      if (attempts > 20) {
        timer.cancel();
        state = state.copyWith(isLoading: false);
        return;
      }
      try {
        final data = await ApiService().getContentIdeas();
        timer.cancel();
        _parseResponse(data);
      } catch (_) {
        // Keep polling
      }
    });
  }
}

final contentIdeasProvider =
    NotifierProvider<ContentIdeasNotifier, ContentIdeasState>(
        ContentIdeasNotifier.new);
