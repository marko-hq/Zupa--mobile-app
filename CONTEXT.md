# MARKO Mobile — Architecture Context

> Read this file before any significant work. See CLAUDE.md for conventions and gotchas.
> See API_REFERENCE.md for exact endpoint shapes.

---

## 1. Project Overview

MARKO Mobile is a React Native + Expo companion to `marko-agent.ai`. It shares the FastAPI backend at `api.marko-agent.ai` — same database, same auth, same subscriptions.

**Philosophy**: Mobile is optimized for **on-the-go generation and post review**. Heavy configuration (workspace creation, persona management, subscription billing) is done on web. The mobile app should feel fast and focused.

**Backend**: FastAPI (Python 3.11+), PostgreSQL, Redis, SQLAlchemy async, Alembic, Gemini AI, Razorpay, loguru. The backend is **read-only** from this repo.

---

## 2. Backend Architecture (Read-Only Reference)

### Auth & Sessions
- JWT Bearer tokens: 7-day default, 30-day with `remember_me`
- Sessions stored in Redis — logout **actually invalidates** server-side (don't just delete local token)
- Rate limits: login 10/15min, register 5/hr, forgot-password 5/hr — handle 429 gracefully

### Workspace Model
- `active_workspace_id` is stored on the `User` model
- All generation uses the **active workspace's** profile, services, and personas
- Activate a workspace with `POST /workspaces/{id}/activate`
- The active workspace is returned via `GET /auth/me` → `user.active_workspace_id`

### Trial System
- Trial statuses: `auto_approved`, `pending_review`, `approved`, `rejected`
- `pending_review` and `rejected` users get `403` from all protected endpoints
- After email verification, submit device fingerprint immediately — backend determines trial outcome
- Fingerprint is a SHA-256 hash of device attributes (see `src/lib/fingerprint.ts`)

### Generation Quota
- Tracked as `generation_count_this_month` on `User` model
- Resets at month boundary
- Always read remaining quota from `GET /auth/subscription` response

### Key Database Models (Mobile-Relevant Fields)

```
User:
  id, email, full_name, subscription_tier, trial_status, is_admin,
  active_workspace_id, generation_count_this_month, ai_image_count_this_month,
  is_verified, has_password, avatar_url, is_trial, trial_days_remaining, trial_ended

Workspace:
  id, name, logo_url, company_url, company_name, industry, description,
  target_audience, brand_voice, default_tone, is_onboarded, is_default,
  brand_colors[], primary_color, visual_style, photography_style, visual_mood,
  brand_fonts[], logo_description, extracted_logo_url, visual_brand_analyzed

WorkspaceService:
  id, workspace_id, name, description, display_order, is_active

WorkspacePersona:
  id, workspace_id, name, description, age_range, job_titles[], seniority_level,
  industries[], location_tendency, motivations[], frustrations[], values[],
  aspirations[], preferred_content_formats[], tone_responsiveness[],
  engagement_triggers[], content_turn_offs[], platform_behavior{},
  vocabulary_level, jargon_tolerance, formality_preference, language_resonance[],
  is_primary, is_ai_generated, confidence_score, display_order

GeneratedPost (SavedPost in types):
  id, user_id, platform, content, original_text, principles_used[],
  explanation, hashtags[], tone_used, is_favorited, collection_id,
  image_base64, image_mime_type, created_at

Collection:
  id, user_id, name, description, post_count

SavedPrompt:
  id, user_id, workspace_id, prompt_text, display_name, display_order
```

---

## 3. Screen Map

| Screen File | Route | Web Equivalent | Purpose |
|---|---|---|---|
| `app/(auth)/login.tsx` | `/login` | `Login.tsx` | Email/password login |
| `app/(auth)/register.tsx` | `/register` | `Register.tsx` | Account creation |
| `app/(auth)/forgot-password.tsx` | `/forgot-password` | `ForgotPassword.tsx` | Password reset request |
| `app/(auth)/verify-email.tsx` | `/verify-email` | `VerifyEmail.tsx` | Email verification status |
| `app/(auth)/trial-pending.tsx` | `/trial-pending` | `TrialPending.tsx` | Awaiting admin review |
| `app/(auth)/trial-rejected.tsx` | `/trial-rejected` | `TrialRejected.tsx` | Account rejected |
| `app/(app)/_layout.tsx` | (guard) | `PrivateRoute` + `App.tsx` | Auth guard, workspace init |
| `app/(app)/onboarding.tsx` | `/onboarding` | `Onboarding.tsx` | First workspace setup |
| `app/(app)/(tabs)/generate/index.tsx` | `/generate` | `Tool.tsx` (form) | Prompt + config input |
| `app/(app)/(tabs)/generate/result.tsx` | `/generate` (results) | `Tool.tsx` (results panel) | Post cards + variation picker |
| `app/(app)/(tabs)/posts/index.tsx` | `/posts` | `MyPosts.tsx` | Saved posts list |
| `app/(app)/(tabs)/posts/[id].tsx` | `/posts/:id` | (modal) | Post detail + share |
| `app/(app)/(tabs)/settings/index.tsx` | `/settings` | (hub) | Settings menu |
| `app/(app)/(tabs)/settings/profile.tsx` | `/settings/profile` | `Profile.tsx` | User profile edit |
| `app/(app)/(tabs)/settings/workspaces/index.tsx` | `/settings/workspaces` | `Workspaces.tsx` | Workspace list |
| `app/(app)/(tabs)/settings/workspaces/[id].tsx` | `/settings/workspaces/:id` | (inline) | Workspace edit |
| `app/(app)/(tabs)/settings/subscription.tsx` | `/settings/subscription` | `Subscription.tsx` | Plans + Razorpay payment |
| `app/(app)/(tabs)/settings/connections.tsx` | `/settings/connections` | `Connections.tsx` | Social account connections |
| `app/(app)/(tabs)/settings/prompts.tsx` | `/settings/prompts` | (inline) | Saved prompts management |

### Bottom Tab Bar
4 tabs: **Generate** (wand icon), **My Posts** (bookmark icon), **Settings** (gear icon), plus a floating workspace switcher accessible from the tab bar header.

---

## 4. Generation Flow (SSE Streaming — Most Complex Feature)

### Request

`POST /api/v1/generate_stream` with `Content-Type: application/json` body:

```typescript
{
  text: string;                    // User's input prompt
  platforms: Platform[];           // ['instagram', 'linkedin', ...]
  platform_tones?: PlatformTone[]; // [{ platform: 'instagram', tone: 'casual' }, ...]
  image_mode?: 'none' | 'stock' | 'ai_generate';  // replaces include_images
  image_style_preference?: 'auto' | 'photo' | 'graphic'; // only sent when image_mode == 'ai_generate'
  service_id?: string;             // UUID — single service context
  service_ids?: string[];          // UUID[] — multi-service context
  persona_id?: string;             // UUID — single persona
  persona_ids?: string[];          // UUID[] — multi-persona
  force_regenerate?: boolean;      // Bypass duplicate cache
}
```

Flutter model: `ImageMode.none` / `ImageMode.stock` / `ImageMode.aiGenerate` constants in `lib/models/generate.dart`.

### SSE Event Sequence

Events arrive in this order (platform events arrive as each platform completes, not all at once):

```
event: started
data: { platforms: string[], include_images: boolean }

event: platform       ← one per platform, arrives as each completes
data: PlatformPostWithVariations

event: images         ← arrives after all platforms complete (if include_images: true)
data: { images: UnifiedImage[], platform_recommendations: Record<string, number> }

event: complete       ← final event
data: { analysis: Record<string,string>, principles_used: string[], timing: {...} }
```

If duplicate detected instead of `started`:
```
event: duplicate
data: { user_name: string, cached_data: { posts: PlatformPostWithVariations[], images?: {...} } }
```

### PlatformPostWithVariations (Core SSE Payload)

```typescript
interface PlatformPostWithVariations {
  platform: string;
  variations: Array<{
    content: string;      // The generated post text
    hook_type: string;    // 'bold_statement' | 'question_hook' | 'story_scenario'
    hashtags: string[];
  }>;
  principles_used: string[];
  tone_used: string;
  explanation: string;
  recommended_image_index?: number;
}
```

Number of variations per platform: 1 (Basic), 2 (Basic+), 3 (Pro).

### useSSE.ts Hook Interface

```typescript
interface SSECallbacks {
  onStarted?: (data: { platforms: string[]; include_images: boolean }) => void;
  onPlatform?: (data: PlatformPostWithVariations) => void;
  onImages?: (data: { images: UnifiedImage[]; platform_recommendations: Record<string, number> }) => void;
  onDuplicate?: (data: { user_name: string; cached_data: any }) => void;
  onComplete?: (data: { analysis: Record<string,string>; principles_used: string[]; timing: any }) => void;
  onError?: (error: string) => void;
}

function useSSE(): {
  streamGenerate: (request: GenerateRequest, callbacks: SSECallbacks) => void;
  abort: () => void;
  isStreaming: boolean;
}
```

### SSE Implementation Pattern

```typescript
// src/hooks/useSSE.ts — core pattern
const response = await fetch(`${API_BASE_URL}/generate_stream`, {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Authorization': `Bearer ${_token}`,
  },
  body: JSON.stringify(request),
  signal: abortController.signal,
});

const reader = response.body!.getReader();
const decoder = new TextDecoder();
let buffer = '';

while (true) {
  const { done, value } = await reader.read();
  if (done) break;
  buffer += decoder.decode(value, { stream: true });
  const parts = buffer.split('\n\n');
  buffer = parts.pop() ?? '';
  for (const part of parts) {
    // Parse 'event:' and 'data:' lines, call appropriate callback
    processSSEChunk(part, callbacks);
  }
}
```

Reference `processSSEText()` in the web's `frontend/src/services/api.ts` for the exact line-parsing logic.

### Duplicate Detection UX

When `duplicate` event fires, show a bottom sheet dialog:
- **"Use Previous Results"** — load from `cached_data`, do NOT increment generation count
- **"Generate Fresh"** — close dialog, resend with `force_regenerate: true`

---

## 5. State Management (Zustand Stores)

All stores adapted from web. Core interfaces are **identical** — only the persistence backend changes from `localStorage` to `AsyncStorage`/`SecureStore`.

### authStore.ts

```typescript
interface AuthState {
  user: User | null;
  isAuthenticated: boolean;
  isLoading: boolean;
  onboardingStatus: OnboardingStatus | null;
  login: (email: string, password: string, rememberMe?: boolean) => Promise<void>;
  logout: () => Promise<void>;
  fetchCurrentUser: () => Promise<void>;
  fetchOnboardingStatus: () => Promise<void>;
  clearAuth: () => void;
}
```

Mobile-specific changes:
- `login()`: after success → `await SecureStore.setItemAsync('access_token', token)` + `setApiToken(token)` (updates module-level var in api.ts)
- `logout()`: → `await api.logout()` (server invalidation) → `SecureStore.deleteItemAsync('access_token')` → `setApiToken(null)` → `router.replace('/(auth)/login')`
- App startup `fetchCurrentUser()`: read token from SecureStore → `setApiToken(token)` → then call `GET /auth/me`
- Persist with AsyncStorage adapter (non-sensitive fields only — not the token itself)

### workspaceStore.ts

Identical interface to web. No persistence (session-only). Holds:
- `workspaces: Workspace[]`
- `activeWorkspace: WorkspaceFull | null`
- `isLoading: boolean`

Methods: `fetchWorkspaces`, `setActiveWorkspace`, `activateWorkspace`

### postsStore.ts

Session-only, no persistence. Identical to web.

> **CRITICAL**: Always use `useShallow` when selecting from this store. The store returns enhanced state that creates new references on every render — without `useShallow` you get infinite re-renders.

### promptStore.ts

Persisted with AsyncStorage adapter. Holds cached saved prompts for offline-first display.

### notificationStore.ts

Persisted with AsyncStorage adapter (replaces `localStorage` for trial banner dismissal timestamps).

### themeStore.ts

Persisted with AsyncStorage. Also subscribes to `Appearance.addChangeListener` for system theme changes.

---

## 6. API Service (`src/services/api.ts`)

Start from the web `frontend/src/services/api.ts`. Key modifications for mobile:

### 1. Base URL

```typescript
import Constants from 'expo-constants';

const API_BASE_URL = __DEV__
  ? `http://${Constants.expoConfig?.hostUri?.split(':')[0] ?? '192.168.1.1'}:8000/api/v1`
  : 'https://api.marko-agent.ai/api/v1';
```

Or hardcode your dev machine's LAN IP for simplicity:
```typescript
const API_BASE_URL = __DEV__
  ? 'http://192.168.x.x:8000/api/v1'  // Replace with your LAN IP
  : 'https://api.marko-agent.ai/api/v1';
```

### 2. In-Memory Token

```typescript
let _token: string | null = null;
export const setApiToken = (token: string | null) => { _token = token; };

// Axios interceptor (sync — reads from module-level var):
this.client.interceptors.request.use((config) => {
  if (_token) config.headers.Authorization = `Bearer ${_token}`;
  return config;
});
```

### 3. 401 Handler

```typescript
import { router } from 'expo-router';
// Replace window.location.href = '/login' with:
router.replace('/(auth)/login');
```

### 4. Remove DEV_MODE Mocks

All `if (DEV_MODE)` branches can be removed. The web's mock system is not needed on mobile.

### 5. generatePostsStream()

Keep the `fetch`/`ReadableStream` implementation — it works on React Native. Extract the `processSSEText()` parsing logic into `src/hooks/useSSE.ts`.

### 6. Remove Browser Fingerprint

Remove the web `fingerprint.ts` import and calls. Mobile fingerprinting is handled by `src/lib/fingerprint.ts` using `expo-device` + `expo-crypto`.

---

## 7. TypeScript Types (`src/types/index.ts`)

Merge verbatim from two web source files:
- `frontend/src/types/index.ts`
- `frontend/src/types/workspace.ts`

Into a single `src/types/index.ts` file.

### Key Types Quick Reference

```typescript
type Platform = 'instagram' | 'linkedin' | 'twitter' | 'facebook';

type SubscriptionTier = 'basic' | 'basic_plus' | 'pro';

type ToneType =
  | 'professional' | 'conversational' | 'enthusiastic' | 'educational'
  | 'inspirational' | 'humorous' | 'authoritative' | 'storytelling'
  | 'casual' | 'urgent';

interface User {
  id: string;
  email: string;
  full_name: string | null;
  avatar_url: string | null;
  is_verified: boolean;
  has_password: boolean;
  subscription_tier: SubscriptionTier;
  is_pro: boolean;
  is_basic_plus: boolean;
  is_trial: boolean;
  trial_days_remaining: number;
  trial_ended: boolean;
  is_admin: boolean;
  created_at: string;
}

interface SubscriptionInfo {
  tier: SubscriptionTier;
  is_trial: boolean;
  trial_days_remaining: number;
  trial_ends_at: string | null;
  subscription_ends_at: string | null;
  trial_ended: boolean;
  subscription_status?: string | null;
  billing_cycle?: string | null;
  cancel_at_period_end?: boolean;
  pending_tier?: string | null;
  razorpay_subscription_id?: string | null;
  // Limits (read these, never hardcode):
  generation_limit: number;
  generations_used: number;
  generations_remaining: number;
  platforms_per_generation: number;
  variations_per_platform: number;
  image_limit: number;
  workspace_limit: number;
  prompt_limit: number;
  ai_images_limit: number;
  ai_images_used: number;
  ai_images_remaining: number;
  ai_image_edits_per_image: number;
  // Feature flags:
  can_use_ai_images: boolean;
  can_use_service_specific_posts: boolean;
  can_post_linkedin: boolean;
  can_post_instagram: boolean;
  can_post_facebook: boolean;
  can_post_twitter: boolean;
  pricing?: PricingInfo;
}

interface Workspace {
  id: string;
  name: string;
  logo_url: string | null;
  company_url: string | null;
  company_name: string | null;
  industry: string | null;
  description: string | null;
  target_audience: string | null;
  brand_voice: string | null;
  default_tone: string | null;
  brand_colors: string[] | null;
  primary_color: string | null;
  visual_style: string | null;
  is_default: boolean;
  is_onboarded: boolean;
  created_at: string;
  updated_at: string;
}

interface SavedPost {
  id: string;
  platform: Platform;
  content: string;
  original_text: string;
  principles_used: string[];
  explanation: string | null;
  hashtags: string[];
  tone_used: string | null;
  is_favorited: boolean;
  collection_id: string | null;
  image_base64: string | null;
  image_mime_type: string | null;
  created_at: string;
}
```

---

## 8. Phase Decisions

| Feature | Phase | Notes |
|---|---|---|
| Email/password auth | Phase 1 | Full implementation |
| Google OAuth | Phase 2 | Requires `expo-web-browser` + deep links + backend update |
| Core generation (Tool) | Phase 1 | Main value prop |
| My Posts + favorites | Phase 1 | Essential |
| Collections (view) | Phase 1 | Read-only — show in posts list |
| Collections (manage) | Phase 2 | Create/edit collections |
| Settings (profile, workspaces, prompts) | Phase 1 | Basic settings |
| Subscription / Razorpay | Phase 1 | Revenue critical |
| Social posting | Phase 2 | Complex OAuth per platform |
| Admin panel | Never | Web-only |
| Push notifications | Phase 2 | `expo-notifications` |
| Offline mode | Never | No offline generation |
| AI image generation | Phase 1 | Key differentiator |

---

## 9. Fingerprinting (`src/lib/fingerprint.ts`)

Device fingerprint for trial abuse prevention. Called once after email verification.

```typescript
import * as Device from 'expo-device';
import * as Crypto from 'expo-crypto';
import AsyncStorage from '@react-native-async-storage/async-storage';

const DEVICE_UUID_KEY = 'marko_device_uuid';

export async function getDeviceFingerprint(): Promise<string> {
  // Get or generate a persistent UUID for this device installation
  let deviceUuid = await AsyncStorage.getItem(DEVICE_UUID_KEY);
  if (!deviceUuid) {
    deviceUuid = Crypto.randomUUID();
    await AsyncStorage.setItem(DEVICE_UUID_KEY, deviceUuid);
  }

  const raw = [
    Device.brand ?? '',
    Device.modelName ?? '',
    Device.osVersion ?? '',
    String(Device.deviceType ?? ''),
    deviceUuid,
  ].join('|');

  return await Crypto.digestStringAsync(
    Crypto.CryptoDigestAlgorithm.SHA256,
    raw
  );
}
```

---

## 10. Flutter App (Phase 2 — Implemented)

> The planned React Native / Expo approach was **replaced** with Flutter. The Flutter app is the canonical mobile implementation. All future mobile work goes in `flutter_app/`.

### Location

```
marko-mobile/flutter_app/
```

### Tech Stack

| Flutter Package | Version | Purpose | Replaces (RN/Web) |
|---|---|---|---|
| `flutter_riverpod` | ^3.0.3 | State management (`Notifier<T>`) | Zustand stores |
| `go_router` | ^17.0.1 | Navigation + auth guard | Expo Router |
| `dio` | ^5.9.1 | HTTP client | Axios |
| `http` | ^1.6.0 | SSE streaming only (`client.send()`) | fetch/ReadableStream |
| `flutter_secure_storage` | ^10.0.0 | JWT token storage | expo-secure-store |
| `shared_preferences` | ^2.5.4 | Prefs + device UUID | AsyncStorage |
| `device_info_plus` | ^12.3.0 | Device fingerprinting | expo-device |
| `crypto` | ^3.0.7 | SHA-256 fingerprint | expo-crypto |
| `image_picker` | ^1.2.1 | Logo / avatar upload | expo-image-picker |
| `cached_network_image` | ^3.4.1 | Network image rendering | expo-image |
| `share_plus` | ^12.0.1 | Native share sheet (`SharePlus.instance.share(ShareParams(...))`) | expo-sharing |
| `google_fonts` | ^8.0.1 | Inter font (matches web) | web font stack |
| `intl` | ^0.20.2 | Date formatting | — |

### Project Structure

```
flutter_app/
├── pubspec.yaml
├── analysis_options.yaml
├── lib/
│   ├── main.dart                        # Entry point — ProviderScope wraps app
│   ├── app.dart                         # MaterialApp.router + theme selection
│   ├── core/
│   │   ├── constants.dart               # API_BASE_URL, platform colors/icons/labels
│   │   ├── theme.dart                   # Material 3 dark + light themes (Inter font)
│   │   └── router.dart                  # go_router with redirect guard
│   ├── models/                          # Dart equivalents of TypeScript types
│   │   ├── user.dart                    # User, UserPreferences
│   │   ├── workspace.dart               # Workspace, WorkspaceService, WorkspacePersona (+ copyWith), WorkspaceLimits
│   │   ├── post.dart                    # SavedPost, Collection, PostsResponse
│   │   ├── subscription.dart            # SubscriptionInfo (with tierDisplayName getter)
│   │   ├── generate.dart                # ImageMode, GenerateRequest (+ copyWith, imageMode, imageStylePreference),
│   │   │                                #   TextOverlay (x/y %, fontSize, bgColor, copyWith/toJson/fromJson),
│   │   │                                #   AIGeneratedImage (base64, prompt, editCount, textOverlay, copyWith/fromJson),
│   │   │                                #   PlatformPostWithVariations, PostVariation,
│   │   │                                #   UnifiedImage, GenerationState (+ aiGeneratedImages/aiImageLoading/aiImageError maps),
│   │   │                                #   ToneOption, PlatformTone
│   │   └── prompt.dart                  # SavedPrompt, PromptsResponse
│   ├── services/
│   │   ├── api_service.dart             # Singleton Dio client — mirrors api.ts exactly
│   │   │                                #   Social: getSocialPlatforms/Accounts/ConnectUrl/Keys, updateUserSocialKeys, disconnectSocialAccount
│   │   │                                #   Workspace: researchCompany, deleteWorkspaceService
│   │   │                                #   Personas: createPersona, updatePersona, deletePersona, setPrimaryPersona, generatePersonas
│   │   │                                #   AI Images: generateAiImage(platform,prompt,postContent,serviceId,imageStylePreference),
│   │   │                                #     editAiImage(originalPrompt,editInstruction,platform,currentEditCount,previousImageBase64),
│   │   │                                #     cacheAIImage(platform, image) — fire-and-forget
│   │   │                                #   Endpoints: /ai-image/generate, /ai-image/edit, /ai-image/cache (singular, not /ai-images/)
│   │   └── sse_service.dart             # http.Client().send() streaming with \n\n parser
│   ├── providers/                       # Riverpod Notifier<T> providers (= Zustand stores)
│   │   ├── auth_provider.dart           # AuthState + AuthNotifier + authProvider
│   │   ├── workspace_provider.dart      # WorkspaceState + WorkspaceNotifier
│   │   │                                #   + reloadPersonas, createPersona, updatePersona,
│   │   │                                #     deletePersona, setPrimaryPersona, generatePersonas, deleteService
│   │   ├── posts_provider.dart          # PostsState + PostsNotifier + GenerationNotifier
│   │   │                                #   + _lastRequest cache + forceRegenerate()
│   │   │                                #   + setAIGeneratedImage, setTextOverlay, clearAIImages (sync)
│   │   │                                #   + generateAIImageForPlatform, editAIImageForPlatform (async)
│   │   ├── prompt_provider.dart         # PromptState + PromptNotifier
│   │   └── preferences_provider.dart    # ThemeNotifier (ThemeMode) + PreferencesNotifier
│   ├── utils/
│   │   ├── fingerprint.dart             # FingerprintService — device_info_plus + crypto SHA-256
│   │   └── extensions.dart             # String/DateTime extensions (relativeTime, truncate, etc.)
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── login_screen.dart        # Email/password + remember me
│   │   │   ├── register_screen.dart     # Full name + email + password + confirm
│   │   │   ├── forgot_password_screen.dart
│   │   │   ├── verify_email_screen.dart # Auto-verifies from token, submits fingerprint
│   │   │   ├── trial_pending_screen.dart
│   │   │   └── trial_rejected_screen.dart
│   │   ├── onboarding/
│   │   │   └── onboarding_screen.dart   # 3-page PageView: welcome → workspace → audience
│   │   ├── shell/
│   │   │   └── shell_screen.dart        # StatefulShellRoute + workspace switcher header
│   │   ├── generate/
│   │   │   ├── generate_screen.dart     # Prompt input + platform/tone/persona selectors
│   │   │   └── result_screen.dart       # Streaming post cards + analysis accordion
│   │   ├── posts/
│   │   │   ├── posts_screen.dart        # List + search + collection chips + swipe-to-delete
│   │   │   └── post_detail_screen.dart  # Full post + copy/share + explanation
│   │   └── settings/
│   │       ├── settings_screen.dart     # Hub with user header + tier badge
│   │       ├── profile_screen.dart      # Name edit + change password
│   │       ├── workspaces_screen.dart   # List with active badge
│   │       ├── workspace_detail_screen.dart  # Edit form + brand DNA + research + services CRUD + personas nav + delete
│   │       ├── subscription_screen.dart # Usage bars + feature flags + upgrade CTA
│   │       ├── prompts_screen.dart      # Swipe-to-delete + add dialog
│   │       ├── connections_screen.dart  # Social platform cards + disconnect + Twitter API key sheet
│   │       ├── preferences_screen.dart  # Theme picker + default tone/platforms + notification switches
│   │       └── personas_screen.dart     # Persona CRUD + ExpansionTile detail + full form sheet + AI generate
│   └── widgets/
│       ├── common/
│       │   ├── marko_button.dart        # primary / secondary / ghost / danger variants
│       │   ├── marko_text_field.dart    # label + hint + error + suffix
│       │   ├── loading_overlay.dart     # Stack-based full-screen loading
│       │   ├── error_snackbar.dart      # showErrorSnackbar() / showSuccessSnackbar()
│       │   └── trial_banner.dart        # Trial days remaining — taps to /settings/subscription
│       ├── generate/
│       │   ├── platform_selector.dart   # Animated chips with per-platform color + icon
│       │   ├── tone_selector.dart       # DropdownButton with tone descriptions
│       │   ├── persona_selector.dart    # Bottom sheet with multi-select CheckboxListTile
│       │   └── post_card.dart           # Variation tabs + copy/share/save actions
│       └── posts/
│           ├── post_list_tile.dart      # Dismissible tile with swipe-to-delete
│           └── collection_chip.dart     # Filter chip with post count badge
└── assets/
    └── images/
        └── marko_logo.png               # 64×64 placeholder PNG (replace with real logo)
```

### Flutter Screen Map (go_router Paths)

| Screen | Route Path | Web Equivalent |
|---|---|---|
| `login_screen.dart` | `/auth/login` | `Login.tsx` |
| `register_screen.dart` | `/auth/register` | `Register.tsx` |
| `forgot_password_screen.dart` | `/auth/forgot-password` | `ForgotPassword.tsx` |
| `verify_email_screen.dart` | `/auth/verify-email?token=` | `VerifyEmail.tsx` |
| `trial_pending_screen.dart` | `/auth/trial-pending` | `TrialPending.tsx` |
| `trial_rejected_screen.dart` | `/auth/trial-rejected` | `TrialRejected.tsx` |
| `onboarding_screen.dart` | `/onboarding` | `Onboarding.tsx` |
| `shell_screen.dart` | (shell) | Tab layout |
| `generate_screen.dart` | `/generate` | `Tool.tsx` (form) |
| `result_screen.dart` | `/generate/result` | `Tool.tsx` (results) |
| `posts_screen.dart` | `/posts` | `MyPosts.tsx` |
| `post_detail_screen.dart` | `/posts/:id` | (modal/detail) |
| `settings_screen.dart` | `/settings` | Settings hub |
| `profile_screen.dart` | `/settings/profile` | `Profile.tsx` |
| `workspaces_screen.dart` | `/settings/workspaces` | `Workspaces.tsx` |
| `workspace_detail_screen.dart` | `/settings/workspaces/:id` | Workspace edit |
| `personas_screen.dart` | `/settings/workspaces/:id/personas` | Audience persona CRUD |
| `subscription_screen.dart` | `/settings/subscription` | `Subscription.tsx` |
| `prompts_screen.dart` | `/settings/prompts` | Prompts management |
| `connections_screen.dart` | `/settings/connections` | `Connections.tsx` |
| `preferences_screen.dart` | `/settings/preferences` | User preferences |

### State Management — Riverpod Providers

| Provider | Type | Equivalent Zustand Store |
|---|---|---|
| `authProvider` | `NotifierProvider<AuthNotifier, AuthState>` | `authStore.ts` |
| `authStateProvider` | `Provider<AuthState>` | (convenience read) |
| `currentUserProvider` | `Provider<User?>` | `authStore.user` |
| `workspaceProvider` | `NotifierProvider<WorkspaceNotifier, WorkspaceState>` | `workspaceStore.ts` |
| `activeWorkspaceProvider` | `Provider<Workspace?>` | `workspaceStore.activeWorkspace` |
| `workspaceServicesProvider` | `Provider<List<WorkspaceService>>` | `workspaceStore.services` |
| `workspacePersonasProvider` | `Provider<List<WorkspacePersona>>` | `workspaceStore.personas` |
| `subscriptionProvider` | `Provider<SubscriptionInfo?>` | `workspaceStore.subscription` |
| `postsProvider` | `NotifierProvider<PostsNotifier, PostsState>` | `postsStore.ts` |
| `generationProvider` | `NotifierProvider<GenerationNotifier, GenerationState>` | (inline in Tool.tsx) |
| `promptProvider` | `NotifierProvider<PromptNotifier, PromptState>` | `promptStore.ts` |
| `themeNotifierProvider` | `NotifierProvider<ThemeNotifier, ThemeMode>` | `themeStore.ts` |
| `themeModeProvider` | `Provider<ThemeMode>` | (convenience read) |
| `preferencesProvider` | `NotifierProvider<PreferencesNotifier, PreferencesState>` | `preferencesStore.ts` |

### Critical Flutter Patterns

#### In-Memory Token (sync Dio interceptor)
```dart
// lib/services/api_service.dart
String? _token;  // module-level
void setApiToken(String? token) { _token = token; }

// Interceptor reads synchronously (no async needed):
onRequest: (options, handler) {
  if (_token != null) options.headers['Authorization'] = 'Bearer $_token';
  handler.next(options);
},
```

#### SSE Streaming (lib/services/sse_service.dart)
```dart
final request = http.Request('POST', Uri.parse('$kApiBaseUrl/generate_stream'));
request.headers['Authorization'] = 'Bearer $token';
request.headers['Content-Type'] = 'application/json';
request.body = jsonEncode(requestBody);

final response = await client.send(request);
String buffer = '';
await for (final chunk in response.stream.transform(utf8.decoder)) {
  buffer += chunk;
  final parts = buffer.split('\n\n');
  buffer = parts.removeLast();  // keep incomplete event
  for (final part in parts) { _dispatchEvent(part, callbacks); }
}
```

#### Auth Guard (lib/core/router.dart)
```dart
redirect: (context, state) {
  final isAuthenticated = authState.token != null;
  if (!isAuthenticated && !isAuthRoute) return '/auth/login';
  if (isAuthenticated && isAuthRoute) {
    if (trialStatus == 'pending_review') return '/auth/trial-pending';
    if (trialStatus == 'rejected') return '/auth/trial-rejected';
    return '/generate';
  }
  return null;
},
```

#### Navigation Shell (3 tabs)
```dart
StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => ShellScreen(navigationShell: shell),
  branches: [
    StatefulShellBranch(routes: [GoRoute(path: '/generate', ...)]),
    StatefulShellBranch(routes: [GoRoute(path: '/posts', ...)]),
    StatefulShellBranch(routes: [GoRoute(path: '/settings', ...)]),
  ],
)
```

### Running the Flutter App

```powershell
# Always run from Windows PowerShell (Flutter is Windows-installed)
cd E:\MARKO\marko-mobile\flutter_app

flutter pub get          # Install dependencies
flutter analyze          # Check for errors (0 errors, 0 warnings expected)
flutter run              # Launch on connected device / emulator
flutter run -d chrome    # Web preview (limited — SSE may behave differently)
```

> **WSL Note**: Flutter is installed at `C:\tools\flutter` (Windows). Do NOT run `flutter` from inside WSL bash — use `powershell.exe -Command "cd E:\...; flutter ..."` or open a Windows PowerShell terminal.

### Verify Status (as of Phase 3 completion)

| Check | Status |
|---|---|
| `flutter pub get` | ✅ All packages resolved |
| `flutter analyze` | ✅ 0 errors, 0 warnings (17 info-only hints) |
| All Phase 1 screens (18) | ✅ Implemented |
| Phase 2 screens (3 new) | ✅ connections, preferences, personas |
| All Riverpod providers | ✅ 5 providers + persona/service CRUD methods |
| SSE streaming | ✅ via `http.Client().send()` |
| Auth guard | ✅ go_router redirect with trial_status check |
| Device fingerprinting | ✅ SHA-256 via device_info_plus + crypto |
| Material 3 dark theme | ✅ Indigo primary (#6366F1), matching web |
| Image mode (stock / AI) | ✅ `ImageMode` class, chips UI in generate screen |
| AI image style preference | ✅ Auto/Photo/Graphic chips in generate screen (Phase 3) |
| Force regenerate | ✅ `forceRegenerate()` in `GenerationNotifier` |
| Brand DNA fields | ✅ In workspace detail (5 fields + research button) |
| Services CRUD | ✅ Add / delete in workspace detail |
| Persona CRUD | ✅ Full form sheet + AI generate |
| AI image text overlay | ✅ Draggable text, font size, color row, share composited (Phase 3) |
| AI image per-platform state | ✅ `aiGeneratedImages/Loading/Error` maps in `GenerationState` (Phase 3) |
| Correct AI image endpoints | ✅ `/ai-image/` (singular) + `cacheAIImage` (Phase 3) |
| Debug APK built | ✅ `build\app\outputs\flutter-apk\app-debug.apk` (~151 MB) |

### What Remains for Future Phases

- **Razorpay payment**: `subscription_screen.dart` currently shows a "Visit web to upgrade" placeholder
- **Google OAuth**: Requires `google_sign_in` package + backend deep link callback URL update
- **Social posting (OAuth)**: Twitter/X posting (Pro tier) — mobile OAuth flow deferred; users directed to web
- **Collections management**: Create/rename/delete collections (currently filter-only)
- **Push notifications**: `firebase_messaging` for trial approval notifications

---

## 11. Change Log

| Date | Change | Files |
|------|--------|-------|
| 2026-02-20 | Initial documentation package created | CLAUDE.md, CONTEXT.md, API_REFERENCE.md |
| 2026-02-21 | Flutter app Phase 1 implemented (51 files) | `flutter_app/**` |
| 2026-02-28 | Flutter app Phase 2: new screens (connections, preferences, personas), 15 new API methods, ImageMode + copyWith on models, persona/service CRUD in providers, service selector + image mode + per-platform tones + prompt save/load in generate screen, _ImageSection + force regenerate in result screen, brand DNA + research + services CRUD + personas nav in workspace detail | `flutter_app/lib/**` |
| 2026-03-01 | Flutter app Phase 3 (AI image text overlay): Added `TextOverlay` + `AIGeneratedImage` models; fixed AI image endpoints (singular `/ai-image/`, added `cacheAIImage`); added per-platform AI image state (`aiGeneratedImages/Loading/Error`) to `GenerationState`; added `generateAIImageForPlatform` + `editAIImageForPlatform` + overlay setters to `GenerationNotifier`; added `image_style_preference` (Auto/Photo/Graphic) to generate screen; redesigned `_ImageSection` as `ConsumerStatefulWidget` with draggable text overlay, font size row, color row (incl. workspace brand colors), composited share via `RenderRepaintBoundary`; first debug APK built | `flutter_app/lib/models/generate.dart`, `flutter_app/lib/services/api_service.dart`, `flutter_app/lib/providers/posts_provider.dart`, `flutter_app/lib/screens/generate/generate_screen.dart`, `flutter_app/lib/screens/generate/result_screen.dart` |
