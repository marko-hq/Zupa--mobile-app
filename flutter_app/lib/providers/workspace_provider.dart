import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/workspace.dart';
import '../models/subscription.dart';
import '../services/api_service.dart';

class WorkspaceState {
  final List<Workspace> workspaces;
  final Workspace? activeWorkspace;
  final List<WorkspaceService> services;
  final List<WorkspacePersona> personas;
  final WorkspaceLimits? limits;
  final SubscriptionInfo? subscription;
  final bool isLoading;
  final String? error;

  const WorkspaceState({
    this.workspaces = const [],
    this.activeWorkspace,
    this.services = const [],
    this.personas = const [],
    this.limits,
    this.subscription,
    this.isLoading = false,
    this.error,
  });

  WorkspaceState copyWith({
    List<Workspace>? workspaces,
    Workspace? activeWorkspace,
    List<WorkspaceService>? services,
    List<WorkspacePersona>? personas,
    WorkspaceLimits? limits,
    SubscriptionInfo? subscription,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearActive = false,
  }) =>
      WorkspaceState(
        workspaces: workspaces ?? this.workspaces,
        activeWorkspace:
            clearActive ? null : (activeWorkspace ?? this.activeWorkspace),
        services: services ?? this.services,
        personas: personas ?? this.personas,
        limits: limits ?? this.limits,
        subscription: subscription ?? this.subscription,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class WorkspaceNotifier extends Notifier<WorkspaceState> {
  final _api = ApiService();

  @override
  WorkspaceState build() => const WorkspaceState();

  Future<void> loadWorkspaces() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _api.getWorkspaces();
      final workspaces = (data['workspaces'] as List<dynamic>)
          .map((e) => Workspace.fromJson(e as Map<String, dynamic>))
          .toList();
      final activeId = data['active_workspace_id'] as String?;
      final limitsData = data['limits'] as Map<String, dynamic>?;

      Workspace? active;
      if (activeId != null) {
        try {
          active = workspaces.firstWhere((w) => w.id == activeId);
        } catch (_) {}
      }

      state = state.copyWith(
        workspaces: workspaces,
        activeWorkspace: active,
        limits: limitsData != null ? WorkspaceLimits.fromJson(limitsData) : null,
        isLoading: false,
      );

      if (activeId != null) {
        await _loadActiveWorkspaceDetails(activeId);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> _loadActiveWorkspaceDetails(String workspaceId) async {
    try {
      final data = await _api.getWorkspace(workspaceId);
      final workspace =
          Workspace.fromJson(data['workspace'] as Map<String, dynamic>);
      final services = (data['services'] as List<dynamic>?)
              ?.map(
                  (e) => WorkspaceService.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      state = state.copyWith(activeWorkspace: workspace, services: services);

      final personasList = await _api.getPersonas(workspaceId);
      state = state.copyWith(personas: personasList);
    } catch (_) {}
  }

  Future<void> activateWorkspace(String workspaceId) async {
    try {
      await _api.activateWorkspace(workspaceId);
      await loadWorkspaces();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> createWorkspace(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _api.createWorkspace(data);
      await loadWorkspaces();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateWorkspace(
      String workspaceId, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _api.updateWorkspace(workspaceId, data);
      final workspaces =
          state.workspaces.map((w) => w.id == workspaceId ? updated : w).toList();
      state = state.copyWith(
        workspaces: workspaces,
        activeWorkspace:
            state.activeWorkspace?.id == workspaceId ? updated : null,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> deleteWorkspace(String workspaceId) async {
    try {
      await _api.deleteWorkspace(workspaceId);
      await loadWorkspaces();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> loadSubscription() async {
    try {
      final sub = await _api.getSubscription();
      state = state.copyWith(subscription: sub);
    } catch (_) {}
  }

  // ─── Services (workspace-scoped) ──────────────────────────────────────

  Future<void> reloadServices(String workspaceId) async {
    try {
      final services = await _api.getWorkspaceServices(workspaceId);
      state = state.copyWith(services: services);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> createService(
      String workspaceId, Map<String, dynamic> data) async {
    try {
      final service = await _api.createService(workspaceId, data);
      state = state.copyWith(services: [...state.services, service]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateService(
      String workspaceId, String serviceId, Map<String, dynamic> data) async {
    try {
      final updated = await _api.updateService(workspaceId, serviceId, data);
      final services = state.services
          .map((s) => s.id == serviceId ? updated : s)
          .toList();
      state = state.copyWith(services: services);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteService(String workspaceId, String serviceId) async {
    try {
      await _api.deleteService(workspaceId, serviceId);
      final services =
          state.services.where((s) => s.id != serviceId).toList();
      state = state.copyWith(services: services);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // ─── Personas (workspace-scoped) ────────────────────────────────────────

  Future<void> reloadPersonas(String workspaceId) async {
    try {
      final personas = await _api.getPersonas(workspaceId);
      state = state.copyWith(personas: personas);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> createPersona(
      String workspaceId, Map<String, dynamic> data) async {
    try {
      final persona = await _api.createPersona(workspaceId, data);
      state = state.copyWith(personas: [...state.personas, persona]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updatePersona(
      String workspaceId, String personaId, Map<String, dynamic> data) async {
    try {
      final updated = await _api.updatePersona(workspaceId, personaId, data);
      final personas = state.personas
          .map((p) => p.id == personaId ? updated : p)
          .toList();
      state = state.copyWith(personas: personas);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deletePersona(String workspaceId, String personaId) async {
    try {
      await _api.deletePersona(workspaceId, personaId);
      final personas =
          state.personas.where((p) => p.id != personaId).toList();
      state = state.copyWith(personas: personas);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> setPrimaryPersona(
      String workspaceId, String personaId) async {
    try {
      await _api.setPrimaryPersona(workspaceId, personaId);
      final personas = state.personas
          .map((p) => p.copyWith(isPrimary: p.id == personaId))
          .toList();
      state = state.copyWith(personas: personas);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> generatePersonas(String workspaceId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final personas = await _api.generatePersonas(workspaceId);
      state = state.copyWith(personas: personas, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // ─── Logo ────────────────────────────────────────────────────────────────

  Future<void> uploadLogo(
      String workspaceId, List<int> bytes, String filename) async {
    try {
      final updated = await _api.uploadWorkspaceLogo(workspaceId, bytes, filename);
      final workspaces =
          state.workspaces.map((w) => w.id == workspaceId ? updated : w).toList();
      state = state.copyWith(
        workspaces: workspaces,
        activeWorkspace:
            state.activeWorkspace?.id == workspaceId ? updated : null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteLogo(String workspaceId) async {
    try {
      await _api.deleteWorkspaceLogo(workspaceId);
      await loadWorkspaces();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void clearError() => state = state.copyWith(clearError: true);
}

final workspaceProvider =
    NotifierProvider<WorkspaceNotifier, WorkspaceState>(WorkspaceNotifier.new);

final activeWorkspaceProvider =
    Provider<Workspace?>((ref) => ref.watch(workspaceProvider).activeWorkspace);

final workspaceServicesProvider =
    Provider<List<WorkspaceService>>((ref) => ref.watch(workspaceProvider).services);

final workspacePersonasProvider =
    Provider<List<WorkspacePersona>>((ref) => ref.watch(workspaceProvider).personas);

final subscriptionProvider =
    Provider<SubscriptionInfo?>((ref) => ref.watch(workspaceProvider).subscription);
