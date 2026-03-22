import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:http/http.dart' as http;
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/constants.dart';
import '../models/generate.dart';
import 'api_service.dart';

typedef OnPlatformPost = void Function(PlatformPostWithVariations post);
typedef OnImages = void Function(
    List<UnifiedImage> images, Map<String, int> recommendations);
typedef OnComplete = void Function(
    Map<String, String> analysis, List<String> principlesUsed);
typedef OnDuplicate = void Function(
    List<PlatformPostWithVariations> posts, List<UnifiedImage>? images);
typedef OnError = void Function(String error);
typedef OnStarted = void Function(List<String> platforms);

class SseCallbacks {
  final OnStarted? onStarted;
  final OnPlatformPost? onPlatformPost;
  final OnImages? onImages;
  final OnComplete? onComplete;
  final OnDuplicate? onDuplicate;
  final OnError? onError;

  const SseCallbacks({
    this.onStarted,
    this.onPlatformPost,
    this.onImages,
    this.onComplete,
    this.onDuplicate,
    this.onError,
  });
}

class SseService {
  static final SseService _instance = SseService._internal();
  factory SseService() => _instance;
  SseService._internal();

  http.Client? _activeClient;

  void cancel() {
    _activeClient?.close();
    _activeClient = null;
  }

  /// Start Android foreground service to keep process alive when backgrounded.
  Future<void> _startForegroundTask() async {
    if (kIsWeb) return;
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'zupa_generation',
          channelName: 'Post Generation',
          channelDescription: 'Keeps post generation alive in background',
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
        ),
        iosNotificationOptions: const IOSNotificationOptions(),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          autoRunOnBoot: false,
          autoRunOnMyPackageReplaced: false,
          allowWakeLock: true,
          allowWifiLock: true,
        ),
      );
      await FlutterForegroundTask.startService(
        notificationTitle: 'Generating posts...',
        notificationText: 'ZUPA is crafting your posts. Please wait.',
      );
    } catch (_) {}
  }

  Future<void> _stopForegroundTask() async {
    if (kIsWeb) return;
    try {
      await FlutterForegroundTask.stopService();
    } catch (_) {}
  }

  Future<void> generate({
    required GenerateRequest request,
    required SseCallbacks callbacks,
  }) async {
    cancel();

    final client = http.Client();
    _activeClient = client;
    bool completeCalled = false;

    final token = getApiToken();
    if (token == null) {
      callbacks.onError?.call('Not authenticated');
      return;
    }

    // Keep screen awake + start foreground service
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    await _startForegroundTask();

    try {
      final httpRequest = http.Request(
        'POST',
        Uri.parse('$kApiBaseUrl/generate_stream'),
      );
      httpRequest.headers['Authorization'] = 'Bearer $token';
      httpRequest.headers['Content-Type'] = 'application/json';
      httpRequest.headers['Accept'] = 'text/event-stream';
      httpRequest.body = jsonEncode(request.toJson());

      final response = await client.send(httpRequest);

      if (response.statusCode != 200) {
        final body = await response.stream.bytesToString();
        String errorMsg = 'Generation failed';
        try {
          final data = jsonDecode(body) as Map<String, dynamic>;
          if (data['detail'] is String) {
            errorMsg = data['detail'] as String;
          } else if (data['detail'] is List) {
            final messages = (data['detail'] as List)
                .map((e) =>
                    e is Map ? (e['msg'] ?? e.toString()) : e.toString())
                .join('; ');
            errorMsg = messages;
          }
        } catch (_) {}
        callbacks.onError?.call(errorMsg);
        return;
      }

      String buffer = '';
      await for (final chunk in response.stream.transform(utf8.decoder)) {
        if (_activeClient == null) break; // cancelled

        buffer += chunk;
        final parts = buffer.split('\n\n');
        buffer = parts.removeLast(); // keep incomplete event

        for (final part in parts) {
          if (part.trim().isEmpty) continue;
          final wasComplete = _dispatchEvent(part, callbacks);
          if (wasComplete) completeCalled = true;
        }
      }

      // Process remaining buffer
      if (buffer.trim().isNotEmpty) {
        final wasComplete = _dispatchEvent(buffer, callbacks);
        if (wasComplete) completeCalled = true;
      }
    } on http.ClientException {
      // Client was closed (cancel) or connection dropped
      if (_activeClient != null) {
        callbacks.onError?.call('Connection closed while receiving data');
      }
    } catch (e) {
      if (_activeClient != null) {
        callbacks.onError?.call(e.toString());
      }
    } finally {
      // If stream ended without a 'complete' event but we got posts,
      // synthesize a complete so the UI doesn't get stuck
      if (!completeCalled && _activeClient != null) {
        callbacks.onComplete?.call({}, []);
      }
      _activeClient = null;
      try {
        await WakelockPlus.disable();
      } catch (_) {}
      await _stopForegroundTask();
    }
  }

  /// Returns true if the event was a 'complete' event.
  bool _dispatchEvent(String rawEvent, SseCallbacks callbacks) {
    String? eventType;
    final dataLines = <String>[];

    for (final line in rawEvent.split('\n')) {
      if (line.startsWith('event:')) {
        eventType = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
      }
    }

    if (eventType == null || dataLines.isEmpty) return false;

    final rawData = dataLines.join('\n');
    Map<String, dynamic> data;
    try {
      data = jsonDecode(rawData) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }

    switch (eventType) {
      case 'started':
        final platforms = (data['platforms'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [];
        callbacks.onStarted?.call(platforms);

      case 'platform':
        final post = PlatformPostWithVariations.fromJson(data);
        callbacks.onPlatformPost?.call(post);

      case 'images':
        final images = (data['images'] as List<dynamic>?)
                ?.map(
                    (e) => UnifiedImage.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
        final recs = <String, int>{};
        final rawRecs =
            data['platform_recommendations'] as Map<String, dynamic>?;
        rawRecs?.forEach((k, v) => recs[k] = v as int);
        callbacks.onImages?.call(images, recs);

      case 'duplicate':
        final cachedData =
            data['cached_data'] as Map<String, dynamic>?;
        final posts = (cachedData?['posts'] as List<dynamic>?)
                ?.map((e) => PlatformPostWithVariations.fromJson(
                    e as Map<String, dynamic>))
                .toList() ??
            [];
        final images = (cachedData?['images'] as List<dynamic>?)
            ?.map(
                (e) => UnifiedImage.fromJson(e as Map<String, dynamic>))
            .toList();
        callbacks.onDuplicate?.call(posts, images);

      case 'complete':
        final analysis = <String, String>{};
        final rawAnalysis = data['analysis'] as Map<String, dynamic>?;
        rawAnalysis?.forEach((k, v) => analysis[k] = v.toString());
        final principles = (data['principles_used'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [];
        callbacks.onComplete?.call(analysis, principles);
        return true;

      case 'error':
        final msg = data['message'] as String? ?? 'Unknown error';
        callbacks.onError?.call(msg);
    }
    return false;
  }
}
