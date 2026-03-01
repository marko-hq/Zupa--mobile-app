import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/prompt.dart';
import '../services/api_service.dart';

class PromptState {
  final List<SavedPrompt> prompts;
  final int totalCount;
  final int limit;
  final bool canSaveMore;
  final bool isLoading;
  final String? error;

  const PromptState({
    this.prompts = const [],
    this.totalCount = 0,
    this.limit = 5,
    this.canSaveMore = false,
    this.isLoading = false,
    this.error,
  });

  PromptState copyWith({
    List<SavedPrompt>? prompts,
    int? totalCount,
    int? limit,
    bool? canSaveMore,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      PromptState(
        prompts: prompts ?? this.prompts,
        totalCount: totalCount ?? this.totalCount,
        limit: limit ?? this.limit,
        canSaveMore: canSaveMore ?? this.canSaveMore,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class PromptNotifier extends Notifier<PromptState> {
  final _api = ApiService();

  @override
  PromptState build() => const PromptState();

  Future<void> loadPrompts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _api.getPrompts();
      state = state.copyWith(
        prompts: response.prompts,
        totalCount: response.totalCount,
        limit: response.limit,
        canSaveMore: response.canSaveMore,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> savePrompt(String promptText, {String? displayName}) async {
    try {
      await _api.savePrompt(promptText, displayName: displayName);
      await loadPrompts();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<void> deletePrompt(String promptId) async {
    try {
      await _api.deletePrompt(promptId);
      final prompts = state.prompts.where((p) => p.id != promptId).toList();
      state = state.copyWith(
        prompts: prompts,
        totalCount: state.totalCount - 1,
        canSaveMore: true,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> reorderPrompts(List<String> promptIds) async {
    // Optimistic update
    final reordered = promptIds
        .map((id) => state.prompts.firstWhere((p) => p.id == id))
        .toList();
    state = state.copyWith(prompts: reordered);

    try {
      await _api.reorderPrompts(promptIds);
    } catch (e) {
      // Revert by reloading
      await loadPrompts();
      state = state.copyWith(error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final promptProvider =
    NotifierProvider<PromptNotifier, PromptState>(PromptNotifier.new);
