# MARKO Mobile — API Reference

> Complete endpoint catalog for the shared FastAPI backend.
> Base URL: `https://api.marko-agent.ai/api/v1`
> All protected endpoints require: `Authorization: Bearer <token>`
>
> See CONTEXT.md §4 for the full SSE generation flow.
> See `src/types/index.ts` for all TypeScript interfaces.

---

## Auth (`/auth`)

### `POST /auth/register`

Create a new account. Sends verification email.

```typescript
// Request
{
  email: string;
  password: string;
  full_name: string;
}

// Response 200
{
  message: string;
  success: boolean;
}
```

Rate limit: 5 registrations/hour per IP.

---

### `POST /auth/login`

Authenticate and receive JWT token.

```typescript
// Request
{
  email: string;
  password: string;
  remember_me?: boolean;  // true = 30-day token, false = 7-day token
}

// Response 200
{
  access_token: string;
  token_type: 'bearer';
  user: User;  // Full user object — no need to call /auth/me separately
}
```

Rate limit: 10 attempts/15min per IP. Handle 429 gracefully.

> **Mobile note**: After receiving `access_token`, call `SecureStore.setItemAsync('access_token', token)` AND `setApiToken(token)`.

---

### `POST /auth/logout`

**Invalidates the JWT server-side** (session stored in Redis). Always call this — don't just delete the local token.

```typescript
// Request: Bearer token only, no body

// Response 200
{
  message: string;
  success: boolean;
}
```

> **Mobile note**: After this call succeeds, also call `SecureStore.deleteItemAsync('access_token')` and `setApiToken(null)`.

---

### `GET /auth/me`

Get the current authenticated user.

```typescript
// Response 200: User
{
  id: string;
  email: string;
  full_name: string | null;
  avatar_url: string | null;
  is_verified: boolean;
  has_password: boolean;
  subscription_tier: 'basic' | 'basic_plus' | 'pro';
  is_pro: boolean;
  is_basic_plus: boolean;
  is_trial: boolean;
  trial_days_remaining: number;
  trial_ended: boolean;
  is_admin: boolean;
  created_at: string;
}
```

---

### `PATCH /auth/me`

Update profile fields.

```typescript
// Request (all optional)
{
  full_name?: string;
  avatar_url?: string;
}

// Response 200: User (updated)
```

---

### `POST /auth/verify-email`

Verify email address with token from email link.

```typescript
// Request
{
  token: string;
}

// Response 200
{
  message: string;
  success: boolean;
}
```

After verification succeeds: submit device fingerprint immediately (see `/auth/submit-fingerprint`).

---

### `POST /auth/resend-verification`

Resend the verification email.

```typescript
// Request
{
  email: string;
}

// Response 200
{
  message: string;
  success: boolean;
}
```

Rate limit: 5/hour per email.

---

### `POST /auth/forgot-password`

Request a password reset email.

```typescript
// Request
{
  email: string;
}

// Response 200 (always succeeds — no email enumeration)
{
  message: string;
  success: boolean;
}
```

Rate limit: 5/hour per IP.

---

### `POST /auth/reset-password`

Set a new password using the reset token from email.

```typescript
// Request
{
  token: string;
  new_password: string;
}

// Response 200
{
  message: string;
  success: boolean;
}
```

---

### `POST /auth/change-password`

Change password for authenticated user.

```typescript
// Request (Bearer)
{
  current_password: string;
  new_password: string;
}

// Response 200
{
  message: string;
  success: boolean;
}
```

---

### `GET /auth/subscription`

Get subscription details and computed usage limits. **Read limits from here — never hardcode.**

```typescript
// Response 200: SubscriptionInfo
{
  tier: 'basic' | 'basic_plus' | 'pro';
  is_pro: boolean;
  is_basic_plus: boolean;
  is_trial: boolean;
  trial_days_remaining: number;
  trial_ends_at: string | null;
  subscription_ends_at: string | null;
  trial_ended: boolean;
  subscription_status?: string | null;     // 'active' | 'pending' | 'halted' | 'cancelled'
  billing_cycle?: string | null;           // 'monthly' | 'quarterly' | 'yearly'
  cancel_at_period_end?: boolean;
  pending_tier?: string | null;
  razorpay_subscription_id?: string | null;
  // Usage limits:
  generation_limit: number;
  generations_used: number;
  generations_remaining: number;
  platforms_per_generation: number;        // 1 | 2 | 4
  variations_per_platform: number;         // 1 | 2 | 3
  image_limit: number;
  workspace_limit: number;
  prompt_limit: number;
  ai_images_limit: number;
  ai_images_used: number;
  ai_images_remaining: number;
  ai_image_edits_per_image: number;        // 0 | 1 | 3
  // Feature flags:
  can_use_company_intelligence: boolean;
  can_use_learning_system: boolean;
  can_use_ai_images: boolean;
  can_use_context_aware_images: boolean;
  can_use_service_specific_posts: boolean;
  can_post_linkedin: boolean;
  can_post_instagram: boolean;
  can_post_facebook: boolean;
  can_post_twitter: boolean;
  // Pricing:
  pricing?: {
    basic: { monthly: number; quarterly: number; yearly: number };
    basic_plus: { monthly: number; quarterly: number; yearly: number };
    pro: { monthly: number; quarterly: number; yearly: number };
  };
}
```

---

### `POST /auth/submit-fingerprint`

Submit device fingerprint for trial abuse detection. Call immediately after email verification.

```typescript
// Request (Bearer)
{
  fingerprint: string;  // SHA-256 hex string from src/lib/fingerprint.ts
}

// Response 200
{
  status: string;
  message: string;
  trial_status?: 'auto_approved' | 'pending_review' | 'approved' | 'rejected';
}
```

---

### `GET /auth/trial-status`

Check current trial approval status.

```typescript
// Response 200
{
  trial_status: 'auto_approved' | 'pending_review' | 'approved' | 'rejected';
  can_access_app: boolean;
  message: string;
  needs_fingerprint: boolean;
}
```

---

### `GET /auth/preferences`

Get user preferences.

```typescript
// Response 200
{
  default_tone: string | null;
  default_platforms: string[];
  email_notifications: boolean;
  marketing_emails: boolean;
  enter_to_send: boolean;
}
```

---

### `PATCH /auth/preferences`

Update user preferences.

```typescript
// Request (all optional)
{
  default_tone?: string | null;
  default_platforms?: string[];
  email_notifications?: boolean;
  marketing_emails?: boolean;
  enter_to_send?: boolean;
}

// Response 200: UserPreferences (updated)
```

---

### `GET /auth/social-keys`

Get masked Twitter API keys.

```typescript
// Response 200
{
  twitter_api_key?: string | null;       // Masked: "abcd...wxyz"
  twitter_api_secret?: string | null;
  twitter_access_token?: string | null;
  twitter_access_token_secret?: string | null;
  has_twitter_keys?: boolean;
  twitter_username?: string | null;
}
```

---

### `PATCH /auth/social-keys`

Save Twitter API keys. Backend verifies keys before saving.

```typescript
// Request
{
  twitter_api_key: string;
  twitter_api_secret: string;
  twitter_access_token: string;
  twitter_access_token_secret: string;
}

// Response 200: UserSocialKeys (updated, masked)
```

---

## Generation

### `POST /generate_stream` (SSE)

Generate psychology-optimized posts. Returns a Server-Sent Events stream.

```typescript
// Request body (JSON)
{
  text: string;                    // User's input prompt
  platforms: Platform[];           // ['instagram', 'linkedin', 'twitter', 'facebook']
  platform_tones?: PlatformTone[]; // [{ platform: 'instagram', tone: 'casual' }]
  include_images?: boolean;        // Request stock image suggestions
  service_id?: string;             // Single workspace service context
  service_ids?: string[];          // Multiple workspace services
  persona_id?: string;             // Single audience persona
  persona_ids?: string[];          // Multiple audience personas
  force_regenerate?: boolean;      // Bypass duplicate cache
}

// SSE Events (see CONTEXT.md §4 for full details)
// event: started  → { platforms: string[], include_images: boolean }
// event: platform → PlatformPostWithVariations (one per platform)
// event: images   → { images: UnifiedImage[], platform_recommendations: Record<string, number> }
// event: duplicate → { user_name: string, cached_data: { posts: PlatformPostWithVariations[], images?: any } }
// event: complete → { analysis: Record<string,string>, principles_used: string[], timing: any }
```

```typescript
interface PlatformPostWithVariations {
  platform: string;
  variations: Array<{
    content: string;
    hook_type: string;   // 'bold_statement' | 'question_hook' | 'story_scenario'
    hashtags: string[];
  }>;
  principles_used: string[];
  tone_used: string;
  explanation: string;
  recommended_image_index?: number;
}

interface UnifiedImage {
  id: string;
  url: string;
  thumbnail: string;
  photographer: string;
  photographer_url: string;
  download_url: string;
  width: number;
  height: number;
  description?: string;
  source: 'pexels' | 'unsplash';
  attribution: string;
}
```

---

### `GET /tones`

Get available tone presets.

```typescript
// Response 200
{
  tones: Array<{
    id: string;        // e.g. 'professional'
    name: string;
    description: string;
  }>;
}
```

---

### `GET /principles`

Get available psychological principles.

```typescript
// Response 200
{
  principles: Array<{
    id: string;
    name: string;
    description: string;
  }>;
}
```

---

## Workspaces (`/workspaces`)

### `GET /workspaces`

List all workspaces for the current user.

```typescript
// Response 200
{
  workspaces: Workspace[];
  active_workspace_id: string | null;
  limits: {
    current_count: number;
    max_allowed: number;
    can_create: boolean;
    tier: string;
  };
}
```

---

### `POST /workspaces`

Create a new workspace.

```typescript
// Request
{
  name: string;
  company_url?: string;
  logo_url?: string;
  industry?: string;
  description?: string;
  target_audience?: string;
  brand_voice?: string;
}

// Response 201: Workspace
```

---

### `GET /workspaces/active`

Get the active workspace with full details.

```typescript
// Response 200
{
  workspace: Workspace;
  services: WorkspaceService[];
  social_connections: WorkspaceSocialConnection[];
}
```

---

### `GET /workspaces/{workspace_id}`

Get a specific workspace with full details.

```typescript
// Response 200
{
  workspace: Workspace;
  services: WorkspaceService[];
  social_connections: WorkspaceSocialConnection[];
}
```

---

### `PATCH /workspaces/{workspace_id}`

Update workspace fields.

```typescript
// Request (all optional)
{
  name?: string;
  company_url?: string;
  logo_url?: string;
  company_name?: string;
  industry?: string;
  description?: string;
  target_audience?: string;
  brand_voice?: string;
  default_tone?: string;
  brand_colors?: string[];
  primary_color?: string;
  visual_style?: string;
  visual_mood?: string;
  photography_style?: string;
  logo_description?: string;
}

// Response 200: Workspace (updated)
```

---

### `DELETE /workspaces/{workspace_id}`

Soft-delete a workspace (recoverable for a period).

```typescript
// Response 200
{
  message: string;
  success: boolean;
}
```

---

### `POST /workspaces/{workspace_id}/activate`

Set this workspace as the active one for generation.

```typescript
// Response 200
{
  message: string;
  active_workspace_id: string;
}
```

---

### `POST /workspaces/{workspace_id}/research`

AI research the company from its website. Updates workspace fields automatically.

```typescript
// Request
{
  website_url: string;
}

// Response 200: WorkspaceResearchResponse
{
  name: string;
  website_url: string;
  industry: string | null;
  description: string | null;
  target_audience: string | null;
  brand_voice: string | null;
  suggested_services: Array<{ name: string; description: string }>;
  brand_colors: string[] | null;
  primary_color: string | null;
  visual_style: string | null;
  photography_style: string | null;
  visual_mood: string | null;
  brand_fonts: string[] | null;
  logo_description: string | null;
  extracted_logo_url: string | null;
  visual_brand_analyzed: boolean;
}
```

---

### `GET /workspaces/deleted`

List soft-deleted workspaces (for recovery UI).

```typescript
// Response 200
{
  workspaces: Array<Workspace & { days_until_permanent: number; can_recover: boolean }>;
}
```

---

### `POST /workspaces/{workspace_id}/restore`

Recover a soft-deleted workspace.

```typescript
// Response 200: Workspace (restored)
```

---

### `GET /workspaces/limits`

Check workspace creation limits.

```typescript
// Response 200
{
  current_count: number;
  max_allowed: number;
  can_create: boolean;
  tier: string;
}
```

---

## Workspace Services (`/workspaces/{workspace_id}/services`)

### `GET /workspaces/{workspace_id}/services`

```typescript
// Response 200
{
  services: WorkspaceService[];
}
```

### `POST /workspaces/{workspace_id}/services`

```typescript
// Request
{
  name: string;
  description?: string;
}
// Response 201: WorkspaceService
```

### `PATCH /workspaces/{workspace_id}/services/{service_id}`

```typescript
// Request (all optional)
{
  name?: string;
  description?: string;
}
// Response 200: WorkspaceService (updated)
```

### `DELETE /workspaces/{workspace_id}/services/{service_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

### `PUT /workspaces/{workspace_id}/services/reorder`

```typescript
// Request
{
  service_ids: string[];  // Ordered list of IDs
}
// Response 200: { message: string; success: boolean }
```

---

## Personas (`/workspaces/{workspace_id}/personas`)

### `GET /workspaces/{workspace_id}/personas`

```typescript
// Response 200
{
  personas: WorkspacePersona[];
  count: number;
}
```

### `POST /workspaces/{workspace_id}/personas/generate`

AI-generates 2 audience personas from workspace context.

```typescript
// Request (all optional)
{
  count?: number;           // Default: 2
  replace_existing?: boolean;
}

// Response 200
{
  personas: WorkspacePersona[];
  message: string;
}
```

### `POST /workspaces/{workspace_id}/personas`

Manually create a persona.

```typescript
// Request
{
  name: string;
  description?: string | null;
  age_range?: string | null;
  job_titles?: string[] | null;
  seniority_level?: string | null;
  industries?: string[] | null;
  location_tendency?: string | null;
  motivations?: string[] | null;
  frustrations?: string[] | null;
  values?: string[] | null;
  aspirations?: string[] | null;
  preferred_content_formats?: string[] | null;
  tone_responsiveness?: string[] | null;
  engagement_triggers?: string[] | null;
  content_turn_offs?: string[] | null;
  platform_behavior?: Record<string, {
    usage_pattern?: string | null;
    active_times?: string | null;
    content_preference?: string | null;
    engagement_style?: string | null;
  }> | null;
  vocabulary_level?: string | null;
  jargon_tolerance?: string | null;
  formality_preference?: string | null;
  language_resonance?: string[] | null;
  is_primary?: boolean;
}

// Response 201: WorkspacePersona
```

### `PATCH /workspaces/{workspace_id}/personas/{persona_id}`

Same fields as create, all optional.

```typescript
// Response 200: WorkspacePersona (updated)
```

### `DELETE /workspaces/{workspace_id}/personas/{persona_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

### `POST /workspaces/{workspace_id}/personas/{persona_id}/set-primary`

Mark as the default persona for this workspace.

```typescript
// Response 200: { message: string; success: boolean }
```

---

## Posts (`/posts`)

### `POST /posts`

Save a generated post. Called when user taps the heart/save icon.

```typescript
// Request (Bearer)
{
  platform: string;
  content: string;
  original_text: string;
  principles_used: string[];
  explanation: string;
  hashtags: string[];
  tone_used: string;
  is_favorited: boolean;
  collection_id?: string | null;
  image_base64?: string | null;
  image_mime_type?: string | null;
}

// Response 201: SavedPost
{
  id: string;
  platform: string;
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

### `GET /posts`

List saved posts with pagination and filters.

```typescript
// Query params (all optional)
// platform: string          — filter by platform
// is_favorited: boolean     — filter favorites only
// collection_id: string     — filter by collection
// search: string            — full-text search
// page: number              — default 1
// per_page: number          — default 20

// Response 200
{
  posts: SavedPost[];
  total: number;
  page: number;
  per_page: number;
  total_pages: number;
}
```

---

### `PATCH /posts/{post_id}/favorite`

Toggle favorite status.

```typescript
// Request
{
  is_favorited: boolean;
}

// Response 200: SavedPost (updated)
```

---

### `PATCH /posts/{post_id}/collection`

Move a post to a collection (or remove from collection).

```typescript
// Request
{
  collection_id: string | null;
}

// Response 200: SavedPost (updated)
```

---

### `DELETE /posts/{post_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

---

## Collections (`/collections`)

### `GET /collections`

```typescript
// Response 200
{
  collections: Array<{
    id: string;
    name: string;
    description: string | null;
    post_count: number;
    created_at: string;
    updated_at: string;
  }>;
}
```

### `POST /collections`

```typescript
// Request
{
  name: string;
  description?: string;
}
// Response 201: Collection
```

### `PATCH /collections/{collection_id}`

```typescript
// Request (all optional)
{
  name?: string;
  description?: string;
}
// Response 200: Collection (updated)
```

### `DELETE /collections/{collection_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

---

## Saved Prompts (`/prompts`)

### `GET /prompts`

Get saved prompts for the active workspace.

```typescript
// Response 200
{
  prompts: Array<{
    id: string;
    prompt_text: string;
    display_name: string;
    display_order: number;
    created_at: string;
    updated_at: string;
  }>;
  total_count: number;
  limit: number;
  can_save_more: boolean;
}
```

### `POST /prompts`

Save a new prompt.

```typescript
// Request
{
  prompt_text: string;
  display_name?: string;  // Auto-generated from text if omitted
}

// Response 201: SavedPrompt
```

### `PATCH /prompts/{prompt_id}`

```typescript
// Request
{
  display_name: string;
}
// Response 200: SavedPrompt (updated)
```

### `DELETE /prompts/{prompt_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

### `PUT /prompts/reorder`

```typescript
// Request
{
  prompt_ids: string[];  // All prompt IDs in desired order
}
// Response 200: { message: string; success: boolean }
```

### `GET /prompts/limits`

```typescript
// Response 200
{
  current_count: number;
  max_allowed: number;
  can_save_more: boolean;
  tier: string;
}
```

---

## AI Images (`/ai-image`)

Available to Basic+ and Pro users only. Check `can_use_ai_images` from `/auth/subscription` before calling.

### `POST /ai-image/generate`

Generate an AI image for a post.

```typescript
// Request (Bearer)
{
  text: string;           // Original user input
  platform: string;       // Target platform for aspect ratio
  post_content?: string;  // Generated post text for better context
  service_id?: string;    // Service context
}

// Response 200
{
  image: {
    image_base64: string | null;   // Base64-encoded image data
    image_url?: string | null;
    image_prompt: string;          // Prompt used to generate
    mime_type?: string | null;
    success: boolean;
    error?: string | null;
    edit_count?: number;
  };
  remaining_generations: number;
  max_edits_allowed: number;       // 0 (Basic), 1 (Basic+), 3 (Pro)
}
```

Render: `<Image source={{ uri: \`data:${mimeType};base64,${base64}\` }} />`

---

### `POST /ai-image/edit`

Edit an existing AI-generated image.

```typescript
// Request (Bearer)
{
  original_prompt: string;
  edit_instruction: string;
  platform: string;
  current_edit_count: number;       // For server-side limit validation
  previous_image_base64?: string;   // Previous image for visual context
  image_prompt?: string;
}

// Response 200: same shape as /ai-image/generate response
```

---

### `GET /ai-image/limits`

```typescript
// Response 200
{
  can_generate: boolean;
  max_edits_per_image: number;  // 0 | 1 | 3
  tier: string;
}
```

---

## Payments (`/payments`)

### Razorpay Subscription Flow

**Step 1**: Get config
```typescript
// GET /payments/config
// Response 200
{
  key_id: string;      // Razorpay publishable key
  currency: string;    // 'INR'
  name: string;
  description: string;
  theme_color: string;
}
```

**Step 2**: Get pricing
```typescript
// GET /payments/pricing
// Response 200
{
  currency: string;
  basic: { monthly: number; quarterly: number; yearly: number };      // amounts in paise
  basic_plus: { monthly: number; quarterly: number; yearly: number };
  pro: { monthly: number; quarterly: number; yearly: number };
}
```

**Step 3**: Create subscription
```typescript
// POST /payments/create-subscription
// Request
{
  tier: 'basic' | 'basic_plus' | 'pro';
  billing_cycle: 'monthly' | 'quarterly' | 'yearly';
  coupon_code?: string;
}

// Response 200
{
  subscription_id: string;   // Razorpay subscription ID
  plan_id: string;
  tier: string;
  amount: number;            // In paise
  key_id: string;
  user_email: string;
  user_name: string;
  customer_id: string;
  // ... additional Razorpay fields
}
```

**Step 4**: Open Razorpay modal (`react-native-razorpay`)
```typescript
import RazorpayCheckout from 'react-native-razorpay';

const options = {
  key: config.key_id,
  subscription_id: createResponse.subscription_id,
  name: 'MARKO',
  description: `${tier} Plan`,
  prefill: {
    email: user.email,
    name: user.full_name ?? '',
  },
  theme: { color: config.theme_color },
};

RazorpayCheckout.open(options)
  .then((data) => verifySubscription(data))
  .catch((error) => handlePaymentError(error));
```

**Step 5**: Verify payment
```typescript
// POST /payments/verify-subscription
// Request
{
  razorpay_subscription_id: string;
  razorpay_payment_id: string;
  razorpay_signature: string;
  tier: 'basic' | 'basic_plus' | 'pro';
  billing_cycle: 'monthly' | 'quarterly' | 'yearly';
}

// Response 200
{
  success: boolean;
  tier: string;
  subscription_ends_at: string;
}
```

---

### `POST /payments/cancel-subscription`

```typescript
// Request
{
  cancel_immediately: boolean;
  reason?: string;
}

// Response 200
{
  message: string;
  success: boolean;
  cancelled_at?: string;
  ends_at?: string;
}
```

---

### `GET /payments/subscription-status`

```typescript
// Response 200
{
  has_subscription: boolean;
  subscription_status: string | null;
  tier: string;
  billing_cycle: string | null;
  current_period_end: string | null;
  cancel_at_period_end: boolean;
  pending_tier: string | null;
  razorpay_subscription_id: string | null;
}
```

---

### `POST /payments/validate-coupon`

```typescript
// Query: ?code=COUPON123

// Response 200
{
  valid: boolean;
  message: string;
  discount_percent?: number;
  discount_amount?: number;
}
```

---

## Social Connections (`/social`)

> Phase 2 feature (OAuth flows). The connect/callback endpoints require web-based OAuth. Phase 1: show connected accounts read-only.

### `GET /social/platforms`

```typescript
// Response 200
{
  platforms: Array<{
    platform: string;
    is_configured: boolean;
    display_name: string;
    description: string;
  }>;
}
```

### `GET /social/accounts`

```typescript
// Response 200
{
  accounts: Array<{
    id: string;
    platform: string;
    account_name: string | null;
    account_username: string | null;
    account_avatar_url: string | null;
    account_type: string;
    is_active: boolean;
    last_used_at: string | null;
    last_error: string | null;
  }>;
}
```

### `GET /social/connect/{platform}` ← Phase 2

```typescript
// Response 200
{
  auth_url: string;
  state: string;
}
```

### `POST /social/callback/{platform}` ← Phase 2

Exchange OAuth code for token.

```typescript
// Request
{
  code: string;
  state: string;
}
// Response 200: ConnectedSocialAccount
```

### `DELETE /social/accounts/{account_id}`

```typescript
// Response 200: { message: string; success: boolean }
```

### `POST /social/post` ← Phase 2

Post content to a connected social account.

```typescript
// Request
{
  platform: string;
  account_id: string;
  content: string;
  image_url?: string;
  hashtags?: string[];
}

// Response 200
{
  success: boolean;
  post_id?: string;
  post_url?: string;
  error?: string;
}
```

---

## Error Responses

All endpoints may return:

```typescript
// 400 Bad Request
{ detail: string }

// 401 Unauthorized — token expired/invalid
{ detail: 'Not authenticated' }

// 403 Forbidden — trial pending/rejected, or feature gated
{ detail: string }  // e.g. 'Trial pending review' or 'Upgrade to Pro to access this feature'

// 404 Not Found
{ detail: string }

// 422 Validation Error
{
  detail: Array<{
    loc: string[];
    msg: string;
    type: string;
  }>;
}

// 429 Too Many Requests
{ detail: string }  // Rate limit message
```

> **Mobile note**: Handle 429 by showing a toast/snackbar with the retry timing. Handle 403 by checking if it's a trial issue (redirect) or a tier-gate issue (show upgrade prompt).
