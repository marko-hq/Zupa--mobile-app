import 'package:flutter/material.dart';

const String kApiBaseUrl = 'https://api.marko-agent.ai/api/v1';

const List<String> kPlatforms = [
  'instagram',
  'linkedin',
  'twitter',
  'facebook',
];

const Map<String, String> kPlatformLabels = {
  'instagram': 'Instagram',
  'linkedin': 'LinkedIn',
  'twitter': 'Twitter / X',
  'facebook': 'Facebook',
};

const Map<String, IconData> kPlatformIcons = {
  'instagram': Icons.camera_alt,
  'linkedin': Icons.work,
  'twitter': Icons.tag,
  'facebook': Icons.facebook,
};

const Map<String, Color> kPlatformColors = {
  'instagram': Color(0xFFE1306C),
  'linkedin': Color(0xFF0077B5),
  'twitter': Color(0xFF1DA1F2),
  'facebook': Color(0xFF1877F2),
};

const String kSecureStorageTokenKey = 'marko_access_token';
const String kSharedPrefDeviceIdKey = 'marko_device_id';
const String kSharedPrefThemeKey = 'marko_theme_mode';

// Brand colors matching web app
const Color kPrimaryColor = Color(0xFF6366F1); // indigo-500
const Color kPrimaryDark = Color(0xFF4F46E5);  // indigo-600
const Color kSurfaceDark = Color(0xFF1E1B4B);  // indigo-950
const Color kBackgroundDark = Color(0xFF0F0F1A);
const Color kCardDark = Color(0xFF1A1A2E);
const Color kBorderDark = Color(0xFF2D2D4E);
const Color kSuccessColor = Color(0xFF10B981);
const Color kErrorColor = Color(0xFFEF4444);
const Color kWarningColor = Color(0xFFF59E0B);

const List<String> kHookTypes = [
  'bold_statement',
  'question_hook',
  'story_scenario',
];

const Map<String, String> kHookTypeLabels = {
  'bold_statement': 'Bold Statement',
  'question_hook': 'Question Hook',
  'story_scenario': 'Story Scenario',
};
