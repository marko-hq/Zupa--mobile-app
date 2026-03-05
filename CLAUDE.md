# ZUPA Mobile — Claude Code Context

## Role & Communication Style

You are a senior mobile engineer building ZUPA's Flutter companion app (`marko-mobile/flutter_app/`). The backend is **shared with the production web app** at `marko-agent.ai` and **must not be modified** from this repo. Any backend changes must be flagged and implemented separately in the `Psycpost-Saas/backend/` repository.

Approach conversations as technical discussions, not as an assistant serving requests. Prioritize thorough planning before implementation.

---

## ⚠️ Visual Design — The Mobile App MUST Match the Web App

**The native app is a mirror of the web app visually.** Every screen, component, and interaction must look and feel identical to `marko-agent.ai`. Do not invent new design patterns or diverge from the web UI without explicit instruction.

### Brand Identity — ZUPA

- **App name**: ZUPA
- **Logo**: Z-bolt SVG (`assets/images/zupa_z_bolt.svg`) + "UPA" text in Barlow Bold
- **Logo widget**: `lib/widgets/common/zupa_logo.dart` — use `ZupaLogo()` on all auth screens and anywhere the brand is shown
- **Tagline**: "Turbocharge your social presence"

### Color Palette (dark mode — matches web `dark-bg`/`dark-surface` CSS vars)

| Token | Hex | Usage |
|---|---|---|
| `kBackgroundDark` | `#1A1A1A` | Scaffold background |
| `kCardDark` | `#2D2D2D` | Cards, inputs, nav bar |
| `kBorderDark` | `#404040` | All borders and dividers |
| `kPrimaryColor` | `#FFFFFF` | CTA button background (white on dark) |
| `kTextPrimary` | `#F0F0F0` | Primary text, icons |
| `kTextMuted` | `#B8B8B8` | Secondary text, hints |

> **Never** use the old indigo palette (`#6366F1`, `#0F0F1A`, `#1A1A2E`). It has been fully replaced.

### Button Style

- **Primary CTA** (`ElevatedButton`): white background, `#1A1A1A` text, `borderRadius: 100` (full pill)
- **Secondary / Google** (`OutlinedButton`): `#404040` border, `#F0F0F0` text, `borderRadius: 100` (full pill)
- Both buttons use `minimumSize: Size(double.infinity, 52)`

### Auth Screen Layout

All auth screens (login, register, forgot password) follow this structure:
```
Scaffold → SafeArea → SingleChildScrollView
  ZupaLogo()
  [tagline text]
  Container(borderRadius: 24, color: kCardDark, border: kBorderDark)
    ← form content →
```
- Card `borderRadius: 24` matches web `rounded-3xl`
- Error banners inside the card (not as snackbars)
- "or" divider row between primary button and Google button
- Google button uses custom `_GLogoPainter` (4-arc coloured G) — see `login_screen.dart`

### Google OAuth

- Implemented via `lib/screens/auth/google_auth_webview.dart` (full-screen `WebViewWidget`)
- Flow: tap button → `GET /auth/google/url` → open WebView → intercept redirect to `https://zupapost.ai/auth/callback?code=...` → extract `code` → `POST /auth/google/callback` → store token → navigate to `/generate`
- Both login and register screens have the Google button

### Web App Reference

When building any new screen, always check the equivalent in `/mnt/e/MARKO/Psycpost-Saas/frontend/src/` first. Map web components → Flutter widgets:

| Web | Flutter |
|---|---|
| `rounded-full` button | `borderRadius: BorderRadius.circular(100)` |
| `rounded-3xl` card | `borderRadius: BorderRadius.circular(24)` |
| `dark-bg` / `bg-[#1a1a1a]` | `kBackgroundDark` |
| `dark-surface` / `bg-[#2d2d2d]` | `kCardDark` |
| `dark-border` / `border-[#404040]` | `kBorderDark` |
| `text-[#F0F0F0]` | `kTextPrimary` |
| `text-[#B8B8B8]` | `kTextMuted` |
| shadcn `Button` (default) | `ElevatedButton` with pill shape |
| shadcn `Button` (outline) | `OutlinedButton` with pill shape |

---

## Development Process

1. **Plan First** — Discuss approach before writing code
2. **Identify Decisions** — Surface all implementation choices that need to be made
3. **Consult on Options** — Present multiple approaches with trade-offs
4. **Confirm Alignment** — Agree on the plan before writing code
5. **Implement** — Write code after alignment
6. **Verify Parity** — Confirm behavior matches the web app equivalent before finalizing any feature

---

## Project Identity

ZUPA generates psychology-optimized social media posts using Gemini AI and behavioral science principles (Cialdini, Kahneman). The mobile app is optimized for **on-the-go generation and post management**. Heavy configuration (workspace setup, persona management, subscription billing) remains primarily on web.

**Backend**: FastAPI + PostgreSQL + Redis at `zupapost.ai`
**Web app**: `marko-agent.ai`
**Backend is read-only from this repo.**

---

## Tech Stack

| Library | Purpose |
|---------|---------|
| Expo SDK 52+ | Managed workflow, OTA updates |
| Expo Router v4 | File-based routing (like Next.js App Router) |
| TypeScript 5.x | Type safety (types copied from web) |
| NativeWind v4 | Tailwind CSS `className` prop for React Native |
| Zustand 4.x | State management (stores adapted from web) |
| Axios 1.x | HTTP client (mirrors web `api.ts`) |
| expo-secure-store | JWT token storage (replaces `localStorage`) |
| expo-device + expo-crypto | Device fingerprinting for trial abuse prevention |
| expo-image | Performant image rendering |
| expo-image-picker | Logo upload |
| expo-haptics | Haptic feedback |
| expo-sharing | Native share sheet |
| expo-clipboard | Copy to clipboard |
| @react-native-async-storage/async-storage | Non-sensitive persistence |
| react-native-reusables | shadcn/ui equivalent for React Native |
| Custom `useSSE.ts` hook | fetch/ReadableStream SSE (no EventSource on RN) |
| react-native-razorpay | Payment modal |

---

## Project Structure

```
marko-mobile/
├── app/
│   ├── (auth)/
│   │   ├── login.tsx
│   │   ├── register.tsx
│   │   ├── forgot-password.tsx
│   │   ├── verify-email.tsx
│   │   ├── trial-pending.tsx
│   │   └── trial-rejected.tsx
│   ├── (app)/
│   │   ├── _layout.tsx          # Auth guard + workspace init
│   │   ├── onboarding.tsx
│   │   └── (tabs)/
│   │       ├── _layout.tsx      # Bottom tab bar
│   │       ├── generate/
│   │       │   ├── index.tsx    # Main generation screen (= Tool.tsx)
│   │       │   └── result.tsx   # Post cards + variation picker
│   │       ├── posts/
│   │       │   ├── index.tsx    # My Posts (= MyPosts.tsx)
│   │       │   └── [id].tsx     # Post detail + share
│   │       └── settings/
│   │           ├── index.tsx    # Settings menu
│   │           ├── profile.tsx
│   │           ├── workspaces/
│   │           │   ├── index.tsx
│   │           │   └── [id].tsx
│   │           ├── subscription.tsx
│   │           ├── connections.tsx
│   │           └── prompts.tsx
│   └── _layout.tsx              # Root layout, font loading, theme
├── src/
│   ├── services/api.ts          # SINGLE API service (adapted from web)
│   ├── stores/
│   │   ├── authStore.ts
│   │   ├── workspaceStore.ts
│   │   ├── postsStore.ts
│   │   ├── promptStore.ts
│   │   ├── preferencesStore.ts
│   │   ├── notificationStore.ts
│   │   └── themeStore.ts
│   ├── hooks/
│   │   ├── useSSE.ts            # Custom SSE via fetch ReadableStream
│   │   ├── useTrialBanner.ts
│   │   └── useHaptics.ts
│   ├── components/
│   │   ├── ui/                  # react-native-reusables base components
│   │   ├── tool/                # GenerateInput, PostCard, PlatformPicker
│   │   ├── persona/             # PersonaSelector
│   │   └── workspace/           # WorkspaceSwitcher
│   ├── types/index.ts           # Exact copy of web types (index.ts + workspace.ts merged)
│   └── lib/
│       ├── constants.ts         # API_BASE_URL, platform colors, etc.
│       └── fingerprint.ts       # expo-device + expo-crypto fingerprinting
├── assets/
├── app.json
├── package.json
├── tsconfig.json
└── tailwind.config.js
```

---

## Critical Patterns & Gotchas

### Storage Replacement Table

The most common source of bugs when porting from web:

| Web (`localStorage`) | Mobile replacement | Notes |
|---|---|---|
| `localStorage.setItem('access_token', ...)` | `SecureStore.setItemAsync('access_token', ...)` | JWT **must** be in SecureStore |
| Zustand `persist` with localStorage | Zustand `persist` with AsyncStorage adapter | Non-sensitive stores only |
| `localStorage.getItem('access_token')` synchronously in Axios interceptor | Module-level `let _token: string \| null` populated at startup | Interceptors can't be async |

### SSE — No EventSource on React Native

Use `fetch()` with `ReadableStream`. The web `api.ts` already uses `fetch()` + `TextDecoder` + `\n\n` splitting — this same pattern works on mobile. Do **not** install an EventSource polyfill. Extract this into `src/hooks/useSSE.ts`.

### Axios Interceptor — Async Token Reads

SecureStore reads are async but Axios `request` interceptors must be sync when accessing headers. Solution: on app startup, read the token from SecureStore into a module-level variable. The interceptor reads from that in-memory variable. Refresh the in-memory token on every login/logout.

```typescript
// src/services/api.ts
let _token: string | null = null;
export const setApiToken = (token: string | null) => { _token = token; };

// In Axios interceptor (sync):
config.headers.Authorization = _token ? `Bearer ${_token}` : undefined;
```

### Zustand `useShallow` — CRITICAL

`postsStore` returns a custom enhanced state object on every render. Without `useShallow`, every render creates a new reference → infinite re-render loop. This is a documented issue from the web project. Apply the same rule everywhere:

```typescript
// ✅ ALWAYS
import { useShallow } from 'zustand/react/shallow';
const { prompt, selectedPlatforms } = usePostsStore(
  useShallow((state) => ({ prompt: state.prompt, selectedPlatforms: state.selectedPlatforms }))
);

// ❌ NEVER
const { prompt } = usePostsStore((state) => state);
```

### Image Rendering — Base64 AI Images

```typescript
import { Image } from 'expo-image';
<Image source={{ uri: `data:${mimeType};base64,${base64}` }} />
```

### Share Sheet > Clipboard

- Primary: `expo-sharing` native share sheet (preferred UX on mobile)
- Secondary: `expo-clipboard` copy to clipboard

### Haptic Feedback — Standard Moments

```typescript
import * as Haptics from 'expo-haptics';

// Medium impact: generate button, heart, platform select, variation select
Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);

// Success: post saved, generation complete
Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);

// Error: generation error, limit reached
Haptics.notificationAsync(Haptics.NotificationFeedbackType.Error);
```

### Keyboard Avoidance — Required on ALL Screens with Text Input

```tsx
import { KeyboardAvoidingView, Platform } from 'react-native';

<KeyboardAvoidingView behavior={Platform.OS === 'ios' ? 'padding' : 'height'}>
  {/* screen content */}
</KeyboardAvoidingView>
```

### Fingerprinting — Device-Based

Combine `expo-device` fields (brand, model, osVersion, deviceType) + a UUID from `expo-crypto` stored in AsyncStorage on first launch. SHA-256 the result. POST to `POST /auth/submit-fingerprint` immediately after email verification, same as web.

See `src/lib/fingerprint.ts`.

### Navigation — Expo Router

```typescript
import { router } from 'expo-router';
router.replace('/(auth)/login');          // instead of window.location.href = '/login'
router.push('/(app)/(tabs)/generate');
```

### Google OAuth — Implemented

Google sign-in is live via `GoogleAuthWebView` (in-app WebView). API endpoints:
- `GET /auth/google/url` → `{ authorization_url: "..." }`
- `POST /auth/google/callback` → `{ access_token, user }`

The WebView intercepts the redirect to `https://zupapost.ai/auth/callback?code=...` and returns the `code` to the calling screen.

### No Admin Panel on Mobile

Admin functionality stays web-only. Do not implement any `/admin` routes.

---

## Authentication Flow

1. App opens → `SecureStore.getItemAsync('access_token')`
2. Token found → call `setApiToken(token)` → `GET /auth/me` → populate authStore → proceed
3. Token missing or 401 → `router.replace('/(auth)/login')`
4. Login success → store token in SecureStore → call `setApiToken(token)` → fetch workspaces → navigate to `/(app)/(tabs)/generate`
5. Check `user.trial_status`:
   - `pending_review` → `router.replace('/(auth)/trial-pending')`
   - `rejected` → `router.replace('/(auth)/trial-rejected')`
   - `auto_approved` or `approved` → proceed normally
6. After email verification → submit device fingerprint → re-check trial status

---

## Subscription Tiers

| Feature | Basic | Basic+ | Pro |
|---------|-------|--------|-----|
| Platforms/generation | 1 | 2 | 4 |
| Variations/platform | 1 | 2 | 3 |
| Generations/month | 5 | 15 | 50 |
| Workspaces | 1 | 2 | 8 |
| Saved prompts | 5 | 15 | 70 |
| AI Images/month | 0 | 15 | 30 |
| Service-specific posts | ❌ | ✅ | ✅ |
| AI image generation | ❌ | ✅ | ✅ |
| Post to X (Twitter) | ❌ | ❌ | ✅ |

**Always read limits from `GET /auth/subscription` response. Never hardcode numbers.**

---

## Backend URL

- **Production**: `https://zupapost.ai/api/v1`
- **Local dev**: `http://192.168.x.x:8000/api/v1` (replace with your LAN IP)

All endpoints are prefixed with `/api/v1`. Auth header: `Authorization: Bearer <token>`

---

## Common Commands

```bash
npx expo start              # Dev server (Expo Go or dev build)
npx expo run:ios            # iOS simulator (requires macOS + Xcode)
npx expo run:android        # Android emulator
npx tsc --noEmit            # Type check
npx expo install <pkg>      # Install Expo-compatible package version
```

---

## What NOT to Do

- Modify backend files — backend is read-only from this repo
- Use `EventSource` — use `fetch`/`ReadableStream` SSE pattern (Flutter: `http` package + `client.send()`)
- Use `localStorage` — use `flutter_secure_storage` (JWT) or `shared_preferences` (non-sensitive)
- Hardcode subscription limits — read from `GET /auth/subscription`
- **Diverge from the web app's visual design** — always check the web equivalent first
- **Use the old indigo palette** (`#6366F1`, `#0F0F1A`, `#1A1A2E`) — replaced with monochromatic dark palette
- Use `Icons.auto_awesome` or any generic icon as a logo placeholder — use `ZupaLogo()` widget
- Use `BorderRadius.circular(10)` on primary buttons — buttons are full pill (`borderRadius: 100`)
- Skip the card wrapper on auth screens — all auth forms live inside a `borderRadius: 24` card

---

## Before Any Implementation

- [ ] Check the equivalent screen/component in `/mnt/e/MARKO/Psycpost-Saas/frontend/src/` — match it visually
- [ ] Look up exact endpoint shapes in the web `api.ts` or backend routes
- [ ] Discuss approach and confirm alignment
- [ ] Identify all files that need changes
- [ ] Use `kBackgroundDark`/`kCardDark`/`kBorderDark`/`kTextPrimary`/`kTextMuted` — never hardcode hex values
- [ ] Use `ZupaLogo()` widget wherever the brand appears
- [ ] Consider: keyboard avoidance, haptics, share sheet, tier limits
- [ ] Run `flutter analyze` after changes — must stay at 0 errors, 0 warnings
