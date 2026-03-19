import 'package:flutter/material.dart';

const String kApiBaseUrl = 'https://www.zupapost.ai/api/v1';

// Google Sign-In — replace with the Web client ID from Google Cloud Console:
// APIs & Services → Credentials → OAuth 2.0 Client IDs → Web client (auto created by Google Service)
const String kGoogleWebClientId =
    '1055727854094-6hpbj8hu4innr6k8v6qjhmfgg1oub5eh.apps.googleusercontent.com';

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

// Brand colors — monochromatic dark palette matching web app
const Color kPrimaryColor = Color(0xFFFFFFFF); // white CTA (dark mode)
const Color kPrimaryDark = Color(0xFFF0F0F0);  // slight off-white
const Color kSurfaceDark = Color(0xFF2D2D2D);  // same as card
const Color kBackgroundDark = Color(0xFF1A1A1A); // dark-bg
const Color kCardDark = Color(0xFF2D2D2D);       // dark-surface
const Color kBorderDark = Color(0xFF404040);     // dark-border
const Color kTextPrimary = Color(0xFFF0F0F0);    // dark-text
const Color kTextMuted = Color(0xFFB8B8B8);      // dark-muted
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
