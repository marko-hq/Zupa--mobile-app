import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';

class FingerprintService {
  static final FingerprintService _instance = FingerprintService._internal();
  factory FingerprintService() => _instance;
  FingerprintService._internal();

  final _deviceInfo = DeviceInfoPlugin();

  Future<String> getFingerprint() async {
    final prefs = await SharedPreferences.getInstance();

    // Get or create persistent device UUID
    String? deviceId = prefs.getString(kSharedPrefDeviceIdKey);
    if (deviceId == null) {
      deviceId = _generateUuid();
      await prefs.setString(kSharedPrefDeviceIdKey, deviceId);
    }

    // Gather device info
    final deviceData = await _collectDeviceInfo();
    deviceData['persistent_id'] = deviceId;

    // Build fingerprint string and hash it
    final components = deviceData.entries
        .map((e) => '${e.key}:${e.value}')
        .toList()
      ..sort();
    final fingerprintStr = components.join('|');

    final bytes = utf8.encode(fingerprintStr);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<Map<String, String>> _collectDeviceInfo() async {
    final data = <String, String>{};

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final info = await _deviceInfo.androidInfo;
        data['brand'] = info.brand;
        data['model'] = info.model;
        data['os'] = 'android';
        data['os_version'] = info.version.release;
        data['sdk_int'] = info.version.sdkInt.toString();
        data['manufacturer'] = info.manufacturer;
        data['device'] = info.device;
        data['fingerprint'] = info.fingerprint;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final info = await _deviceInfo.iosInfo;
        data['model'] = info.model;
        data['os'] = 'ios';
        data['os_version'] = info.systemVersion;
        data['name'] = info.name;
        data['identifier'] = info.identifierForVendor ?? '';
      }
    } catch (_) {
      data['fallback'] = 'unknown_device';
    }

    return data;
  }

  String _generateUuid() {
    // Simple UUID v4 generation
    final now = DateTime.now().millisecondsSinceEpoch;
    final random = now.toString() + now.hashCode.toString();
    final bytes = utf8.encode(random);
    final hash = sha256.convert(bytes).toString();
    return '${hash.substring(0, 8)}-${hash.substring(8, 12)}-4${hash.substring(13, 16)}-${hash.substring(16, 20)}-${hash.substring(20, 32)}';
  }
}
