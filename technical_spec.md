<specification_planning>

## 1. Core System Architecture Analysis

**Primary Components**:
- **Capture Layer**: Browser extension (Chrome/Safari), iOS Share Sheet, Web Clipper fallback
- **Edge Layer**: Phoenix API on Fly.io with Oban queue
- **Processing Layer**: AI workers for summarization + embedding generation
- **Storage Layer**: PostgreSQL + pgvector, Redis for rate limiting
- **Delivery Layer**: Resend email service, LiveView dashboard

**Key Architectural Decisions**:
- Elixir/Phoenix chosen for concurrency and fault tolerance - aligns well with background job processing
- Oban for job queue (Postgres-backed, native Elixir)
- pgvector for embedding storage/similarity search
- Multi-region via Fly.io read replicas

**Challenges**:
- Timezone handling for 6 AM local delivery across global users
- DOM content capture from share sheet (bypassing paywalls user can see)
- Rate limiting with graceful degradation (queue overflow, not rejection)

## 2. Project Structure Planning

**Monorepo Structure**:
```
unread/
├── apps/
│   ├── api/           # Phoenix backend
│   ├── web/           # LiveView dashboard  
│   └── extension/     # Browser extension (TypeScript)
├── packages/
│   ├── shared/        # Shared types/utilities
│   └── email/         # React email templates
└── mobile/            # React Native share extension
```

**Backend Organization** (Phoenix contexts):
- `Unread.Accounts` - User management, auth, billing state
- `Unread.Captures` - Capture creation, deduplication, archival
- `Unread.Processing` - AI summarization, embedding generation
- `Unread.Digests` - Digest compilation, delivery scheduling
- `Unread.Billing` - Stripe integration, plan management
- `Unread.Analytics` - Event tracking, metrics

## 3. Feature Specification Breakdown

### Capture Flow
1. User triggers capture (hotkey/share sheet)
2. Extension extracts URL + DOM content (Reader View)
3. POST to `/api/v1/captures` with auth token
4. Rate limit check (token bucket)
5. Duplicate detection (canonical URL + content hash)
6. If duplicate → "Resurfaced" response, move to top of queue
7. If new → Insert to DB, queue for processing
8. Return immediate success with optimistic UI

**Edge Cases**:
- Offline capture → local IndexedDB queue
- Paywall content → DOM from client, not server scrape
- Screenshot capture → store PNG + OCR later
- Rate limit exceeded → queue with "processing later" status

### Processing Flow
1. Oban worker picks up capture jobs (overnight batch or on-demand)
2. Content type detection (article/code/thread/image)
3. Model routing based on complexity
4. Summarization with confidence scoring
5. Fallback to extractive quotes if confidence < 0.7
6. Embedding generation via Voyage 3.5
7. Update capture record with summary + embedding

**Edge Cases**:
- API timeout → retry with exponential backoff (max 3)
- Rate limit from AI provider → queue for later
- Low confidence → flag for "Key Quotes" fallback
- Empty/unparseable content → "Save URL Only" state

### Digest Generation Flow
1. Cron job at 5:30 AM per timezone bucket
2. Fetch unprocessed captures for each user
3. AI-categorize into thematic groups
4. Select "Top Story" (highest significance score)
5. Generate Smart Brevity summaries (8-14 word sentences)
6. Compile email HTML via React Email
7. Send via Resend at 6:00 AM local
8. Track open/click events

**Edge Cases**:
- No new captures → skip or send "catch up on Forgotten Gems"
- Processing not complete → include partial digest with "processing" items
- Email delivery failure → retry queue with backoff

## 4. Database Schema Design

**Core Tables**:
- `users` - account info, preferences, billing state
- `captures` - saved content with summaries/embeddings
- `digests` - generated digests with tracking
- `tags` - user-defined + AI-generated tags
- `captures_tags` - many-to-many junction
- `team_memberships` - team tier support
- `subscriptions` - Stripe subscription state

**Indexes Required**:
- `captures(user_id, created_at DESC)` - chronological listing
- `captures(canonical_url)` - duplicate detection
- `captures USING ivfflat (embedding vector_cosine_ops)` - similarity search
- `digests(user_id, sent_at)` - digest history
- `users(stripe_customer_id)` - billing lookups

**Challenges**:
- pgvector index tuning (IVFFlat vs HNSW tradeoffs)
- Timezone storage (store UTC, convert on read)
- Content hash algorithm selection (simhash for near-duplicate detection)

## 5. Server Actions & Integrations

**External APIs**:
- Anthropic Claude API (summarization)
- Voyage AI API (embeddings)
- Stripe (billing)
- Resend (email)

**Action Categories**:
1. **Capture Actions**: create, archive, tag, resurface
2. **Processing Actions**: summarize, embed, categorize
3. **Digest Actions**: generate, send, track
4. **Billing Actions**: checkout, manage, webhook handling
5. **User Actions**: onboard, preferences, delete account

## 6. Design System Planning

**Brand Identity**:
- Confident, slightly irreverent tone
- Dark mode primary (knowledge workers, late-night saving)
- Clean typography (system fonts for performance)
- Card-based layout for digests

**Color Palette** (proposed):
- Primary: Deep purple (#6366F1) - "unread" indicator color
- Background: Near-black (#0F0F0F) dark, White (#FFFFFF) light
- Success: Green (#22C55E) - "saved" confirmation
- Warning: Amber (#F59E0B) - low confidence badge
- Text: Gray scale with high contrast

**Component Patterns**:
- Capture modal (extension popup)
- Digest cards (email + web)
- Dashboard list view
- Settings panels
- Onboarding wizard

## 7. Component Architecture

**Server Components** (LiveView):
- Dashboard layout
- Capture list with pagination
- Digest archive
- Settings forms

**Client Components** (Extension):
- Popup UI
- Capture overlay
- Tag input
- Sync status indicator

**Shared Interfaces**:
- Capture type definitions
- API response shapes
- Event payload types

## 8. Authentication Strategy

**Auth Provider**: Roll own with Phoenix (or Pow library)
- Magic link + password
- Google OAuth
- Session-based for web
- JWT for extension/API

**Authorization**:
- Plan-based feature gating
- Team role permissions (admin/member)
- Rate limit enforcement by plan

## 9. Data Flow Architecture

**Capture Path**:
Extension → Edge API → Rate Limiter → Postgres → Oban Queue

**Processing Path**:
Oban Worker → Model Router → Claude/Voyage API → Postgres Update

**Digest Path**:
Cron Trigger → Digest Generator → Resend API → Webhook Tracking

**Real-time Updates**:
LiveView for dashboard (Phoenix PubSub)
Extension polling for sync status

## 10. Payment Implementation

**Stripe Integration**:
- Checkout Session for trial start
- Customer Portal for management
- Webhook handling for subscription events
- Metered billing not needed (flat rate)

**Plan States**:
- `trial` → 14 days full access
- `free` → capture-only post-trial
- `pro` → full individual access
- `team` → per-seat team access

**Webhooks to Handle**:
- `checkout.session.completed`
- `customer.subscription.updated`
- `customer.subscription.deleted`
- `invoice.payment_failed`

## 11. Analytics Strategy

**Key Events**:
- `capture_created` - with content_type, source (extension/share sheet)
- `digest_sent` - with item_count, categories
- `digest_opened` - email tracking pixel
- `digest_link_clicked` - redirect tracking
- `trial_started`, `trial_converted`, `churned`

**Metrics Calculation**:
- Unread Ratio: captures processed / captures clicked-through
- Time Saved: sum of estimated reading times
- Digest Open Rate: opens / sends

**Tool**: PostHog or custom (Postgres-backed for MVP)

## 12. Testing Strategy

**Unit Tests**:
- Duplicate detection logic
- Rate limiting behavior
- Model routing logic
- Digest grouping algorithm

**Integration Tests**:
- Capture → Processing → Digest flow
- Stripe webhook handling
- Email delivery

**E2E Tests** (Playwright):
- Onboarding flow
- Extension capture flow
- Dashboard interactions
- Billing upgrade/downgrade

**Challenges**:
- Mocking AI APIs for deterministic tests
- Timezone-dependent digest scheduling tests
- Extension testing in isolated browser context

</specification_planning>

---

# Unread Technical Specification

## 1. System Overview

### 1.1 Core Purpose and Value Proposition

**Unread** is an AI-powered content processing service that eliminates the "infinite list trap" of traditional read-later apps. Instead of accumulating a backlog of unread articles, Unread:

1. **Captures** content via browser extension or mobile share sheet
2. **Processes** overnight using Claude AI for summarization
3. **Delivers** a synthesized daily briefing email at 6:00 AM local time

**Core Thesis**: The product is the digest, not the database. Users should never feel guilty about unread content because Unread reads it for them.

### 1.2 Key Workflows

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           PRIMARY USER WORKFLOWS                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  WORKFLOW 1: CAPTURE                                                        │
│  ─────────────────────                                                      │
│  User sees interesting article → ⌘+Shift+S (or share sheet)                │
│  → Instant "Saved!" confirmation → Content queued for processing            │
│                                                                             │
│  WORKFLOW 2: MORNING DIGEST                                                 │
│  ─────────────────────────────                                              │
│  6:00 AM → Email arrives → User scans 6-10 AI summaries                    │
│  → Clicks through on 1-2 interesting items → Day complete                   │
│                                                                             │
│  WORKFLOW 3: ARCHIVE/SEARCH (Optional)                                      │
│  ────────────────────────────────────────                                   │
│  User needs past article → Dashboard search → Semantic retrieval            │
│  → View summary or original → Archive when done                             │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 1.3 System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              CAPTURE CLIENTS                                 │
├──────────────────┬──────────────────┬──────────────────┬────────────────────┤
│  Chrome Extension│  Safari Extension│  iOS Share Sheet │  Web Clipper       │
│  (Manifest V3)   │  (Safari Web Ext)│  (React Native)  │  (Bookmarklet)     │
└────────┬─────────┴────────┬─────────┴────────┬─────────┴──────────┬─────────┘
         │                  │                  │                    │
         └──────────────────┴────────┬─────────┴────────────────────┘
                                     │
                                     ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         EDGE LAYER (Fly.io Global)                          │
│                           api.tryunread.com                                 │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────────────────┐ │
│  │  Phoenix Router │  │  Rate Limiter   │  │  Authentication (JWT/Session)│ │
│  │  (Plug Pipeline)│  │  (Hammer+Redis) │  │  (Guardian/Pow)             │ │
│  └────────┬────────┘  └────────┬────────┘  └──────────────┬──────────────┘ │
│           │                    │                          │                 │
│           └────────────────────┴────────────┬─────────────┘                 │
│                                             │                               │
│                                             ▼                               │
│  ┌──────────────────────────────────────────────────────────────────────┐  │
│  │                         Oban Job Queue                                │  │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                │  │
│  │  │ ProcessCapture│  │GenerateDigest│  │ SendEmail    │                │  │
│  │  │    Worker    │  │    Worker    │  │   Worker     │                │  │
│  │  └──────────────┘  └──────────────┘  └──────────────┘                │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
                                     │
                    ┌────────────────┼────────────────┐
                    │                │                │
                    ▼                ▼                ▼
┌───────────────────────┐ ┌──────────────────┐ ┌──────────────────────────────┐
│  PostgreSQL Primary   │ │     Redis        │ │     External Services        │
│  (Fly.io fra/iad)     │ │  (Rate Limits)   │ │                              │
├───────────────────────┤ ├──────────────────┤ │  ┌────────────────────────┐  │
│  • Users              │ │  • Token Buckets │ │  │  Anthropic Claude API  │  │
│  • Captures           │ │  • Session Cache │ │  │  (Summarization)       │  │
│  • Digests            │ │  • Pub/Sub       │ │  └────────────────────────┘  │
│  • Embeddings         │ └──────────────────┘ │  ┌────────────────────────┐  │
│    (pgvector)         │                      │  │  Voyage AI API         │  │
│                       │  Read Replicas:      │  │  (Embeddings)          │  │
│                       │  • US-West (sjc)     │  └────────────────────────┘  │
│                       │  • EU-West (lhr)     │  ┌────────────────────────┐  │
│                       │  • APAC (nrt)        │  │  Resend                │  │
└───────────────────────┘                      │  │  (Email Delivery)      │  │
                                               │  └────────────────────────┘  │
                                               │  ┌────────────────────────┐  │
                                               │  │  Stripe                │  │
                                               │  │  (Billing)             │  │
                                               │  └────────────────────────┘  │
                                               └──────────────────────────────┘
```

---

## 2. Project Structure

### 2.1 Monorepo Organization

```
unread/
├── .github/
│   ├── workflows/
│   │   ├── ci.yml                    # Test, lint, typecheck
│   │   ├── deploy-api.yml            # Fly.io deployment
│   │   ├── deploy-extension.yml      # Chrome Web Store publish
│   │   └── release.yml               # Version tagging
│   └── CODEOWNERS
│
├── apps/
│   ├── api/                          # Elixir/Phoenix Backend
│   │   ├── config/
│   │   │   ├── config.exs
│   │   │   ├── dev.exs
│   │   │   ├── prod.exs
│   │   │   ├── runtime.exs           # Runtime config from env vars
│   │   │   └── test.exs
│   │   ├── lib/
│   │   │   ├── unread/
│   │   │   │   ├── accounts/         # User management context
│   │   │   │   │   ├── user.ex
│   │   │   │   │   ├── team.ex
│   │   │   │   │   ├── team_membership.ex
│   │   │   │   │   └── accounts.ex   # Context module
│   │   │   │   ├── captures/         # Content capture context
│   │   │   │   │   ├── capture.ex
│   │   │   │   │   ├── tag.ex
│   │   │   │   │   ├── duplicate_detector.ex
│   │   │   │   │   └── captures.ex
│   │   │   │   ├── processing/       # AI processing context
│   │   │   │   │   ├── summarizer.ex
│   │   │   │   │   ├── embedder.ex
│   │   │   │   │   ├── model_router.ex
│   │   │   │   │   ├── confidence_scorer.ex
│   │   │   │   │   └── processing.ex
│   │   │   │   ├── digests/          # Digest generation context
│   │   │   │   │   ├── digest.ex
│   │   │   │   │   ├── grouper.ex
│   │   │   │   │   ├── formatter.ex
│   │   │   │   │   └── digests.ex
│   │   │   │   ├── billing/          # Stripe integration context
│   │   │   │   │   ├── subscription.ex
│   │   │   │   │   ├── plan.ex
│   │   │   │   │   ├── stripe_client.ex
│   │   │   │   │   └── billing.ex
│   │   │   │   ├── analytics/        # Event tracking context
│   │   │   │   │   ├── event.ex
│   │   │   │   │   └── analytics.ex
│   │   │   │   ├── workers/          # Oban workers
│   │   │   │   │   ├── process_capture_worker.ex
│   │   │   │   │   ├── generate_digest_worker.ex
│   │   │   │   │   ├── send_digest_worker.ex
│   │   │   │   │   ├── cleanup_worker.ex
│   │   │   │   │   └── forgotten_gems_worker.ex
│   │   │   │   ├── mailer/
│   │   │   │   │   ├── digest_email.ex
│   │   │   │   │   └── transactional_email.ex
│   │   │   │   ├── repo.ex
│   │   │   │   └── application.ex
│   │   │   ├── unread_web/
│   │   │   │   ├── controllers/
│   │   │   │   │   ├── api/
│   │   │   │   │   │   ├── capture_controller.ex
│   │   │   │   │   │   ├── digest_controller.ex
│   │   │   │   │   │   ├── user_controller.ex
│   │   │   │   │   │   └── webhook_controller.ex
│   │   │   │   │   ├── auth_controller.ex
│   │   │   │   │   └── page_controller.ex
│   │   │   │   ├── live/
│   │   │   │   │   ├── dashboard_live.ex
│   │   │   │   │   ├── captures_live.ex
│   │   │   │   │   ├── digests_live.ex
│   │   │   │   │   ├── settings_live.ex
│   │   │   │   │   ├── onboarding_live.ex
│   │   │   │   │   └── components/
│   │   │   │   │       ├── capture_card.ex
│   │   │   │   │       ├── digest_preview.ex
│   │   │   │   │       ├── tag_input.ex
│   │   │   │   │       └── stats_card.ex
│   │   │   │   ├── plugs/
│   │   │   │   │   ├── auth_plug.ex
│   │   │   │   │   ├── rate_limit_plug.ex
│   │   │   │   │   └── plan_gate_plug.ex
│   │   │   │   ├── router.ex
│   │   │   │   ├── endpoint.ex
│   │   │   │   └── telemetry.ex
│   │   │   └── unread_web.ex
│   │   ├── priv/
│   │   │   ├── repo/
│   │   │   │   └── migrations/
│   │   │   └── static/
│   │   ├── test/
│   │   │   ├── unread/
│   │   │   ├── unread_web/
│   │   │   └── support/
│   │   ├── mix.exs
│   │   ├── mix.lock
│   │   └── fly.toml
│   │
│   └── extension/                    # Browser Extension (TypeScript)
│       ├── src/
│       │   ├── background/
│       │   │   ├── service-worker.ts
│       │   │   ├── capture-handler.ts
│       │   │   ├── auth-manager.ts
│       │   │   └── sync-queue.ts
│       │   ├── content/
│       │   │   ├── content-script.ts
│       │   │   ├── dom-extractor.ts
│       │   │   ├── reader-view.ts
│       │   │   └── element-capture.ts
│       │   ├── popup/
│       │   │   ├── Popup.tsx
│       │   │   ├── CaptureSuccess.tsx
│       │   │   ├── TagInput.tsx
│       │   │   ├── LoginPrompt.tsx
│       │   │   └── styles.css
│       │   ├── options/
│       │   │   ├── Options.tsx
│       │   │   └── styles.css
│       │   ├── lib/
│       │   │   ├── api-client.ts
│       │   │   ├── storage.ts
│       │   │   ├── rate-limiter.ts
│       │   │   └── types.ts
│       │   └── manifest.json
│       ├── public/
│       │   ├── icons/
│       │   │   ├── icon-16.png
│       │   │   ├── icon-48.png
│       │   │   └── icon-128.png
│       │   └── _locales/
│       ├── tests/
│       │   ├── unit/
│       │   └── integration/
│       ├── package.json
│       ├── tsconfig.json
│       ├── vite.config.ts
│       └── tailwind.config.js
│
├── packages/
│   ├── emails/                       # React Email Templates
│   │   ├── src/
│   │   │   ├── templates/
│   │   │   │   ├── DigestEmail.tsx
│   │   │   │   ├── WelcomeEmail.tsx
│   │   │   │   ├── TrialEndingEmail.tsx
│   │   │   │   └── ForgottenGemsEmail.tsx
│   │   │   ├── components/
│   │   │   │   ├── Header.tsx
│   │   │   │   ├── Footer.tsx
│   │   │   │   ├── DigestCard.tsx
│   │   │   │   ├── TopStoryCard.tsx
│   │   │   │   └── CategorySection.tsx
│   │   │   └── styles/
│   │   │       └── tokens.ts
│   │   ├── package.json
│   │   └── tsconfig.json
│   │
│   └── shared/                       # Shared Types & Utilities
│       ├── src/
│       │   ├── types/
│       │   │   ├── capture.ts
│       │   │   ├── digest.ts
│       │   │   ├── user.ts
│       │   │   └── api.ts
│       │   ├── utils/
│       │   │   ├── url-canonicalizer.ts
│       │   │   ├── content-hasher.ts
│       │   │   └── time-estimator.ts
│       │   └── index.ts
│       ├── package.json
│       └── tsconfig.json
│
├── mobile/                           # React Native Share Extension
│   ├── ios/
│   │   ├── UnreadShareExtension/
│   │   │   ├── ShareViewController.swift
│   │   │   └── Info.plist
│   │   └── Unread/
│   ├── src/
│   │   ├── ShareExtension.tsx
│   │   ├── components/
│   │   └── lib/
│   ├── package.json
│   └── app.json
│
├── docs/
│   ├── api/
│   │   └── openapi.yaml
│   ├── architecture/
│   │   └── decisions/
│   └── runbooks/
│
├── scripts/
│   ├── setup.sh
│   ├── seed-dev.exs
│   └── generate-synthetic-digest.exs
│
├── docker-compose.yml                # Local dev (Postgres, Redis)
├── .envrc.example
├── .tool-versions                    # asdf versions
└── README.md
```

### 2.2 Key Configuration Files

**`apps/api/config/runtime.exs`** (Environment Configuration):
```elixir
import Config

if config_env() == :prod do
  config :unread, Unread.Repo,
    url: System.get_env("DATABASE_URL"),
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    ssl: true,
    ssl_opts: [verify: :verify_none]

  config :unread, UnreadWeb.Endpoint,
    url: [host: System.get_env("PHX_HOST"), port: 443, scheme: "https"],
    secret_key_base: System.fetch_env!("SECRET_KEY_BASE")

  config :unread, :anthropic,
    api_key: System.fetch_env!("ANTHROPIC_API_KEY"),
    sonnet_model: "claude-sonnet-4-5-20250929",
    opus_model: "claude-opus-4-5-20251101"

  config :unread, :voyage,
    api_key: System.fetch_env!("VOYAGE_API_KEY"),
    model: "voyage-3.5-lite"

  config :unread, :stripe,
    api_key: System.fetch_env!("STRIPE_SECRET_KEY"),
    webhook_secret: System.fetch_env!("STRIPE_WEBHOOK_SECRET")

  config :unread, Unread.Mailer,
    adapter: Resend.Swoosh.Adapter,
    api_key: System.fetch_env!("RESEND_API_KEY")
end
```

**`apps/extension/src/manifest.json`**:
```json
{
  "manifest_version": 3,
  "name": "Unread",
  "version": "1.0.0",
  "description": "Save articles. We'll read them for you.",
  "permissions": ["activeTab", "storage"],
  "host_permissions": [],
  "action": {
    "default_popup": "popup.html",
    "default_icon": {
      "16": "icons/icon-16.png",
      "48": "icons/icon-48.png",
      "128": "icons/icon-128.png"
    }
  },
  "background": {
    "service_worker": "background/service-worker.js",
    "type": "module"
  },
  "content_scripts": [
    {
      "matches": ["<all_urls>"],
      "js": ["content/content-script.js"],
      "run_at": "document_idle"
    }
  ],
  "commands": {
    "capture": {
      "suggested_key": {
        "default": "Ctrl+Shift+S",
        "mac": "Command+Shift+S"
      },
      "description": "Capture current page"
    }
  },
  "icons": {
    "16": "icons/icon-16.png",
    "48": "icons/icon-48.png",
    "128": "icons/icon-128.png"
  }
}
```

---

## 3. Feature Specification

### 3.1 Content Capture

#### User Story
As a knowledge worker, I want to save any web content with a single hotkey so that I can capture interesting articles without interrupting my workflow.

#### Implementation Steps

**Step 1: Hotkey Detection (Extension)**
```typescript
// apps/extension/src/background/service-worker.ts

chrome.commands.onCommand.addListener(async (command) => {
  if (command === 'capture') {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    if (!tab?.id || !tab.url) return;
    
    // Inject content script if needed and request DOM
    const response = await chrome.tabs.sendMessage(tab.id, { type: 'EXTRACT_CONTENT' });
    
    await handleCapture({
      url: tab.url,
      title: tab.title || '',
      content: response.content,
      contentType: response.contentType,
      favicon: tab.favIconUrl,
    });
  }
});
```

**Step 2: DOM Extraction (Content Script)**
```typescript
// apps/extension/src/content/dom-extractor.ts

export interface ExtractedContent {
  content: string;
  contentType: 'article' | 'code' | 'thread' | 'image' | 'unknown';
  metadata: {
    author?: string;
    publishedAt?: string;
    estimatedReadTime?: number;
  };
}

export function extractContent(): ExtractedContent {
  // Priority 1: Try Readability.js for article extraction
  const readabilityResult = tryReadability(document.cloneNode(true) as Document);
  if (readabilityResult) {
    return {
      content: readabilityResult.textContent,
      contentType: 'article',
      metadata: {
        author: readabilityResult.byline,
        estimatedReadTime: Math.ceil(readabilityResult.textContent.split(/\s+/).length / 200),
      },
    };
  }

  // Priority 2: Detect code content (GitHub, Gist, etc.)
  if (isCodePage()) {
    return extractCodeContent();
  }

  // Priority 3: Detect thread content (Twitter, Reddit, HN)
  if (isThreadPage()) {
    return extractThreadContent();
  }

  // Fallback: Raw text extraction
  return {
    content: document.body.innerText.slice(0, 50000),
    contentType: 'unknown',
    metadata: {},
  };
}

function isCodePage(): boolean {
  const codeIndicators = [
    'github.com',
    'gist.github.com',
    'gitlab.com',
    'stackoverflow.com',
  ];
  return codeIndicators.some(domain => window.location.hostname.includes(domain));
}
```

**Step 3: API Submission**
```typescript
// apps/extension/src/lib/api-client.ts

export interface CaptureRequest {
  url: string;
  title: string;
  content?: string;
  contentType: string;
  tags?: string[];
  urgent?: boolean;
}

export interface CaptureResponse {
  id: string;
  status: 'queued' | 'processing' | 'duplicate';
  message: string;
  duplicate?: {
    originalId: string;
    savedAt: string;
  };
}

export async function submitCapture(capture: CaptureRequest): Promise<CaptureResponse> {
  const token = await getAuthToken();
  if (!token) {
    throw new AuthRequiredError();
  }

  // Optimistically store locally first
  await localQueue.add({ ...capture, syncStatus: 'pending' });

  try {
    const response = await fetch(`${API_BASE}/api/v1/captures`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`,
      },
      body: JSON.stringify(capture),
    });

    if (!response.ok) {
      if (response.status === 429) {
        // Rate limited - keep in local queue
        return { id: 'queued', status: 'queued', message: 'Queued for processing' };
      }
      throw new ApiError(response.status, await response.text());
    }

    const result: CaptureResponse = await response.json();
    await localQueue.markSynced(capture.url);
    return result;
  } catch (error) {
    // Network error - will retry via background sync
    console.error('Capture submission failed, queued locally:', error);
    return { id: 'local', status: 'queued', message: 'Saved offline, will sync later' };
  }
}
```

**Step 4: Server-Side Capture Handler**
```elixir
# apps/api/lib/unread_web/controllers/api/capture_controller.ex

defmodule UnreadWeb.API.CaptureController do
  use UnreadWeb, :controller
  
  alias Unread.Captures
  alias Unread.Captures.DuplicateDetector

  action_fallback UnreadWeb.FallbackController

  def create(conn, params) do
    user = conn.assigns.current_user
    
    with {:ok, canonical_url} <- canonicalize_url(params["url"]),
         {:ok, duplicate_result} <- DuplicateDetector.check(user.id, canonical_url, params["content"]),
         {:ok, capture} <- handle_capture(user, params, canonical_url, duplicate_result) do
      
      case duplicate_result.type do
        :new ->
          conn
          |> put_status(:created)
          |> json(%{
            id: capture.id,
            status: "queued",
            message: "We'll read this tonight.",
            estimated_processing: "2 minutes"
          })
        
        :url_match ->
          conn
          |> put_status(:ok)
          |> json(%{
            id: capture.id,
            status: "resurfaced",
            message: "You saved this in #{format_month(duplicate_result.original.inserted_at)}. Moved to top of queue.",
            duplicate: %{
              original_id: duplicate_result.original.id,
              saved_at: duplicate_result.original.inserted_at
            }
          })
        
        :content_match ->
          conn
          |> put_status(:ok)
          |> json(%{
            id: capture.id,
            status: "similar",
            message: "This looks similar to something you saved. We'll link them.",
            duplicate: %{
              original_id: duplicate_result.original.id,
              saved_at: duplicate_result.original.inserted_at
            }
          })
      end
    end
  end

  defp handle_capture(user, params, canonical_url, %{type: :new}) do
    Captures.create_capture(user, %{
      url: params["url"],
      canonical_url: canonical_url,
      title: params["title"],
      content: params["content"],
      content_type: params["content_type"] || "article",
      tags: params["tags"] || [],
      urgent: params["urgent"] || false
    })
  end

  defp handle_capture(_user, _params, _canonical_url, %{type: type, original: original}) 
    when type in [:url_match, :content_match] do
    # Resurface the original capture
    Captures.resurface_capture(original)
  end
end
```

#### Error Handling & Edge Cases

| Scenario | Handling |
|----------|----------|
| Network offline | Store in IndexedDB, sync via Background Sync API |
| Rate limited (429) | Queue locally, show "Processing later" toast |
| Auth token expired | Redirect to popup login, retry after re-auth |
| DOM extraction fails | Fall back to URL-only capture |
| Paywall detected | Use client DOM (user can see), not server fetch |
| Duplicate URL | "Resurfaced" flow, move to top of queue |
| Content too large (>100KB) | Truncate to first 50,000 chars with warning |

---

### 3.2 AI Processing Pipeline

#### User Story
As a user, I want my captured articles to be automatically summarized overnight so that I receive a digest of synthesized insights without reading the originals.

#### Implementation Steps

**Step 1: Job Scheduling**
```elixir
# apps/api/lib/unread/workers/process_capture_worker.ex

defmodule Unread.Workers.ProcessCaptureWorker do
  use Oban.Worker,
    queue: :processing,
    max_attempts: 3,
    priority: 2

  alias Unread.Processing
  alias Unread.Processing.ModelRouter

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"capture_id" => capture_id}}) do
    capture = Unread.Captures.get_capture!(capture_id)
    
    # Skip if already processed
    if capture.processed_at do
      :ok
    else
      process_capture(capture)
    end
  end

  defp process_capture(capture) do
    with {:ok, model} <- ModelRouter.select_model(capture),
         {:ok, summary_result} <- Processing.summarize(capture, model),
         {:ok, embedding} <- Processing.generate_embedding(capture) do
      
      Unread.Captures.update_capture(capture, %{
        summary: summary_result.summary,
        summary_model: model,
        summary_confidence: summary_result.confidence,
        embedding: embedding,
        processed_at: DateTime.utc_now()
      })
    else
      {:error, :low_confidence, quotes} ->
        # Fallback to extractive quotes
        Unread.Captures.update_capture(capture, %{
          summary: nil,
          key_quotes: quotes,
          summary_confidence: 0.0,
          processed_at: DateTime.utc_now()
        })
      
      {:error, reason} ->
        # Will retry via Oban
        {:error, reason}
    end
  end
end
```

**Step 2: Model Routing Logic**
```elixir
# apps/api/lib/unread/processing/model_router.ex

defmodule Unread.Processing.ModelRouter do
  @sonnet "claude-sonnet-4-5-20250929"
  @opus "claude-opus-4-5-20251101"

  @doc """
  Select the appropriate model based on content characteristics.
  
  Uses Opus for:
  - Multi-document synthesis (>5 captures in batch)
  - Code-heavy content
  - Long-form content (>5000 words)
  
  Uses Sonnet for everything else (cost optimization).
  """
  def select_model(capture) when is_struct(capture) do
    select_model([capture])
  end

  def select_model(captures) when is_list(captures) do
    cond do
      # Multi-document synthesis
      length(captures) > 5 ->
        {:ok, @opus}
      
      # Code content requires better reasoning
      Enum.any?(captures, &(&1.content_type == "code")) ->
        {:ok, @opus}
      
      # Long-form content
      Enum.any?(captures, &(word_count(&1.content) > 5000)) ->
        {:ok, @opus}
      
      # Default to Sonnet
      true ->
        {:ok, @sonnet}
    end
  end

  defp word_count(nil), do: 0
  defp word_count(content), do: content |> String.split() |> length()
end
```

**Step 3: Summarization with Confidence Scoring**
```elixir
# apps/api/lib/unread/processing/summarizer.ex

defmodule Unread.Processing.Summarizer do
  alias Unread.Processing.AnthropicClient
  
  @confidence_threshold 0.7

  @system_prompt """
  You are a content summarizer for busy knowledge workers. Your summaries should:
  
  1. Use Smart Brevity (Axios style): sentences of 8-14 words maximum
  2. Lead with the most important insight
  3. Include a "Why it matters" section for significant content
  4. Preserve technical accuracy, especially for code/API references
  5. Never hallucinate - if uncertain, say so
  
  Format your response as JSON:
  {
    "summary": "Main summary (2-3 sentences)",
    "why_it_matters": "One sentence on significance (optional)",
    "key_points": ["Point 1", "Point 2", "Point 3"],
    "category_suggestion": "Suggested thematic category"
  }
  """

  def summarize(capture, model) do
    prompt = build_prompt(capture)
    
    case AnthropicClient.complete(model, @system_prompt, prompt, log_probs: true) do
      {:ok, %{content: content, log_probs: log_probs}} ->
        confidence = calculate_confidence(log_probs)
        
        if confidence >= @confidence_threshold do
          {:ok, %{
            summary: parse_summary(content),
            confidence: confidence,
            category: parse_category(content)
          }}
        else
          # Fall back to extractive quotes
          quotes = extract_key_quotes(capture.content)
          {:error, :low_confidence, quotes}
        end
      
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp build_prompt(capture) do
    """
    Summarize the following #{capture.content_type}:
    
    Title: #{capture.title}
    URL: #{capture.url}
    
    Content:
    #{truncate_content(capture.content, 15000)}
    """
  end

  defp calculate_confidence(log_probs) do
    # Average log probability across tokens
    # Higher = more confident
    avg_log_prob = Enum.sum(log_probs) / length(log_probs)
    # Convert to 0-1 scale (log probs are negative)
    :math.exp(avg_log_prob)
  end

  defp extract_key_quotes(content) do
    # Extract 3-5 notable sentences using simple heuristics
    content
    |> String.split(~r/[.!?]/)
    |> Enum.map(&String.trim/1)
    |> Enum.filter(&(String.length(&1) > 50 and String.length(&1) < 200))
    |> Enum.take(5)
  end
end
```

**Step 4: Embedding Generation**
```elixir
# apps/api/lib/unread/processing/embedder.ex

defmodule Unread.Processing.Embedder do
  alias Unread.Processing.VoyageClient

  @model "voyage-3.5-lite"
  @dimensions 1024

  def generate_embedding(capture) do
    text = build_embedding_text(capture)
    
    case VoyageClient.embed(@model, text) do
      {:ok, embedding} when length(embedding) == @dimensions ->
        {:ok, embedding}
      
      {:ok, embedding} ->
        # Truncate if needed (Matryoshka support)
        {:ok, Enum.take(embedding, @dimensions)}
      
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp build_embedding_text(capture) do
    # Combine title + summary + key content for embedding
    [
      capture.title,
      capture.summary,
      truncate_content(capture.content, 8000)
    ]
    |> Enum.filter(& &1)
    |> Enum.join("\n\n")
  end
end
```

#### Error Handling & Edge Cases

| Scenario | Handling |
|----------|----------|
| API timeout | Retry with exponential backoff (1s, 2s, 4s), max 3 attempts |
| Rate limit (429) | Re-queue with 60s delay, respect `Retry-After` header |
| Low confidence (<0.7) | Fall back to "Key Quotes" extraction, set badge |
| Empty content | Skip summarization, mark as "URL only" |
| API error (5xx) | Retry via Oban, alert if persistent |
| Token limit exceeded | Chunk content, summarize in parts, synthesize |

---

### 3.3 Digest Generation & Delivery

#### User Story
As a user, I want to receive a personalized email digest at 6:00 AM local time containing AI-synthesized summaries of my captured content, organized by theme.

#### Implementation Steps

**Step 1: Timezone-Aware Scheduling**
```elixir
# apps/api/lib/unread/workers/generate_digest_worker.ex

defmodule Unread.Workers.GenerateDigestWorker do
  use Oban.Worker,
    queue: :digests,
    max_attempts: 3

  alias Unread.Digests
  alias Unread.Accounts

  @doc """
  Scheduled via Oban Cron to run at 5:30 AM for each timezone bucket.
  We batch timezones into 15-minute buckets to reduce job sprawl.
  """
  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"timezone_bucket" => bucket}}) do
    # Get all users in this timezone bucket
    users = Accounts.list_users_by_timezone_bucket(bucket)
    
    Enum.each(users, fn user ->
      # Check if user has unprocessed captures
      captures = Unread.Captures.list_undigested_captures(user.id)
      
      if length(captures) > 0 do
        generate_and_queue_digest(user, captures)
      end
    end)
    
    :ok
  end

  defp generate_and_queue_digest(user, captures) do
    with {:ok, grouped_captures} <- Digests.Grouper.group_by_theme(captures),
         {:ok, digest} <- Digests.create_digest(user, grouped_captures) do
      
      # Queue email sending for 6:00 AM local
      send_at = calculate_send_time(user.timezone)
      
      %{digest_id: digest.id}
      |> Unread.Workers.SendDigestWorker.new(scheduled_at: send_at)
      |> Oban.insert()
    end
  end

  defp calculate_send_time(timezone) do
    now = DateTime.utc_now()
    local_now = DateTime.shift_zone!(now, timezone)
    
    # Target 6:00 AM local
    target_local = %{local_now | hour: 6, minute: 0, second: 0}
    
    # If it's already past 6 AM, target tomorrow
    target_local = if DateTime.compare(target_local, local_now) == :lt do
      DateTime.add(target_local, 1, :day)
    else
      target_local
    end
    
    DateTime.shift_zone!(target_local, "Etc/UTC")
  end
end
```

**Step 2: Thematic Grouping**
```elixir
# apps/api/lib/unread/digests/grouper.ex

defmodule Unread.Digests.Grouper do
  alias Unread.Processing.AnthropicClient

  @system_prompt """
  You are organizing content for a daily digest email. Group the following articles 
  into 2-5 thematic categories. Each category should have a clear, concise name 
  (e.g., "React Ecosystem", "Security Updates", "AI/ML").
  
  Also identify the single most significant article to feature as the "Top Story".
  
  Return JSON:
  {
    "top_story_id": "capture_id_here",
    "top_story_reason": "Why this matters most",
    "groups": [
      {
        "name": "Category Name",
        "capture_ids": ["id1", "id2"]
      }
    ]
  }
  """

  def group_by_theme(captures) when length(captures) <= 2 do
    # Too few to group meaningfully
    {:ok, %{
      top_story: List.first(captures),
      groups: [%{name: "Today's Reads", captures: captures}]
    }}
  end

  def group_by_theme(captures) do
    # Build prompt with capture metadata
    prompt = captures
    |> Enum.map(fn c -> 
      "ID: #{c.id}\nTitle: #{c.title}\nSummary: #{c.summary}\nType: #{c.content_type}"
    end)
    |> Enum.join("\n\n---\n\n")

    case AnthropicClient.complete("claude-sonnet-4-5-20250929", @system_prompt, prompt) do
      {:ok, %{content: content}} ->
        parse_grouping(content, captures)
      
      {:error, _reason} ->
        # Fallback: simple content-type grouping
        fallback_grouping(captures)
    end
  end

  defp fallback_grouping(captures) do
    groups = captures
    |> Enum.group_by(& &1.content_type)
    |> Enum.map(fn {type, caps} -> 
      %{name: humanize_type(type), captures: caps}
    end)

    {:ok, %{
      top_story: List.first(captures),
      groups: groups
    }}
  end

  defp humanize_type("code"), do: "Code & Development"
  defp humanize_type("thread"), do: "Discussions"
  defp humanize_type("article"), do: "Articles"
  defp humanize_type(_), do: "Other"
end
```

**Step 3: Email Rendering (React Email)**
```tsx
// packages/emails/src/templates/DigestEmail.tsx

import {
  Body,
  Container,
  Head,
  Heading,
  Hr,
  Html,
  Img,
  Link,
  Preview,
  Section,
  Text,
} from '@react-email/components';
import { TopStoryCard } from '../components/TopStoryCard';
import { CategorySection } from '../components/CategorySection';
import { Footer } from '../components/Footer';

interface DigestEmailProps {
  userName: string;
  date: string;
  topStory: {
    id: string;
    title: string;
    summary: string;
    whyItMatters: string;
    sourceUrl: string;
    readingTimeSaved: number;
  };
  groups: Array<{
    name: string;
    items: Array<{
      id: string;
      title: string;
      summary: string;
      sourceUrl: string;
      confidence: number;
    }>;
  }>;
  stats: {
    totalItems: number;
    timeSavedMinutes: number;
  };
  trackingPixelUrl: string;
  dashboardUrl: string;
  preferencesUrl: string;
  unsubscribeUrl: string;
}

export function DigestEmail({
  userName,
  date,
  topStory,
  groups,
  stats,
  trackingPixelUrl,
  dashboardUrl,
  preferencesUrl,
  unsubscribeUrl,
}: DigestEmailProps) {
  const previewText = `${stats.totalItems} articles processed. 0 read by you.`;

  return (
    <Html>
      <Head />
      <Preview>{previewText}</Preview>
      <Body style={styles.body}>
        <Container style={styles.container}>
          {/* Header */}
          <Section style={styles.header}>
            <Img
              src="https://tryunread.com/logo.png"
              width="120"
              height="32"
              alt="Unread"
            />
            <Text style={styles.date}>{date}</Text>
          </Section>

          {/* Greeting */}
          <Section style={styles.greeting}>
            <Heading style={styles.h1}>
              ☀️ Good morning{userName ? `, ${userName}` : ''}.
            </Heading>
            <Text style={styles.subheading}>
              Here's what you didn't read yesterday.
            </Text>
          </Section>

          <Hr style={styles.divider} />

          {/* Top Story */}
          <Section>
            <Text style={styles.sectionLabel}>★ TOP STORY</Text>
            <TopStoryCard
              title={topStory.title}
              summary={topStory.summary}
              whyItMatters={topStory.whyItMatters}
              sourceUrl={topStory.sourceUrl}
              readingTimeSaved={topStory.readingTimeSaved}
              archiveUrl={`${dashboardUrl}/archive/${topStory.id}`}
            />
          </Section>

          <Hr style={styles.divider} />

          {/* Category Groups */}
          {groups.map((group, index) => (
            <CategorySection
              key={index}
              name={group.name}
              items={group.items}
              dashboardUrl={dashboardUrl}
            />
          ))}

          <Hr style={styles.divider} />

          {/* Stats Footer */}
          <Section style={styles.stats}>
            <Text style={styles.statsText}>
              {stats.totalItems} articles processed • 0 read by you • 
              You saved {stats.timeSavedMinutes} minutes
            </Text>
          </Section>

          <Footer
            dashboardUrl={dashboardUrl}
            preferencesUrl={preferencesUrl}
            unsubscribeUrl={unsubscribeUrl}
          />

          {/* Tracking Pixel */}
          <Img src={trackingPixelUrl} width="1" height="1" alt="" />
        </Container>
      </Body>
    </Html>
  );
}

const styles = {
  body: {
    backgroundColor: '#f6f9fc',
    fontFamily: '-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
  },
  container: {
    backgroundColor: '#ffffff',
    margin: '0 auto',
    padding: '20px 0 48px',
    maxWidth: '600px',
  },
  header: {
    padding: '20px 32px',
    display: 'flex',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  date: {
    color: '#6b7280',
    fontSize: '14px',
  },
  greeting: {
    padding: '0 32px',
  },
  h1: {
    color: '#111827',
    fontSize: '24px',
    fontWeight: '600',
    lineHeight: '1.3',
    margin: '0 0 8px',
  },
  subheading: {
    color: '#6b7280',
    fontSize: '16px',
    margin: '0',
  },
  divider: {
    borderColor: '#e5e7eb',
    margin: '24px 32px',
  },
  sectionLabel: {
    color: '#6366f1',
    fontSize: '12px',
    fontWeight: '600',
    letterSpacing: '0.5px',
    textTransform: 'uppercase' as const,
    padding: '0 32px',
    margin: '0 0 12px',
  },
  stats: {
    padding: '0 32px',
    textAlign: 'center' as const,
  },
  statsText: {
    color: '#9ca3af',
    fontSize: '13px',
  },
};

export default DigestEmail;
```

**Step 4: Email Sending with Tracking**
```elixir
# apps/api/lib/unread/workers/send_digest_worker.ex

defmodule Unread.Workers.SendDigestWorker do
  use Oban.Worker,
    queue: :emails,
    max_attempts: 5

  alias Unread.Digests
  alias Unread.Mailer
  alias Unread.Analytics

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"digest_id" => digest_id}}) do
    digest = Digests.get_digest_with_user!(digest_id)
    
    # Generate tracking URLs
    tracking_pixel_url = generate_tracking_url(digest.id, :open)
    
    # Render email HTML
    html = render_digest_email(digest, tracking_pixel_url)
    
    # Send via Resend
    case Mailer.send_digest(digest.user.email, html) do
      {:ok, %{id: message_id}} ->
        Digests.mark_sent(digest, message_id)
        Analytics.track("digest_sent", digest.user_id, %{
          digest_id: digest.id,
          item_count: length(digest.items)
        })
        :ok
      
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp generate_tracking_url(digest_id, :open) do
    token = Phoenix.Token.sign(UnreadWeb.Endpoint, "tracking", digest_id)
    "#{UnreadWeb.Endpoint.url()}/t/o/#{token}"
  end

  defp render_digest_email(digest, tracking_pixel_url) do
    # Call Node.js process to render React Email
    # (via port or HTTP to local render service)
    UnreadWeb.EmailRenderer.render("DigestEmail", %{
      userName: digest.user.name,
      date: format_date(digest.inserted_at),
      topStory: format_top_story(digest.top_story),
      groups: format_groups(digest.groups),
      stats: calculate_stats(digest),
      trackingPixelUrl: tracking_pixel_url,
      dashboardUrl: "#{UnreadWeb.Endpoint.url()}/app",
      preferencesUrl: "#{UnreadWeb.Endpoint.url()}/app/settings",
      unsubscribeUrl: generate_unsubscribe_url(digest.user)
    })
  end
end
```

#### Error Handling & Edge Cases

| Scenario | Handling |
|----------|----------|
| No captures to digest | Skip digest, optionally send "Forgotten Gems" |
| Processing incomplete | Include available items, mark others as "processing" |
| Email delivery failure | Retry 5x with backoff, alert on persistent failure |
| User timezone invalid | Default to UTC with warning |
| Grouping AI fails | Fall back to content-type grouping |
| Email bounced | Track bounce, suggest email verification |

---

### 3.4 Duplicate Detection

#### User Story
As a user, I want the system to intelligently handle duplicate saves so that I don't clutter my captures with redundant content, while being informed when I re-save something I found valuable.

#### Implementation

```elixir
# apps/api/lib/unread/captures/duplicate_detector.ex

defmodule Unread.Captures.DuplicateDetector do
  alias Unread.Repo
  alias Unread.Captures.Capture
  import Ecto.Query

  @content_similarity_threshold 0.95

  defmodule Result do
    defstruct [:type, :original]
    
    @type t :: %__MODULE__{
      type: :new | :url_match | :content_match,
      original: Capture.t() | nil
    }
  end

  @doc """
  Check if a capture is a duplicate based on:
  1. Canonical URL match (exact)
  2. Content hash similarity (near-duplicate detection)
  """
  def check(user_id, canonical_url, content) do
    # Step 1: Check URL match
    case find_by_canonical_url(user_id, canonical_url) do
      %Capture{} = original ->
        {:ok, %Result{type: :url_match, original: original}}
      
      nil ->
        # Step 2: Check content similarity
        case find_similar_content(user_id, content) do
          %Capture{} = original ->
            {:ok, %Result{type: :content_match, original: original}}
          
          nil ->
            {:ok, %Result{type: :new, original: nil}}
        end
    end
  end

  defp find_by_canonical_url(user_id, canonical_url) do
    Capture
    |> where([c], c.user_id == ^user_id)
    |> where([c], c.canonical_url == ^canonical_url)
    |> where([c], is_nil(c.archived_at))
    |> Repo.one()
  end

  defp find_similar_content(user_id, nil), do: nil
  defp find_similar_content(user_id, content) when byte_size(content) < 100, do: nil
  
  defp find_similar_content(user_id, content) do
    content_hash = compute_simhash(content)
    
    # Query for similar content hashes
    # SimHash allows for hamming distance comparison
    query = """
    SELECT c.* FROM captures c
    WHERE c.user_id = $1
      AND c.archived_at IS NULL
      AND c.content_hash IS NOT NULL
      AND bit_count(c.content_hash::bit(64) # $2::bit(64)) < 6
    ORDER BY c.inserted_at DESC
    LIMIT 1
    """
    
    case Repo.query(query, [user_id, content_hash]) do
      {:ok, %{rows: [row | _]}} ->
        Repo.load(Capture, row)
      _ ->
        nil
    end
  end

  @doc """
  Compute SimHash for near-duplicate detection.
  SimHash creates a fingerprint where similar documents have similar hashes.
  """
  def compute_simhash(content) do
    content
    |> tokenize()
    |> Enum.reduce(List.duplicate(0, 64), fn token, acc ->
      hash = :erlang.phash2(token, :math.pow(2, 64) |> round())
      bits = Integer.digits(hash, 2) |> pad_bits(64)
      
      Enum.zip(acc, bits)
      |> Enum.map(fn {a, b} -> if b == 1, do: a + 1, else: a - 1 end)
    end)
    |> Enum.map(fn v -> if v > 0, do: 1, else: 0 end)
    |> Integer.undigits(2)
    |> Integer.to_string(16)
  end

  defp tokenize(content) do
    content
    |> String.downcase()
    |> String.split(~r/\W+/)
    |> Enum.filter(&(String.length(&1) > 2))
    |> Enum.chunk_every(3, 1, :discard)  # 3-gram shingles
    |> Enum.map(&Enum.join(&1, " "))
  end

  defp pad_bits(bits, length) do
    padding = length - length(bits)
    List.duplicate(0, padding) ++ bits
  end
end
```

**URL Canonicalization**:
```elixir
# apps/api/lib/unread/captures/url_canonicalizer.ex

defmodule Unread.Captures.UrlCanonicalizer do
  @tracking_params ~w(
    utm_source utm_medium utm_campaign utm_term utm_content
    fbclid gclid msclkid dclid
    ref source_impression_id
    _ga _gl _hsenc _openstat
    mc_cid mc_eid
  )

  def canonicalize(url) do
    uri = URI.parse(url)
    
    %URI{
      scheme: normalize_scheme(uri.scheme),
      host: normalize_host(uri.host),
      path: normalize_path(uri.path),
      query: strip_tracking_params(uri.query)
    }
    |> URI.to_string()
    |> String.trim_trailing("/")
  end

  defp normalize_scheme(nil), do: "https"
  defp normalize_scheme(scheme), do: String.downcase(scheme)

  defp normalize_host(nil), do: nil
  defp normalize_host(host) do
    host
    |> String.downcase()
    |> String.replace_prefix("www.", "")
  end

  defp normalize_path(nil), do: "/"
  defp normalize_path(path), do: path

  defp strip_tracking_params(nil), do: nil
  defp strip_tracking_params(query) do
    query
    |> URI.decode_query()
    |> Map.drop(@tracking_params)
    |> case do
      empty when map_size(empty) == 0 -> nil
      params -> URI.encode_query(params)
    end
  end
end
```

---

### 3.5 Rate Limiting

#### Implementation

```elixir
# apps/api/lib/unread_web/plugs/rate_limit_plug.ex

defmodule UnreadWeb.Plugs.RateLimitPlug do
  import Plug.Conn
  alias Unread.Billing

  @bucket_size 50        # Max burst
  @daily_limit 200       # Daily sustained limit

  def init(opts), do: opts

  def call(conn, _opts) do
    user = conn.assigns[:current_user]
    
    case check_rate_limit(user) do
      {:allow, _count} ->
        conn
      
      {:deny, :burst} ->
        # Queue the request instead of rejecting
        conn
        |> put_resp_header("x-ratelimit-queued", "true")
        |> assign(:rate_limited, :queued)
      
      {:deny, :daily} ->
        conn
        |> put_status(429)
        |> put_resp_header("retry-after", "3600")
        |> json(%{error: "Daily limit reached", message: "You've saved a lot today! Items will process overnight."})
        |> halt()
    end
  end

  defp check_rate_limit(user) do
    plan_multiplier = get_plan_multiplier(user.plan)
    user_bucket = @bucket_size * plan_multiplier
    user_daily = @daily_limit * plan_multiplier
    
    burst_key = "capture:burst:#{user.id}"
    daily_key = "capture:daily:#{user.id}"
    
    with {:allow, _} <- Hammer.check_rate(burst_key, :timer.minutes(1), user_bucket),
         {:allow, _} <- Hammer.check_rate(daily_key, :timer.hours(24), user_daily) do
      {:allow, :ok}
    else
      {:deny, _} -> {:deny, :burst}
    end
  end

  defp get_plan_multiplier("pro"), do: 2
  defp get_plan_multiplier("team"), do: 3
  defp get_plan_multiplier(_), do: 1
end
```

---

## 4. Database Schema

### 4.1 Tables

#### Users Table
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  email_verified_at TIMESTAMP,
  password_hash TEXT,
  name TEXT,
  
  -- Preferences
  digest_time TIME DEFAULT '06:00',
  timezone TEXT DEFAULT 'UTC',
  digest_enabled BOOLEAN DEFAULT true,
  weekend_digest BOOLEAN DEFAULT false,  -- "Deep Dive" Saturday digest
  
  -- Billing
  plan TEXT DEFAULT 'trial' CHECK (plan IN ('trial', 'free', 'pro', 'team')),
  trial_ends_at TIMESTAMP,
  stripe_customer_id TEXT UNIQUE,
  
  -- OAuth
  google_id TEXT UNIQUE,
  
  -- Metadata
  onboarding_completed_at TIMESTAMP,
  last_capture_at TIMESTAMP,
  last_digest_opened_at TIMESTAMP,
  
  -- Timestamps
  inserted_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_stripe_customer ON users(stripe_customer_id);
CREATE INDEX idx_users_timezone ON users(timezone);
CREATE INDEX idx_users_plan ON users(plan);
```

#### Captures Table
```sql
CREATE TABLE captures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Content
  url TEXT NOT NULL,
  canonical_url TEXT NOT NULL,
  title TEXT,
  content TEXT,
  content_hash TEXT,  -- SimHash for duplicate detection
  content_type TEXT DEFAULT 'article' CHECK (content_type IN ('article', 'code', 'thread', 'image', 'unknown')),
  favicon_url TEXT,
  
  -- AI Processing
  summary TEXT,
  summary_model TEXT,
  summary_confidence FLOAT,
  key_quotes TEXT[],  -- Fallback for low-confidence summaries
  category TEXT,  -- AI-suggested category
  
  -- Vector embedding for search
  embedding vector(1024),
  
  -- Metadata
  word_count INTEGER,
  estimated_read_time INTEGER,  -- in minutes
  urgent BOOLEAN DEFAULT false,
  
  -- State
  processed_at TIMESTAMP,
  digested_at TIMESTAMP,  -- When included in a digest
  archived_at TIMESTAMP,
  resurfaced_at TIMESTAMP,  -- When re-saved
  
  -- Timestamps
  inserted_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_captures_user_created ON captures(user_id, inserted_at DESC);
CREATE INDEX idx_captures_canonical_url ON captures(canonical_url);
CREATE INDEX idx_captures_user_unprocessed ON captures(user_id) WHERE processed_at IS NULL;
CREATE INDEX idx_captures_user_undigested ON captures(user_id) WHERE digested_at IS NULL AND processed_at IS NOT NULL;
CREATE INDEX idx_captures_embedding ON captures USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);
CREATE INDEX idx_captures_content_hash ON captures(content_hash) WHERE content_hash IS NOT NULL;
```

#### Tags Table
```sql
CREATE TABLE tags (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  team_id UUID REFERENCES teams(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  color TEXT,
  
  -- Either user_id or team_id must be set
  CONSTRAINT tags_owner_check CHECK (
    (user_id IS NOT NULL AND team_id IS NULL) OR
    (user_id IS NULL AND team_id IS NOT NULL)
  ),
  
  inserted_at TIMESTAMP DEFAULT NOW(),
  
  UNIQUE(user_id, name),
  UNIQUE(team_id, name)
);

CREATE TABLE captures_tags (
  capture_id UUID REFERENCES captures(id) ON DELETE CASCADE,
  tag_id UUID REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (capture_id, tag_id)
);

CREATE INDEX idx_captures_tags_tag ON captures_tags(tag_id);
```

#### Digests Table
```sql
CREATE TABLE digests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Content (denormalized for email rendering)
  top_story_id UUID REFERENCES captures(id),
  groups JSONB NOT NULL,  -- Array of {name, capture_ids}
  item_count INTEGER NOT NULL,
  
  -- Delivery
  scheduled_for TIMESTAMP NOT NULL,
  sent_at TIMESTAMP,
  resend_message_id TEXT,
  
  -- Tracking
  opened_at TIMESTAMP,
  clicked_capture_ids UUID[],
  
  -- Stats
  time_saved_minutes INTEGER,
  
  inserted_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_digests_user_sent ON digests(user_id, sent_at DESC);
CREATE INDEX idx_digests_scheduled ON digests(scheduled_for) WHERE sent_at IS NULL;
```

#### Teams Table (Phase 3)
```sql
CREATE TABLE teams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  
  -- Billing
  stripe_customer_id TEXT UNIQUE,
  stripe_subscription_id TEXT UNIQUE,
  seat_count INTEGER DEFAULT 0,
  
  inserted_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE team_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id UUID NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role TEXT DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  
  inserted_at TIMESTAMP DEFAULT NOW(),
  
  UNIQUE(team_id, user_id)
);

CREATE INDEX idx_team_memberships_user ON team_memberships(user_id);
CREATE INDEX idx_team_memberships_team ON team_memberships(team_id);
```

#### Subscriptions Table
```sql
CREATE TABLE subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  team_id UUID REFERENCES teams(id) ON DELETE CASCADE,
  
  -- Stripe
  stripe_subscription_id TEXT UNIQUE NOT NULL,
  stripe_price_id TEXT NOT NULL,
  stripe_status TEXT NOT NULL,
  
  -- Periods
  current_period_start TIMESTAMP NOT NULL,
  current_period_end TIMESTAMP NOT NULL,
  cancel_at_period_end BOOLEAN DEFAULT false,
  canceled_at TIMESTAMP,
  
  -- Either user_id or team_id
  CONSTRAINT subscriptions_owner_check CHECK (
    (user_id IS NOT NULL AND team_id IS NULL) OR
    (user_id IS NULL AND team_id IS NOT NULL)
  ),
  
  inserted_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_subscriptions_stripe ON subscriptions(stripe_subscription_id);
CREATE INDEX idx_subscriptions_user ON subscriptions(user_id);
CREATE INDEX idx_subscriptions_team ON subscriptions(team_id);
```

#### Analytics Events Table
```sql
CREATE TABLE analytics_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  
  event_name TEXT NOT NULL,
  properties JSONB DEFAULT '{}',
  
  -- Context
  session_id TEXT,
  device_type TEXT,
  source TEXT,  -- extension, share_sheet, web
  
  inserted_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_analytics_events_user ON analytics_events(user_id, inserted_at DESC);
CREATE INDEX idx_analytics_events_name ON analytics_events(event_name, inserted_at DESC);

-- Partitioning for scale (monthly partitions)
-- CREATE TABLE analytics_events_y2026m01 PARTITION OF analytics_events
--   FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

### 4.2 Database Extensions & Setup

```sql
-- Required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "vector";  -- pgvector
CREATE EXTENSION IF NOT EXISTS "pg_trgm";  -- For text search

-- Vector index configuration for pgvector
-- IVFFlat for MVP (faster build, good recall)
-- Consider HNSW for production (better recall, slower build)
```

---

## 5. Server Actions

### 5.1 Database Actions

#### Capture Actions
```elixir
# apps/api/lib/unread/captures.ex

defmodule Unread.Captures do
  alias Unread.Repo
  alias Unread.Captures.{Capture, Tag, DuplicateDetector, UrlCanonicalizer}
  import Ecto.Query

  @doc """
  Create a new capture for a user.
  Returns {:ok, capture} or {:error, changeset}.
  """
  def create_capture(user, attrs) do
    canonical_url = UrlCanonicalizer.canonicalize(attrs.url)
    content_hash = if attrs.content, do: DuplicateDetector.compute_simhash(attrs.content)
    
    %Capture{}
    |> Capture.changeset(Map.merge(attrs, %{
      user_id: user.id,
      canonical_url: canonical_url,
      content_hash: content_hash,
      word_count: count_words(attrs.content),
      estimated_read_time: estimate_read_time(attrs.content)
    }))
    |> Repo.insert()
    |> case do
      {:ok, capture} ->
        # Queue for processing
        %{capture_id: capture.id}
        |> Unread.Workers.ProcessCaptureWorker.new(
          priority: if(capture.urgent, do: 0, else: 2)
        )
        |> Oban.insert()
        
        {:ok, capture}
      
      error -> error
    end
  end

  @doc """
  Resurface a previously saved capture (duplicate re-save).
  Updates resurfaced_at and moves to top of processing queue.
  """
  def resurface_capture(capture) do
    capture
    |> Capture.changeset(%{
      resurfaced_at: DateTime.utc_now(),
      digested_at: nil  # Re-include in next digest
    })
    |> Repo.update()
  end

  @doc """
  List unprocessed captures for a user (pending AI summarization).
  """
  def list_unprocessed_captures(user_id) do
    Capture
    |> where([c], c.user_id == ^user_id)
    |> where([c], is_nil(c.processed_at))
    |> where([c], is_nil(c.archived_at))
    |> order_by([c], [desc: c.inserted_at])
    |> Repo.all()
  end

  @doc """
  List captures ready for digest (processed but not yet digested).
  """
  def list_undigested_captures(user_id) do
    Capture
    |> where([c], c.user_id == ^user_id)
    |> where([c], not is_nil(c.processed_at))
    |> where([c], is_nil(c.digested_at))
    |> where([c], is_nil(c.archived_at))
    |> order_by([c], [desc: c.inserted_at])
    |> Repo.all()
  end

  @doc """
  Semantic search over user's captures using embedding similarity.
  """
  def search_captures(user_id, query_embedding, opts \\ []) do
    limit = Keyword.get(opts, :limit, 10)
    threshold = Keyword.get(opts, :threshold, 0.7)
    
    query = """
    SELECT c.*, 1 - (c.embedding <=> $1::vector) as similarity
    FROM captures c
    WHERE c.user_id = $2
      AND c.archived_at IS NULL
      AND c.embedding IS NOT NULL
      AND 1 - (c.embedding <=> $1::vector) > $3
    ORDER BY c.embedding <=> $1::vector
    LIMIT $4
    """
    
    {:ok, result} = Repo.query(query, [query_embedding, user_id, threshold, limit])
    
    result.rows
    |> Enum.map(&Repo.load(Capture, &1))
  end

  @doc """
  Archive a capture (soft delete).
  """
  def archive_capture(capture) do
    capture
    |> Capture.changeset(%{archived_at: DateTime.utc_now()})
    |> Repo.update()
  end

  @doc """
  List "Forgotten Gems" - stale captures for resurface digest.
  """
  def list_forgotten_gems(user_id, days_stale \\ 90, limit \\ 5) do
    stale_cutoff = DateTime.add(DateTime.utc_now(), -days_stale, :day)
    
    Capture
    |> where([c], c.user_id == ^user_id)
    |> where([c], c.inserted_at < ^stale_cutoff)
    |> where([c], is_nil(c.archived_at))
    |> where([c], not is_nil(c.summary))
    |> order_by([c], fragment("RANDOM()"))
    |> limit(^limit)
    |> Repo.all()
  end

  defp count_words(nil), do: 0
  defp count_words(content), do: content |> String.split() |> length()

  defp estimate_read_time(nil), do: 0
  defp estimate_read_time(content), do: ceil(count_words(content) / 200)
end
```

#### Digest Actions
```elixir
# apps/api/lib/unread/digests.ex

defmodule Unread.Digests do
  alias Unread.Repo
  alias Unread.Digests.{Digest, Grouper}
  alias Unread.Captures
  import Ecto.Query

  @doc """
  Create a digest from grouped captures.
  """
  def create_digest(user, %{top_story: top_story, groups: groups}) do
    capture_ids = groups
    |> Enum.flat_map(& &1.captures)
    |> Enum.map(& &1.id)
    
    %Digest{}
    |> Digest.changeset(%{
      user_id: user.id,
      top_story_id: top_story.id,
      groups: Enum.map(groups, fn g ->
        %{name: g.name, capture_ids: Enum.map(g.captures, & &1.id)}
      end),
      item_count: length(capture_ids),
      time_saved_minutes: calculate_time_saved(capture_ids)
    })
    |> Repo.insert()
    |> case do
      {:ok, digest} ->
        # Mark captures as digested
        Captures.mark_digested(capture_ids)
        {:ok, digest}
      
      error -> error
    end
  end

  @doc """
  Mark digest as sent with Resend message ID.
  """
  def mark_sent(digest, message_id) do
    digest
    |> Digest.changeset(%{
      sent_at: DateTime.utc_now(),
      resend_message_id: message_id
    })
    |> Repo.update()
  end

  @doc """
  Record digest open (tracking pixel hit).
  """
  def mark_opened(digest_id) do
    from(d in Digest, where: d.id == ^digest_id)
    |> Repo.update_all(set: [opened_at: DateTime.utc_now()])
  end

  @doc """
  Record click-through on a capture within digest.
  """
  def record_click(digest_id, capture_id) do
    from(d in Digest, where: d.id == ^digest_id)
    |> Repo.update_all(push: [clicked_capture_ids: capture_id])
  end

  @doc """
  Get digest with preloaded user and captures for rendering.
  """
  def get_digest_with_user!(digest_id) do
    Digest
    |> where([d], d.id == ^digest_id)
    |> preload([:user, :top_story])
    |> Repo.one!()
    |> load_group_captures()
  end

  defp load_group_captures(digest) do
    all_capture_ids = digest.groups
    |> Enum.flat_map(& &1["capture_ids"])
    
    captures_map = Captures.Capture
    |> where([c], c.id in ^all_capture_ids)
    |> Repo.all()
    |> Map.new(&{&1.id, &1})
    
    groups = Enum.map(digest.groups, fn group ->
      Map.put(group, "captures", Enum.map(group["capture_ids"], &captures_map[&1]))
    end)
    
    %{digest | groups: groups}
  end

  defp calculate_time_saved(capture_ids) do
    from(c in Captures.Capture, where: c.id in ^capture_ids)
    |> Repo.aggregate(:sum, :estimated_read_time)
    |> Kernel.||(0)
  end
end
```

### 5.2 External API Integrations

#### Anthropic Client
```elixir
# apps/api/lib/unread/processing/anthropic_client.ex

defmodule Unread.Processing.AnthropicClient do
  @base_url "https://api.anthropic.com/v1"
  @timeout 60_000

  def complete(model, system_prompt, user_prompt, opts \\ []) do
    body = %{
      model: model,
      max_tokens: Keyword.get(opts, :max_tokens, 4096),
      system: system_prompt,
      messages: [%{role: "user", content: user_prompt}]
    }
    
    headers = [
      {"x-api-key", api_key()},
      {"anthropic-version", "2023-06-01"},
      {"content-type", "application/json"}
    ]
    
    case Req.post("#{@base_url}/messages", json: body, headers: headers, receive_timeout: @timeout) do
      {:ok, %{status: 200, body: body}} ->
        content = body["content"] |> List.first() |> Map.get("text")
        {:ok, %{content: content}}
      
      {:ok, %{status: 429}} ->
        retry_after = 60
        {:error, {:rate_limited, retry_after}}
      
      {:ok, %{status: status, body: body}} ->
        {:error, {:api_error, status, body["error"]["message"]}}
      
      {:error, %Req.TransportError{reason: :timeout}} ->
        {:error, :timeout}
      
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp api_key do
    Application.fetch_env!(:unread, :anthropic)[:api_key]
  end
end
```

#### Voyage Client
```elixir
# apps/api/lib/unread/processing/voyage_client.ex

defmodule Unread.Processing.VoyageClient do
  @base_url "https://api.voyageai.com/v1"
  @timeout 30_000

  def embed(model, text) do
    body = %{
      model: model,
      input: text,
      input_type: "document"
    }
    
    headers = [
      {"Authorization", "Bearer #{api_key()}"},
      {"content-type", "application/json"}
    ]
    
    case Req.post("#{@base_url}/embeddings", json: body, headers: headers, receive_timeout: @timeout) do
      {:ok, %{status: 200, body: body}} ->
        embedding = body["data"] |> List.first() |> Map.get("embedding")
        {:ok, embedding}
      
      {:ok, %{status: 429}} ->
        {:error, :rate_limited}
      
      {:ok, %{status: status, body: body}} ->
        {:error, {:api_error, status, body}}
      
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp api_key do
    Application.fetch_env!(:unread, :voyage)[:api_key]
  end
end
```

#### Resend Client
```elixir
# apps/api/lib/unread/mailer.ex

defmodule Unread.Mailer do
  use Swoosh.Mailer, otp_app: :unread

  def send_digest(to_email, html_content) do
    email = Swoosh.Email.new()
    |> Swoosh.Email.to(to_email)
    |> Swoosh.Email.from({"Unread", "digest@tryunread.com"})
    |> Swoosh.Email.subject("☀️ Your morning briefing is ready")
    |> Swoosh.Email.html_body(html_content)
    
    deliver(email)
  end
end
```

---

## 6. Design System

### 6.1 Visual Style

#### Color Palette
```typescript
// packages/shared/src/styles/tokens.ts

export const colors = {
  // Primary - Indigo/Purple (the "unread" indicator feel)
  primary: {
    50: '#EEF2FF',
    100: '#E0E7FF',
    200: '#C7D2FE',
    300: '#A5B4FC',
    400: '#818CF8',
    500: '#6366F1',  // Primary
    600: '#4F46E5',
    700: '#4338CA',
    800: '#3730A3',
    900: '#312E81',
  },
  
  // Neutrals
  gray: {
    50: '#F9FAFB',
    100: '#F3F4F6',
    200: '#E5E7EB',
    300: '#D1D5DB',
    400: '#9CA3AF',
    500: '#6B7280',
    600: '#4B5563',
    700: '#374151',
    800: '#1F2937',
    900: '#111827',
    950: '#030712',
  },
  
  // Semantic
  success: {
    light: '#D1FAE5',
    main: '#22C55E',
    dark: '#15803D',
  },
  warning: {
    light: '#FEF3C7',
    main: '#F59E0B',
    dark: '#B45309',
  },
  error: {
    light: '#FEE2E2',
    main: '#EF4444',
    dark: '#B91C1C',
  },
  
  // Backgrounds
  background: {
    light: '#FFFFFF',
    dark: '#0F0F0F',
    card: {
      light: '#FFFFFF',
      dark: '#1A1A1A',
    },
    elevated: {
      light: '#F9FAFB',
      dark: '#262626',
    },
  },
};

export const typography = {
  fontFamily: {
    sans: '-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif',
    mono: '"SF Mono", "Fira Code", "Fira Mono", Menlo, monospace',
  },
  fontSize: {
    xs: '0.75rem',     // 12px
    sm: '0.875rem',    // 14px
    base: '1rem',      // 16px
    lg: '1.125rem',    // 18px
    xl: '1.25rem',     // 20px
    '2xl': '1.5rem',   // 24px
    '3xl': '1.875rem', // 30px
    '4xl': '2.25rem',  // 36px
  },
  fontWeight: {
    normal: '400',
    medium: '500',
    semibold: '600',
    bold: '700',
  },
  lineHeight: {
    tight: '1.25',
    normal: '1.5',
    relaxed: '1.625',
  },
};

export const spacing = {
  0: '0',
  1: '0.25rem',   // 4px
  2: '0.5rem',    // 8px
  3: '0.75rem',   // 12px
  4: '1rem',      // 16px
  5: '1.25rem',   // 20px
  6: '1.5rem',    // 24px
  8: '2rem',      // 32px
  10: '2.5rem',   // 40px
  12: '3rem',     // 48px
  16: '4rem',     // 64px
  20: '5rem',     // 80px
};

export const borderRadius = {
  none: '0',
  sm: '0.25rem',    // 4px
  md: '0.375rem',   // 6px
  lg: '0.5rem',     // 8px
  xl: '0.75rem',    // 12px
  '2xl': '1rem',    // 16px
  full: '9999px',
};

export const shadows = {
  sm: '0 1px 2px 0 rgb(0 0 0 / 0.05)',
  md: '0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1)',
  lg: '0 10px 15px -3px rgb(0 0 0 / 0.1), 0 4px 6px -4px rgb(0 0 0 / 0.1)',
  xl: '0 20px 25px -5px rgb(0 0 0 / 0.1), 0 8px 10px -6px rgb(0 0 0 / 0.1)',
};
```

### 6.2 Core Components

#### Layout Structure
```tsx
// packages/shared/src/components/Layout.tsx

interface LayoutProps {
  children: React.ReactNode;
  sidebar?: React.ReactNode;
  header?: React.ReactNode;
}

export function Layout({ children, sidebar, header }: LayoutProps) {
  return (
    <div className="min-h-screen bg-background-light dark:bg-background-dark">
      {header && (
        <header className="sticky top-0 z-50 border-b border-gray-200 dark:border-gray-800 bg-white dark:bg-gray-900">
          {header}
        </header>
      )}
      <div className="flex">
        {sidebar && (
          <aside className="w-64 shrink-0 border-r border-gray-200 dark:border-gray-800">
            {sidebar}
          </aside>
        )}
        <main className="flex-1 p-6">{children}</main>
      </div>
    </div>
  );
}
```

#### Capture Card Component
```tsx
// apps/api/lib/unread_web/live/components/capture_card.ex (LiveView)

defmodule UnreadWeb.Components.CaptureCard do
  use Phoenix.Component
  
  attr :capture, :map, required: true
  attr :show_actions, :boolean, default: true
  
  def capture_card(assigns) do
    ~H"""
    <div class="bg-white dark:bg-gray-800 rounded-xl border border-gray-200 dark:border-gray-700 p-4 hover:shadow-md transition-shadow">
      <div class="flex items-start gap-3">
        <.favicon url={@capture.favicon_url} />
        
        <div class="flex-1 min-w-0">
          <h3 class="font-semibold text-gray-900 dark:text-white truncate">
            <%= @capture.title || "Untitled" %>
          </h3>
          
          <p class="text-sm text-gray-500 dark:text-gray-400 truncate">
            <%= URI.parse(@capture.url).host %>
          </p>
          
          <%= if @capture.summary do %>
            <p class="mt-2 text-gray-700 dark:text-gray-300 text-sm line-clamp-3">
              <%= @capture.summary %>
            </p>
          <% else %>
            <.processing_badge />
          <% end %>
          
          <%= if @capture.summary_confidence && @capture.summary_confidence < 0.7 do %>
            <.low_confidence_badge />
          <% end %>
          
          <div class="mt-3 flex items-center gap-2">
            <.content_type_badge type={@capture.content_type} />
            <span class="text-xs text-gray-400">
              <%= time_ago(@capture.inserted_at) %>
            </span>
          </div>
        </div>
        
        <%= if @show_actions do %>
          <.capture_actions capture={@capture} />
        <% end %>
      </div>
    </div>
    """
  end
  
  defp favicon(assigns) do
    ~H"""
    <div class="w-8 h-8 rounded-lg bg-gray-100 dark:bg-gray-700 flex items-center justify-center overflow-hidden">
      <%= if @url do %>
        <img src={@url} class="w-5 h-5" onerror="this.style.display='none'" />
      <% else %>
        <span class="text-gray-400 text-sm">📄</span>
      <% end %>
    </div>
    """
  end
  
  defp processing_badge(assigns) do
    ~H"""
    <div class="mt-2 inline-flex items-center gap-1.5 text-xs text-amber-600 dark:text-amber-400">
      <svg class="w-3 h-3 animate-spin" viewBox="0 0 24 24">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4" fill="none" />
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
      Processing...
    </div>
    """
  end
  
  defp low_confidence_badge(assigns) do
    ~H"""
    <span class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-amber-100 text-amber-800 dark:bg-amber-900/30 dark:text-amber-400">
      ⚠️ Low Confidence
    </span>
    """
  end
end
```

#### Digest Preview Component
```tsx
// packages/emails/src/components/TopStoryCard.tsx

import { Section, Text, Link, Button } from '@react-email/components';

interface TopStoryCardProps {
  title: string;
  summary: string;
  whyItMatters: string;
  sourceUrl: string;
  readingTimeSaved: number;
  archiveUrl: string;
}

export function TopStoryCard({
  title,
  summary,
  whyItMatters,
  sourceUrl,
  readingTimeSaved,
  archiveUrl,
}: TopStoryCardProps) {
  return (
    <Section style={styles.card}>
      <Text style={styles.title}>{title}</Text>
      <Text style={styles.summary}>{summary}</Text>
      
      {whyItMatters && (
        <Section style={styles.whyItMatters}>
          <Text style={styles.whyLabel}>WHY IT MATTERS:</Text>
          <Text style={styles.whyText}>{whyItMatters}</Text>
        </Section>
      )}
      
      <Section style={styles.actions}>
        <Link href={sourceUrl} style={styles.primaryLink}>
          Read Original →
        </Link>
        <Link href={archiveUrl} style={styles.secondaryLink}>
          Archive
        </Link>
        <Text style={styles.timeSaved}>
          Saved {readingTimeSaved} min
        </Text>
      </Section>
    </Section>
  );
}

const styles = {
  card: {
    backgroundColor: '#f9fafb',
    borderRadius: '12px',
    padding: '20px',
    margin: '0 32px',
  },
  title: {
    fontSize: '18px',
    fontWeight: '600',
    color: '#111827',
    margin: '0 0 12px',
    lineHeight: '1.4',
  },
  summary: {
    fontSize: '15px',
    color: '#374151',
    lineHeight: '1.6',
    margin: '0 0 16px',
  },
  whyItMatters: {
    borderLeft: '3px solid #6366f1',
    paddingLeft: '12px',
    marginBottom: '16px',
  },
  whyLabel: {
    fontSize: '11px',
    fontWeight: '600',
    color: '#6366f1',
    letterSpacing: '0.5px',
    margin: '0 0 4px',
  },
  whyText: {
    fontSize: '14px',
    color: '#4b5563',
    margin: '0',
    fontStyle: 'italic',
  },
  actions: {
    display: 'flex',
    alignItems: 'center',
    gap: '16px',
  },
  primaryLink: {
    fontSize: '14px',
    fontWeight: '500',
    color: '#6366f1',
    textDecoration: 'none',
  },
  secondaryLink: {
    fontSize: '14px',
    color: '#6b7280',
    textDecoration: 'none',
  },
  timeSaved: {
    fontSize: '12px',
    color: '#9ca3af',
    marginLeft: 'auto',
  },
};
```

### 6.3 Extension UI Components

#### Popup Component
```tsx
// apps/extension/src/popup/Popup.tsx

import { useState, useEffect } from 'react';
import { CaptureSuccess } from './CaptureSuccess';
import { LoginPrompt } from './LoginPrompt';
import { TagInput } from './TagInput';
import { useAuth } from '../lib/hooks/useAuth';
import { useCapture } from '../lib/hooks/useCapture';

export function Popup() {
  const { isAuthenticated, user } = useAuth();
  const { captureStatus, lastCapture, triggerCapture } = useCapture();
  const [showTagInput, setShowTagInput] = useState(false);

  if (!isAuthenticated) {
    return <LoginPrompt />;
  }

  if (captureStatus === 'success' && lastCapture) {
    return (
      <CaptureSuccess
        capture={lastCapture}
        onAddTags={() => setShowTagInput(true)}
        onClose={() => window.close()}
      />
    );
  }

  return (
    <div className="w-80 p-4 bg-white dark:bg-gray-900">
      <header className="flex items-center justify-between mb-4">
        <img src="/icons/logo.svg" alt="Unread" className="h-6" />
        <span className="text-xs text-gray-500 dark:text-gray-400">
          {user?.email}
        </span>
      </header>

      <button
        onClick={triggerCapture}
        disabled={captureStatus === 'capturing'}
        className="w-full py-3 px-4 bg-primary-500 hover:bg-primary-600 disabled:bg-primary-300 text-white font-medium rounded-lg transition-colors flex items-center justify-center gap-2"
      >
        {captureStatus === 'capturing' ? (
          <>
            <Spinner className="w-4 h-4" />
            Saving...
          </>
        ) : (
          <>
            <SaveIcon className="w-4 h-4" />
            Save this page
          </>
        )}
      </button>

      <p className="mt-3 text-center text-xs text-gray-500 dark:text-gray-400">
        Or press <kbd className="px-1.5 py-0.5 bg-gray-100 dark:bg-gray-800 rounded text-[10px] font-mono">⌘+Shift+S</kbd>
      </p>

      {showTagInput && (
        <TagInput
          captureId={lastCapture?.id}
          onClose={() => setShowTagInput(false)}
        />
      )}
    </div>
  );
}
```

#### Capture Success State
```tsx
// apps/extension/src/popup/CaptureSuccess.tsx

interface CaptureSuccessProps {
  capture: {
    id: string;
    title: string;
    status: 'queued' | 'processing' | 'duplicate';
    message: string;
    duplicate?: {
      originalId: string;
      savedAt: string;
    };
  };
  onAddTags: () => void;
  onClose: () => void;
}

export function CaptureSuccess({ capture, onAddTags, onClose }: CaptureSuccessProps) {
  // Auto-close after 3 seconds
  useEffect(() => {
    const timer = setTimeout(onClose, 3000);
    return () => clearTimeout(timer);
  }, [onClose]);

  return (
    <div className="w-80 p-4 bg-white dark:bg-gray-900">
      <div className="text-center">
        <div className="w-12 h-12 mx-auto mb-3 bg-success-light dark:bg-success-dark/20 rounded-full flex items-center justify-center">
          <CheckIcon className="w-6 h-6 text-success-main" />
        </div>
        
        <h2 className="text-lg font-semibold text-gray-900 dark:text-white">
          {capture.status === 'duplicate' ? 'Resurfaced!' : 'Saved to Unread'}
        </h2>
        
        <p className="mt-1 text-sm text-gray-500 dark:text-gray-400">
          {capture.message}
        </p>

        {capture.duplicate && (
          <p className="mt-2 text-xs text-gray-400">
            Originally saved {formatRelativeDate(capture.duplicate.savedAt)}
          </p>
        )}
      </div>

      <div className="mt-4 flex flex-col gap-2">
        <button
          onClick={onAddTags}
          className="w-full py-2 px-3 text-sm text-gray-600 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-gray-800 rounded-lg transition-colors"
        >
          + Add tags
        </button>
        
        <button
          onClick={onClose}
          className="w-full py-2 px-3 text-sm font-medium text-primary-500 hover:bg-primary-50 dark:hover:bg-primary-900/20 rounded-lg transition-colors"
        >
          Done
        </button>
      </div>

      {/* Auto-close progress bar */}
      <div className="mt-3 h-1 bg-gray-200 dark:bg-gray-700 rounded-full overflow-hidden">
        <div className="h-full bg-primary-500 animate-[shrink_3s_linear]" />
      </div>
    </div>
  );
}
```

---

## 7. Component Architecture

### 7.1 Server Components (LiveView)

#### Dashboard Live
```elixir
# apps/api/lib/unread_web/live/dashboard_live.ex

defmodule UnreadWeb.DashboardLive do
  use UnreadWeb, :live_view
  
  alias Unread.{Captures, Digests, Analytics}

  @impl true
  def mount(_params, session, socket) do
    user = get_user_from_session(session)
    
    if connected?(socket) do
      # Subscribe to real-time updates
      Phoenix.PubSub.subscribe(Unread.PubSub, "user:#{user.id}")
    end
    
    {:ok, socket
      |> assign(:user, user)
      |> assign(:stats, load_stats(user.id))
      |> assign(:recent_captures, Captures.list_recent(user.id, limit: 5))
      |> assign(:latest_digest, Digests.get_latest(user.id))
      |> assign(:trial_days_left, calculate_trial_days(user))}
  end

  @impl true
  def handle_info({:capture_processed, capture_id}, socket) do
    # Real-time update when processing completes
    capture = Captures.get_capture!(capture_id)
    
    {:noreply, socket
      |> update(:recent_captures, fn caps -> [capture | Enum.take(caps, 4)] end)
      |> update(:stats, fn stats -> %{stats | pending: stats.pending - 1} end)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="max-w-4xl mx-auto">
      <.header user={@user} trial_days_left={@trial_days_left} />
      
      <div class="grid grid-cols-3 gap-4 mb-8">
        <.stats_card 
          title="Captures"
          value={@stats.total_captures}
          change={@stats.captures_this_week}
          change_label="this week"
        />
        <.stats_card 
          title="Time Saved"
          value={"#{@stats.time_saved_minutes} min"}
          change={@stats.time_saved_this_week}
          change_label="this week"
        />
        <.stats_card 
          title="Digest Streak"
          value={"#{@stats.digest_streak} days"}
          icon="🔥"
        />
      </div>
      
      <section class="mb-8">
        <h2 class="text-lg font-semibold mb-4">Recent Captures</h2>
        <div class="space-y-3">
          <%= for capture <- @recent_captures do %>
            <.capture_card capture={capture} />
          <% end %>
        </div>
        <.link navigate={~p"/app/captures"} class="mt-4 text-primary-500 text-sm">
          View all captures →
        </.link>
      </section>
      
      <%= if @latest_digest do %>
        <section>
          <h2 class="text-lg font-semibold mb-4">Latest Digest</h2>
          <.digest_preview digest={@latest_digest} />
        </section>
      <% end %>
    </div>
    """
  end

  defp load_stats(user_id) do
    %{
      total_captures: Captures.count_captures(user_id),
      captures_this_week: Captures.count_captures_since(user_id, days_ago(7)),
      pending: Captures.count_unprocessed(user_id),
      time_saved_minutes: Digests.total_time_saved(user_id),
      time_saved_this_week: Digests.time_saved_since(user_id, days_ago(7)),
      digest_streak: Digests.calculate_streak(user_id)
    }
  end
end
```

### 7.2 Client Components (Extension)

#### State Management
```typescript
// apps/extension/src/lib/hooks/useCapture.ts

import { create } from 'zustand';
import { persist } from 'zustand/middleware';
import { submitCapture, CaptureResponse } from '../api-client';
import { extractContent } from '../../content/dom-extractor';

type CaptureStatus = 'idle' | 'capturing' | 'success' | 'error';

interface CaptureState {
  status: CaptureStatus;
  lastCapture: CaptureResponse | null;
  error: string | null;
  queue: Array<{ url: string; timestamp: number }>;
  
  triggerCapture: () => Promise<void>;
  clearState: () => void;
}

export const useCaptureStore = create<CaptureState>()(
  persist(
    (set, get) => ({
      status: 'idle',
      lastCapture: null,
      error: null,
      queue: [],
      
      triggerCapture: async () => {
        set({ status: 'capturing', error: null });
        
        try {
          // Get current tab
          const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
          if (!tab?.id || !tab.url) {
            throw new Error('No active tab');
          }
          
          // Extract content via content script
          const content = await chrome.tabs.sendMessage(tab.id, { type: 'EXTRACT_CONTENT' });
          
          // Submit to API
          const response = await submitCapture({
            url: tab.url,
            title: tab.title || '',
            content: content.content,
            contentType: content.contentType,
          });
          
          set({ status: 'success', lastCapture: response });
          
          // Track analytics
          chrome.runtime.sendMessage({ 
            type: 'TRACK_EVENT', 
            event: 'capture_created',
            properties: { source: 'popup', contentType: content.contentType }
          });
          
        } catch (error) {
          const message = error instanceof Error ? error.message : 'Capture failed';
          set({ status: 'error', error: message });
          
          // Queue for retry if network error
          if (error instanceof TypeError) {
            const { queue } = get();
            const tab = (await chrome.tabs.query({ active: true, currentWindow: true }))[0];
            if (tab?.url) {
              set({ queue: [...queue, { url: tab.url, timestamp: Date.now() }] });
            }
          }
        }
      },
      
      clearState: () => set({ status: 'idle', lastCapture: null, error: null }),
    }),
    {
      name: 'unread-capture-store',
      partialize: (state) => ({ queue: state.queue }),
    }
  )
);

// Hook for components
export function useCapture() {
  const { status, lastCapture, error, triggerCapture, clearState } = useCaptureStore();
  
  return {
    captureStatus: status,
    lastCapture,
    error,
    triggerCapture,
    clearState,
  };
}
```

#### Offline Queue Sync
```typescript
// apps/extension/src/background/sync-queue.ts

import { openDB, DBSchema, IDBPDatabase } from 'idb';

interface QueuedCapture {
  id: string;
  url: string;
  title: string;
  content?: string;
  contentType: string;
  capturedAt: number;
  syncStatus: 'pending' | 'syncing' | 'failed';
  retryCount: number;
}

interface UnreadDB extends DBSchema {
  queue: {
    key: string;
    value: QueuedCapture;
    indexes: { 'by-status': string };
  };
}

class SyncQueue {
  private db: IDBPDatabase<UnreadDB> | null = null;
  
  async init() {
    this.db = await openDB<UnreadDB>('unread-queue', 1, {
      upgrade(db) {
        const store = db.createObjectStore('queue', { keyPath: 'id' });
        store.createIndex('by-status', 'syncStatus');
      },
    });
  }
  
  async add(capture: Omit<QueuedCapture, 'id' | 'capturedAt' | 'syncStatus' | 'retryCount'>) {
    if (!this.db) await this.init();
    
    const queuedCapture: QueuedCapture = {
      ...capture,
      id: crypto.randomUUID(),
      capturedAt: Date.now(),
      syncStatus: 'pending',
      retryCount: 0,
    };
    
    await this.db!.put('queue', queuedCapture);
    return queuedCapture;
  }
  
  async getPending(): Promise<QueuedCapture[]> {
    if (!this.db) await this.init();
    return this.db!.getAllFromIndex('queue', 'by-status', 'pending');
  }
  
  async markSynced(id: string) {
    if (!this.db) await this.init();
    await this.db!.delete('queue', id);
  }
  
  async markFailed(id: string) {
    if (!this.db) await this.init();
    const capture = await this.db!.get('queue', id);
    if (capture) {
      capture.syncStatus = capture.retryCount >= 3 ? 'failed' : 'pending';
      capture.retryCount++;
      await this.db!.put('queue', capture);
    }
  }
  
  async processQueue() {
    const pending = await this.getPending();
    
    for (const capture of pending) {
      try {
        await submitCapture({
          url: capture.url,
          title: capture.title,
          content: capture.content,
          contentType: capture.contentType,
        });
        await this.markSynced(capture.id);
      } catch (error) {
        await this.markFailed(capture.id);
      }
    }
  }
}

export const syncQueue = new SyncQueue();

// Register background sync
if ('serviceWorker' in navigator && 'sync' in ServiceWorkerRegistration.prototype) {
  navigator.serviceWorker.ready.then((registration) => {
    registration.sync?.register('sync-captures');
  });
}
```

---

## 8. Authentication & Authorization

### 8.1 Authentication Strategy

```elixir
# apps/api/lib/unread/accounts/auth.ex

defmodule Unread.Accounts.Auth do
  alias Unread.Repo
  alias Unread.Accounts.User
  alias Unread.Accounts.Token
  
  @session_validity_days 30
  @api_token_validity_days 365

  @doc """
  Authenticate user by email and password.
  Returns {:ok, user} or {:error, :invalid_credentials}
  """
  def authenticate_by_password(email, password) do
    user = Repo.get_by(User, email: String.downcase(email))
    
    cond do
      user && Bcrypt.verify_pass(password, user.password_hash) ->
        {:ok, user}
      user ->
        {:error, :invalid_credentials}
      true ->
        # Prevent timing attacks
        Bcrypt.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  @doc """
  Authenticate via Google OAuth.
  Creates user if doesn't exist.
  """
  def authenticate_by_google(google_user) do
    case Repo.get_by(User, google_id: google_user.id) do
      %User{} = user ->
        {:ok, user}
      nil ->
        # Check if email already exists (link accounts)
        case Repo.get_by(User, email: google_user.email) do
          %User{} = user ->
            user
            |> User.changeset(%{google_id: google_user.id})
            |> Repo.update()
          nil ->
            create_user_from_google(google_user)
        end
    end
  end

  @doc """
  Generate a magic link token for passwordless auth.
  """
  def generate_magic_link(email) do
    user = Repo.get_by(User, email: String.downcase(email))
    
    if user do
      token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
      Token.create_magic_link(user, token)
      {:ok, token}
    else
      {:error, :user_not_found}
    end
  end

  @doc """
  Generate a session token for web auth.
  """
  def create_session(user) do
    token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
    
    Token.create(%{
      user_id: user.id,
      token: hash_token(token),
      type: :session,
      expires_at: DateTime.add(DateTime.utc_now(), @session_validity_days, :day)
    })
    
    {:ok, token}
  end

  @doc """
  Generate an API token for extension/mobile auth.
  """
  def create_api_token(user) do
    token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
    
    Token.create(%{
      user_id: user.id,
      token: hash_token(token),
      type: :api,
      expires_at: DateTime.add(DateTime.utc_now(), @api_token_validity_days, :day)
    })
    
    {:ok, token}
  end

  @doc """
  Validate a session or API token.
  """
  def validate_token(token, type) do
    hashed = hash_token(token)
    
    case Repo.get_by(Token, token: hashed, type: type) do
      %Token{expires_at: expires_at, user_id: user_id} ->
        if DateTime.compare(expires_at, DateTime.utc_now()) == :gt do
          {:ok, Repo.get!(User, user_id)}
        else
          {:error, :expired}
        end
      nil ->
        {:error, :invalid}
    end
  end

  defp hash_token(token) do
    :crypto.hash(:sha256, token) |> Base.encode64()
  end

  defp create_user_from_google(google_user) do
    %User{}
    |> User.changeset(%{
      email: google_user.email,
      name: google_user.name,
      google_id: google_user.id,
      email_verified_at: DateTime.utc_now(),
      plan: "trial",
      trial_ends_at: DateTime.add(DateTime.utc_now(), 14, :day)
    })
    |> Repo.insert()
  end
end
```

### 8.2 Authorization & Plan Gating

```elixir
# apps/api/lib/unread_web/plugs/plan_gate_plug.ex

defmodule UnreadWeb.Plugs.PlanGatePlug do
  import Plug.Conn
  import Phoenix.Controller
  
  @free_features [:capture_create, :capture_list]
  @pro_features [:digest_access, :search, :archive, :tags]
  @team_features [:shared_tags, :team_digest, :admin_dashboard]

  def init(opts), do: opts

  def call(conn, required_feature: feature) do
    user = conn.assigns.current_user
    
    if feature_allowed?(user, feature) do
      conn
    else
      conn
      |> put_status(:forbidden)
      |> json(%{
        error: "upgrade_required",
        message: upgrade_message(user, feature),
        plan_required: required_plan(feature)
      })
      |> halt()
    end
  end

  defp feature_allowed?(user, feature) do
    cond do
      feature in @free_features -> true
      user.plan == "trial" and not trial_expired?(user) -> true
      user.plan in ["pro", "team"] and feature in @pro_features -> true
      user.plan == "team" and feature in @team_features -> true
      true -> false
    end
  end

  defp trial_expired?(user) do
    case user.trial_ends_at do
      nil -> true
      ends_at -> DateTime.compare(ends_at, DateTime.utc_now()) == :lt
    end
  end

  defp required_plan(feature) when feature in @team_features, do: "team"
  defp required_plan(_), do: "pro"

  defp upgrade_message(user, _feature) do
    if user.plan == "trial" and trial_expired?(user) do
      "Your trial has ended. Upgrade to continue reading for you."
    else
      "This feature requires a Pro subscription."
    end
  end
end
```

### 8.3 Protected Routes

```elixir
# apps/api/lib/unread_web/router.ex

defmodule UnreadWeb.Router do
  use UnreadWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {UnreadWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug UnreadWeb.Plugs.AuthPlug
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug UnreadWeb.Plugs.ApiAuthPlug
    plug UnreadWeb.Plugs.RateLimitPlug
  end

  pipeline :require_auth do
    plug UnreadWeb.Plugs.RequireAuthPlug
  end

  pipeline :require_pro do
    plug UnreadWeb.Plugs.PlanGatePlug, required_feature: :digest_access
  end

  # Public routes
  scope "/", UnreadWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/login", AuthController, :login
    post "/login", AuthController, :create_session
    get "/auth/google", AuthController, :google_redirect
    get "/auth/google/callback", AuthController, :google_callback
    delete "/logout", AuthController, :logout
  end

  # Protected app routes
  scope "/app", UnreadWeb do
    pipe_through [:browser, :require_auth]

    live "/", DashboardLive
    live "/captures", CapturesLive
    live "/settings", SettingsLive
    
    # Pro-only routes
    scope "/" do
      pipe_through :require_pro
      
      live "/digests", DigestsLive
      live "/search", SearchLive
    end
  end

  # API routes
  scope "/api/v1", UnreadWeb.API do
    pipe_through [:api, :require_auth]

    resources "/captures", CaptureController, only: [:create, :index, :show, :delete]
    post "/captures/:id/archive", CaptureController, :archive
    post "/captures/:id/tags", CaptureController, :update_tags
    
    # Pro-only API routes
    scope "/" do
      pipe_through :require_pro
      
      get "/digests/today", DigestController, :today
      get "/digests", DigestController, :index
      post "/search", SearchController, :search
    end
  end

  # Webhooks (no auth, signature verified)
  scope "/webhooks", UnreadWeb do
    pipe_through :api
    
    post "/stripe", WebhookController, :stripe
    post "/resend", WebhookController, :resend
  end

  # Tracking endpoints (no auth)
  scope "/t", UnreadWeb do
    get "/o/:token", TrackingController, :open
    get "/c/:token", TrackingController, :click
  end
end
```

---

## 9. Data Flow

### 9.1 Capture Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            CAPTURE DATA FLOW                                │
└─────────────────────────────────────────────────────────────────────────────┘

User Action: ⌘+Shift+S
     │
     ▼
┌─────────────────────┐
│ Content Script      │ ──► Extract DOM via Readability.js
│ (dom-extractor.ts)  │     Detect content type (article/code/thread)
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Service Worker      │ ──► Validate auth token
│ (service-worker.ts) │     Add to local IndexedDB queue (optimistic)
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐     ┌─────────────────────┐
│ Popup UI            │     │ Toast Notification  │
│ (Popup.tsx)         │────►│ "Saved to Unread"   │
└─────────────────────┘     └─────────────────────┘
          │
          │ POST /api/v1/captures
          ▼
┌─────────────────────┐
│ API Gateway         │ ──► Rate limit check (Hammer)
│ (Phoenix)           │     Auth validation
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐     ┌─────────────────────┐
│ Duplicate Detector  │────►│ If duplicate:       │
│                     │     │ "Resurfaced" flow   │
└─────────┬───────────┘     └─────────────────────┘
          │ (new content)
          ▼
┌─────────────────────┐
│ PostgreSQL          │ ──► INSERT capture record
│ (captures table)    │     Store URL, title, content
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Oban Queue          │ ──► Enqueue ProcessCaptureWorker
│                     │     Priority: 0 (urgent) or 2 (normal)
└─────────┬───────────┘
          │
          │ (async, overnight processing)
          ▼
┌─────────────────────┐
│ Model Router        │ ──► Select Claude Sonnet or Opus
│                     │     Based on content complexity
└─────────┬───────────┘
          │
          ├─────────────────────────────────────┐
          ▼                                     ▼
┌─────────────────────┐             ┌─────────────────────┐
│ Anthropic Claude    │             │ Voyage AI           │
│ (Summarization)     │             │ (Embedding)         │
└─────────┬───────────┘             └─────────┬───────────┘
          │                                   │
          └───────────────┬───────────────────┘
                          ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ PostgreSQL UPDATE                                                           │
│ - summary: "AI-generated summary..."                                        │
│ - summary_confidence: 0.87                                                  │
│ - embedding: [0.123, -0.456, ...]                                          │
│ - processed_at: NOW()                                                       │
└─────────────────────────────────────────────────────────────────────────────┘
          │
          │ Phoenix PubSub broadcast
          ▼
┌─────────────────────┐
│ LiveView Dashboard  │ ──► Real-time UI update
│ (if user connected) │     "Processing complete"
└─────────────────────┘
```

### 9.2 Digest Generation Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          DIGEST GENERATION FLOW                              │
└─────────────────────────────────────────────────────────────────────────────┘

Cron Trigger: 5:30 AM (per timezone bucket)
     │
     ▼
┌─────────────────────┐
│ GenerateDigestWorker│ ──► Query users in timezone bucket
│ (Oban Cron)         │
└─────────┬───────────┘
          │
          │ For each user:
          ▼
┌─────────────────────┐
│ Query undigested    │ ──► WHERE processed_at IS NOT NULL
│ captures            │     AND digested_at IS NULL
└─────────┬───────────┘
          │
          │ If count > 0:
          ▼
┌─────────────────────┐
│ Grouper             │ ──► Claude Sonnet: categorize by theme
│ (AI categorization) │     Select "Top Story"
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Create digest       │ ──► INSERT INTO digests
│ record              │     Store groups, top_story_id
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Mark captures       │ ──► UPDATE captures SET digested_at = NOW()
│ as digested         │
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Schedule email      │ ──► Oban job scheduled for 6:00 AM local
│ (SendDigestWorker)  │
└─────────┬───────────┘
          │
          │ At 6:00 AM local:
          ▼
┌─────────────────────┐
│ React Email render  │ ──► Generate HTML from DigestEmail template
│                     │     Include tracking pixel URL
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Resend API          │ ──► Send email
│                     │     Store message_id
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Update digest       │ ──► SET sent_at = NOW()
│                     │     SET resend_message_id = '...'
└─────────────────────┘


User opens email:
     │
     ▼
┌─────────────────────┐
│ Tracking pixel      │ ──► GET /t/o/:token
│ request             │     UPDATE digests SET opened_at = NOW()
└─────────────────────┘


User clicks link:
     │
     ▼
┌─────────────────────┐
│ Redirect tracker    │ ──► GET /t/c/:token?url=...
│                     │     Record click, redirect to original
└─────────────────────┘
```

---

## 10. Stripe Integration

### 10.1 Payment Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            STRIPE PAYMENT FLOW                               │
└─────────────────────────────────────────────────────────────────────────────┘

Trial Ends → User clicks "Upgrade"
     │
     ▼
┌─────────────────────┐
│ Create Checkout     │ ──► Stripe API: create checkout session
│ Session             │     mode: 'subscription'
└─────────┬───────────┘     price_id: 'price_pro_monthly'
          │                 trial_end: null (already trialed)
          │
          ▼
┌─────────────────────┐
│ Redirect to Stripe  │ ──► User enters payment details
│ Checkout            │     Stripe handles PCI compliance
└─────────┬───────────┘
          │
          │ Success:
          ▼
┌─────────────────────┐
│ Redirect to         │ ──► /app?checkout=success
│ success URL         │
└─────────┬───────────┘
          │
          │ Meanwhile (async):
          ▼
┌─────────────────────┐
│ Stripe Webhook      │ ──► checkout.session.completed
│ POST /webhooks/stripe│
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Webhook Handler     │ ──► Verify signature
│                     │     Extract subscription_id, customer_id
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Create subscription │ ──► INSERT INTO subscriptions
│ record              │     stripe_subscription_id, stripe_price_id
└─────────┬───────────┘
          │
          ▼
┌─────────────────────┐
│ Update user plan    │ ──► UPDATE users SET plan = 'pro'
│                     │     SET stripe_customer_id = '...'
└─────────────────────┘
```

### 10.2 Webhook Handler

```elixir
# apps/api/lib/unread_web/controllers/webhook_controller.ex

defmodule UnreadWeb.WebhookController do
  use UnreadWeb, :controller
  
  alias Unread.Billing

  def stripe(conn, _params) do
    payload = conn.assigns.raw_body
    signature = get_req_header(conn, "stripe-signature") |> List.first()
    
    case Stripe.Webhook.construct_event(payload, signature, webhook_secret()) do
      {:ok, event} ->
        handle_stripe_event(event)
        json(conn, %{received: true})
      
      {:error, _reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Invalid signature"})
    end
  end

  defp handle_stripe_event(%{type: "checkout.session.completed"} = event) do
    session = event.data.object
    
    Billing.handle_checkout_completed(%{
      customer_id: session.customer,
      subscription_id: session.subscription,
      user_email: session.customer_email
    })
  end

  defp handle_stripe_event(%{type: "customer.subscription.updated"} = event) do
    subscription = event.data.object
    
    Billing.handle_subscription_updated(%{
      subscription_id: subscription.id,
      status: subscription.status,
      current_period_start: subscription.current_period_start,
      current_period_end: subscription.current_period_end,
      cancel_at_period_end: subscription.cancel_at_period_end
    })
  end

  defp handle_stripe_event(%{type: "customer.subscription.deleted"} = event) do
    subscription = event.data.object
    
    Billing.handle_subscription_deleted(%{
      subscription_id: subscription.id
    })
  end

  defp handle_stripe_event(%{type: "invoice.payment_failed"} = event) do
    invoice = event.data.object
    
    Billing.handle_payment_failed(%{
      customer_id: invoice.customer,
      subscription_id: invoice.subscription,
      attempt_count: invoice.attempt_count
    })
  end

  defp handle_stripe_event(_event), do: :ok

  defp webhook_secret do
    Application.fetch_env!(:unread, :stripe)[:webhook_secret]
  end
end
```

### 10.3 Billing Context

```elixir
# apps/api/lib/unread/billing.ex

defmodule Unread.Billing do
  alias Unread.Repo
  alias Unread.Accounts
  alias Unread.Accounts.User
  alias Unread.Billing.Subscription

  @prices %{
    pro_monthly: "price_pro_monthly_12",
    pro_annual: "price_pro_annual_115",
    team_monthly: "price_team_monthly_22",
    team_annual: "price_team_annual_211"
  }

  @doc """
  Create a Stripe Checkout session for subscription.
  """
  def create_checkout_session(user, price_key) do
    price_id = @prices[price_key]
    
    Stripe.Checkout.Session.create(%{
      mode: "subscription",
      customer_email: user.email,
      customer: user.stripe_customer_id,
      line_items: [%{price: price_id, quantity: 1}],
      success_url: "#{base_url()}/app?checkout=success",
      cancel_url: "#{base_url()}/app/settings/billing?checkout=cancelled",
      subscription_data: %{
        metadata: %{user_id: user.id}
      }
    })
  end

  @doc """
  Create a Stripe Customer Portal session for subscription management.
  """
  def create_portal_session(user) do
    Stripe.BillingPortal.Session.create(%{
      customer: user.stripe_customer_id,
      return_url: "#{base_url()}/app/settings/billing"
    })
  end

  @doc """
  Handle checkout.session.completed webhook.
  """
  def handle_checkout_completed(params) do
    user = Accounts.get_user_by_email!(params.user_email)
    
    # Fetch full subscription from Stripe
    {:ok, stripe_sub} = Stripe.Subscription.retrieve(params.subscription_id)
    
    # Create local subscription record
    %Subscription{}
    |> Subscription.changeset(%{
      user_id: user.id,
      stripe_subscription_id: params.subscription_id,
      stripe_price_id: stripe_sub.items.data |> List.first() |> Map.get(:price) |> Map.get(:id),
      stripe_status: stripe_sub.status,
      current_period_start: DateTime.from_unix!(stripe_sub.current_period_start),
      current_period_end: DateTime.from_unix!(stripe_sub.current_period_end)
    })
    |> Repo.insert!()
    
    # Update user
    user
    |> User.changeset(%{
      plan: determine_plan(stripe_sub),
      stripe_customer_id: params.customer_id
    })
    |> Repo.update!()
  end

  @doc """
  Handle subscription updated (renewal, plan change, etc).
  """
  def handle_subscription_updated(params) do
    subscription = Repo.get_by!(Subscription, stripe_subscription_id: params.subscription_id)
    
    subscription
    |> Subscription.changeset(%{
      stripe_status: params.status,
      current_period_start: DateTime.from_unix!(params.current_period_start),
      current_period_end: DateTime.from_unix!(params.current_period_end),
      cancel_at_period_end: params.cancel_at_period_end
    })
    |> Repo.update!()
  end

  @doc """
  Handle subscription deleted (churned).
  """
  def handle_subscription_deleted(params) do
    subscription = Repo.get_by!(Subscription, stripe_subscription_id: params.subscription_id)
    user = Repo.get!(User, subscription.user_id)
    
    # Soft delete subscription
    subscription
    |> Subscription.changeset(%{canceled_at: DateTime.utc_now()})
    |> Repo.update!()
    
    # Downgrade user to free
    user
    |> User.changeset(%{plan: "free"})
    |> Repo.update!()
    
    # Track churn
    Unread.Analytics.track("churned", user.id, %{
      subscription_id: params.subscription_id,
      months_subscribed: calculate_months(subscription)
    })
  end

  defp determine_plan(stripe_sub) do
    price_id = stripe_sub.items.data |> List.first() |> Map.get(:price) |> Map.get(:id)
    
    cond do
      String.contains?(price_id, "team") -> "team"
      true -> "pro"
    end
  end

  defp base_url, do: Application.fetch_env!(:unread, UnreadWeb.Endpoint)[:url][:host]
end
```

### 10.4 Stripe Price Configuration

```
Products & Prices (Stripe Dashboard):

┌─────────────────────────────────────────────────────────────────────────────┐
│ Product: Unread Pro                                                         │
├─────────────────────────────────────────────────────────────────────────────┤
│ Price: price_pro_monthly_12                                                 │
│   - $12/month                                                               │
│   - Recurring: Monthly                                                      │
│   - Tax behavior: Exclusive                                                 │
├─────────────────────────────────────────────────────────────────────────────┤
│ Price: price_pro_annual_115                                                 │
│   - $115/year (~$9.58/month, 20% off)                                      │
│   - Recurring: Yearly                                                       │
│   - Tax behavior: Exclusive                                                 │
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│ Product: Unread Team                                                        │
├─────────────────────────────────────────────────────────────────────────────┤
│ Price: price_team_monthly_22                                                │
│   - $22/seat/month                                                          │
│   - Recurring: Monthly                                                      │
│   - Usage type: Licensed (per-seat)                                         │
├─────────────────────────────────────────────────────────────────────────────┤
│ Price: price_team_annual_211                                                │
│   - $211/seat/year (~$17.58/month, 20% off)                                │
│   - Recurring: Yearly                                                       │
│   - Usage type: Licensed (per-seat)                                         │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 11. Analytics

### 11.1 Analytics Strategy

**Primary Goals**:
1. Track user engagement and retention (activation, habit formation)
2. Monitor AI processing quality (confidence scores, retry rates)
3. Measure business metrics (conversion, churn, LTV)
4. Inform product decisions (feature usage, A/B tests)

**Tool Selection**: Self-hosted (Postgres-backed) for MVP, migrate to PostHog for scale.

### 11.2 Event Tracking Implementation

```elixir
# apps/api/lib/unread/analytics.ex

defmodule Unread.Analytics do
  alias Unread.Repo
  alias Unread.Analytics.Event
  import Ecto.Query

  @doc """
  Track an analytics event.
  """
  def track(event_name, user_id, properties \\ %{}, opts \\ []) do
    %Event{}
    |> Event.changeset(%{
      event_name: event_name,
      user_id: user_id,
      properties: properties,
      session_id: Keyword.get(opts, :session_id),
      device_type: Keyword.get(opts, :device_type),
      source: Keyword.get(opts, :source)
    })
    |> Repo.insert()
  end

  @doc """
  Calculate the "Unread Ratio" (North Star Metric).
  Percentage of captures processed without user click-through.
  """
  def unread_ratio(user_id, days \\ 30) do
    since = DateTime.add(DateTime.utc_now(), -days, :day)
    
    query = """
    SELECT 
      COUNT(*) as total,
      COUNT(*) FILTER (WHERE NOT clicked) as unread
    FROM (
      SELECT c.id,
        EXISTS (
          SELECT 1 FROM digests d
          WHERE d.user_id = $1
            AND c.id = ANY(d.clicked_capture_ids)
        ) as clicked
      FROM captures c
      WHERE c.user_id = $1
        AND c.processed_at IS NOT NULL
        AND c.processed_at > $2
    ) sub
    """
    
    {:ok, %{rows: [[total, unread]]}} = Repo.query(query, [user_id, since])
    
    if total > 0 do
      Float.round(unread / total * 100, 1)
    else
      nil
    end
  end

  @doc """
  Get digest open rate over time.
  """
  def digest_open_rate(user_id, days \\ 30) do
    since = DateTime.add(DateTime.utc_now(), -days, :day)
    
    from(d in "digests",
      where: d.user_id == ^user_id and d.sent_at > ^since,
      select: %{
        total: count(d.id),
        opened: count(d.opened_at)
      }
    )
    |> Repo.one()
    |> case do
      %{total: 0} -> nil
      %{total: t, opened: o} -> Float.round(o / t * 100, 1)
    end
  end
end
```

### 11.3 Event Definitions

```elixir
# apps/api/lib/unread/analytics/events.ex

defmodule Unread.Analytics.Events do
  @moduledoc """
  Centralized event definitions for analytics tracking.
  """

  # Capture Events
  @capture_events %{
    capture_created: %{
      description: "User saved a new piece of content",
      properties: [:content_type, :source, :tags_count, :urgent],
      triggers: ["capture_controller#create"]
    },
    capture_resurfaced: %{
      description: "User re-saved previously captured content",
      properties: [:original_age_days],
      triggers: ["capture_controller#create"]
    },
    capture_archived: %{
      description: "User archived a capture",
      properties: [:age_days, :was_digested],
      triggers: ["capture_controller#archive"]
    },
    capture_processing_completed: %{
      description: "AI processing finished for a capture",
      properties: [:model_used, :confidence, :processing_time_ms],
      triggers: ["process_capture_worker#perform"]
    },
    capture_processing_failed: %{
      description: "AI processing failed for a capture",
      properties: [:error_type, :retry_count],
      triggers: ["process_capture_worker#perform"]
    }
  }

  # Digest Events
  @digest_events %{
    digest_generated: %{
      description: "Daily digest was generated for user",
      properties: [:item_count, :categories_count],
      triggers: ["generate_digest_worker#perform"]
    },
    digest_sent: %{
      description: "Digest email was successfully sent",
      properties: [:item_count, :time_saved_minutes],
      triggers: ["send_digest_worker#perform"]
    },
    digest_opened: %{
      description: "User opened their digest email (tracking pixel)",
      properties: [:hours_after_send],
      triggers: ["tracking_controller#open"]
    },
    digest_link_clicked: %{
      description: "User clicked a link in their digest",
      properties: [:capture_id, :position_in_digest],
      triggers: ["tracking_controller#click"]
    }
  }

  # User Lifecycle Events
  @lifecycle_events %{
    user_signed_up: %{
      description: "New user created account",
      properties: [:auth_method, :referrer],
      triggers: ["auth_controller#create_session"]
    },
    onboarding_completed: %{
      description: "User completed onboarding flow",
      properties: [:topics_selected, :extension_installed],
      triggers: ["onboarding_live#complete"]
    },
    trial_started: %{
      description: "User started 14-day trial",
      properties: [],
      triggers: ["accounts#create_user"]
    },
    trial_ending_reminder: %{
      description: "Sent reminder about trial ending",
      properties: [:days_remaining],
      triggers: ["trial_reminder_worker#perform"]
    },
    trial_converted: %{
      description: "User converted from trial to paid",
      properties: [:plan, :price_id, :trial_captures_count],
      triggers: ["billing#handle_checkout_completed"]
    },
    churned: %{
      description: "User subscription was cancelled",
      properties: [:months_subscribed, :total_captures],
      triggers: ["billing#handle_subscription_deleted"]
    }
  }

  # Engagement Events
  @engagement_events %{
    dashboard_viewed: %{
      description: "User visited the dashboard",
      properties: [:captures_pending, :unread_ratio],
      triggers: ["dashboard_live#mount"]
    },
    search_performed: %{
      description: "User performed a semantic search",
      properties: [:query_length, :results_count],
      triggers: ["search_controller#search"]
    }
  }

  def all_events do
    Map.merge(@capture_events, @digest_events)
    |> Map.merge(@lifecycle_events)
    |> Map.merge(@engagement_events)
  end
end
```

---

## 12. Testing

### 12.1 Unit Tests (ExUnit)

#### Duplicate Detector Tests
```elixir
# apps/api/test/unread/captures/duplicate_detector_test.exs

defmodule Unread.Captures.DuplicateDetectorTest do
  use Unread.DataCase
  
  alias Unread.Captures.DuplicateDetector
  
  describe "check/3" do
    setup do
      user = insert(:user)
      {:ok, user: user}
    end
    
    test "returns :new for fresh URL", %{user: user} do
      {:ok, result} = DuplicateDetector.check(
        user.id,
        "https://example.com/article",
        "Some content here"
      )
      
      assert result.type == :new
      assert result.original == nil
    end
    
    test "returns :url_match for exact canonical URL", %{user: user} do
      existing = insert(:capture, user: user, canonical_url: "https://example.com/article")
      
      {:ok, result} = DuplicateDetector.check(
        user.id,
        "https://example.com/article?utm_source=twitter",
        "Different content"
      )
      
      assert result.type == :url_match
      assert result.original.id == existing.id
    end
    
    test "returns :content_match for similar content", %{user: user} do
      content = "This is a long article about machine learning and AI trends in 2026."
      existing = insert(:capture, 
        user: user, 
        canonical_url: "https://old-site.com/ml-article",
        content: content,
        content_hash: DuplicateDetector.compute_simhash(content)
      )
      
      similar_content = "This is a long article about machine learning and AI trends in 2026!"
      
      {:ok, result} = DuplicateDetector.check(
        user.id,
        "https://new-site.com/ml-article",
        similar_content
      )
      
      assert result.type == :content_match
      assert result.original.id == existing.id
    end
    
    test "ignores archived captures", %{user: user} do
      _archived = insert(:capture, 
        user: user, 
        canonical_url: "https://example.com/article",
        archived_at: DateTime.utc_now()
      )
      
      {:ok, result} = DuplicateDetector.check(
        user.id,
        "https://example.com/article",
        "Content"
      )
      
      assert result.type == :new
    end
  end
  
  describe "compute_simhash/1" do
    test "produces consistent hash for same content" do
      content = "Machine learning is transforming industries."
      
      hash1 = DuplicateDetector.compute_simhash(content)
      hash2 = DuplicateDetector.compute_simhash(content)
      
      assert hash1 == hash2
    end
    
    test "produces similar hashes for similar content" do
      content1 = "Machine learning is transforming industries worldwide."
      content2 = "Machine learning is transforming industries globally."
      
      hash1 = DuplicateDetector.compute_simhash(content1)
      hash2 = DuplicateDetector.compute_simhash(content2)
      
      # Hamming distance should be low for similar content
      hamming = hamming_distance(hash1, hash2)
      assert hamming < 10
    end
  end
end
```

#### Model Router Tests
```elixir
# apps/api/test/unread/processing/model_router_test.exs

defmodule Unread.Processing.ModelRouterTest do
  use Unread.DataCase
  
  alias Unread.Processing.ModelRouter
  
  describe "select_model/1" do
    test "selects Sonnet for simple article" do
      capture = build(:capture, content_type: "article", content: String.duplicate("word ", 1000))
      
      {:ok, model} = ModelRouter.select_model(capture)
      
      assert model == "claude-sonnet-4-5-20250929"
    end
    
    test "selects Opus for code content" do
      capture = build(:capture, content_type: "code")
      
      {:ok, model} = ModelRouter.select_model(capture)
      
      assert model == "claude-opus-4-5-20251101"
    end
    
    test "selects Opus for long-form content (>5000 words)" do
      capture = build(:capture, content: String.duplicate("word ", 6000))
      
      {:ok, model} = ModelRouter.select_model(capture)
      
      assert model == "claude-opus-4-5-20251101"
    end
    
    test "selects Opus for multi-document synthesis (>5 captures)" do
      captures = Enum.map(1..6, fn _ -> build(:capture) end)
      
      {:ok, model} = ModelRouter.select_model(captures)
      
      assert model == "claude-opus-4-5-20251101"
    end
  end
end
```

#### Rate Limiter Tests
```elixir
# apps/api/test/unread_web/plugs/rate_limit_plug_test.exs

defmodule UnreadWeb.Plugs.RateLimitPlugTest do
  use UnreadWeb.ConnCase
  
  alias UnreadWeb.Plugs.RateLimitPlug
  
  setup do
    user = insert(:user, plan: "trial")
    conn = build_conn() |> assign(:current_user, user)
    {:ok, conn: conn, user: user}
  end
  
  test "allows requests within burst limit", %{conn: conn} do
    # First 50 requests should pass
    for _ <- 1..50 do
      conn = RateLimitPlug.call(conn, [])
      refute conn.halted
    end
  end
  
  test "queues requests exceeding burst limit", %{conn: conn} do
    # Exhaust burst limit
    for _ <- 1..50 do
      RateLimitPlug.call(conn, [])
    end
    
    # 51st request should be queued, not rejected
    result = RateLimitPlug.call(conn, [])
    
    refute result.halted
    assert result.assigns[:rate_limited] == :queued
    assert get_resp_header(result, "x-ratelimit-queued") == ["true"]
  end
  
  test "applies plan multiplier for pro users", %{conn: conn, user: user} do
    user = %{user | plan: "pro"}
    conn = assign(conn, :current_user, user)
    
    # Pro users get 2x burst limit (100)
    for _ <- 1..100 do
      conn = RateLimitPlug.call(conn, [])
      refute conn.halted
    end
  end
end
```

### 12.2 Integration Tests

#### Capture API Tests
```elixir
# apps/api/test/unread_web/controllers/api/capture_controller_test.exs

defmodule UnreadWeb.API.CaptureControllerTest do
  use UnreadWeb.ConnCase
  
  setup %{conn: conn} do
    user = insert(:user)
    token = create_api_token(user)
    
    conn = conn
    |> put_req_header("authorization", "Bearer #{token}")
    |> put_req_header("content-type", "application/json")
    
    {:ok, conn: conn, user: user}
  end
  
  describe "POST /api/v1/captures" do
    test "creates capture with valid params", %{conn: conn} do
      params = %{
        url: "https://example.com/article?utm_source=test",
        title: "Test Article",
        content: "This is the article content.",
        content_type: "article"
      }
      
      conn = post(conn, ~p"/api/v1/captures", params)
      
      assert %{
        "id" => id,
        "status" => "queued",
        "message" => "We'll read this tonight."
      } = json_response(conn, 201)
      
      assert id =~ ~r/^[0-9a-f-]+$/
      
      # Verify capture was created
      capture = Repo.get!(Unread.Captures.Capture, id)
      assert capture.canonical_url == "https://example.com/article"  # UTM stripped
    end
    
    test "returns resurfaced status for duplicate URL", %{conn: conn, user: user} do
      existing = insert(:capture, 
        user: user, 
        canonical_url: "https://example.com/article",
        inserted_at: ~U[2025-12-01 00:00:00Z]
      )
      
      params = %{
        url: "https://example.com/article",
        title: "Same Article",
        content: "Different content"
      }
      
      conn = post(conn, ~p"/api/v1/captures", params)
      
      assert %{
        "id" => id,
        "status" => "resurfaced",
        "message" => message,
        "duplicate" => %{"original_id" => original_id}
      } = json_response(conn, 200)
      
      assert id == existing.id
      assert original_id == existing.id
      assert message =~ "December"
    end
    
    test "returns 401 without auth token", %{conn: conn} do
      conn = conn
      |> delete_req_header("authorization")
      |> post(~p"/api/v1/captures", %{url: "https://example.com"})
      
      assert json_response(conn, 401)["error"] == "unauthorized"
    end
  end
end
```

#### Digest Generation Tests
```elixir
# apps/api/test/unread/workers/generate_digest_worker_test.exs

defmodule Unread.Workers.GenerateDigestWorkerTest do
  use Unread.DataCase
  use Oban.Testing, repo: Unread.Repo
  
  alias Unread.Workers.GenerateDigestWorker
  
  setup do
    user = insert(:user, timezone: "America/New_York", digest_time: ~T[06:00:00])
    {:ok, user: user}
  end
  
  test "generates digest for user with undigested captures", %{user: user} do
    # Create processed but undigested captures
    insert_list(5, :capture, 
      user: user, 
      processed_at: DateTime.utc_now(),
      digested_at: nil,
      summary: "Test summary"
    )
    
    # Run worker
    assert :ok = perform_job(GenerateDigestWorker, %{timezone_bucket: "America/New_York"})
    
    # Verify digest was created
    digest = Repo.get_by!(Unread.Digests.Digest, user_id: user.id)
    assert digest.item_count == 5
    
    # Verify captures were marked as digested
    undigested = Unread.Captures.list_undigested_captures(user.id)
    assert length(undigested) == 0
    
    # Verify email job was scheduled
    assert_enqueued(worker: Unread.Workers.SendDigestWorker, args: %{digest_id: digest.id})
  end
  
  test "skips users with no undigested captures", %{user: user} do
    # User has no captures
    
    assert :ok = perform_job(GenerateDigestWorker, %{timezone_bucket: "America/New_York"})
    
    # No digest should be created
    refute Repo.get_by(Unread.Digests.Digest, user_id: user.id)
  end
end
```

### 12.3 E2E Tests (Playwright)

#### Onboarding Flow
```typescript
// apps/api/test/e2e/onboarding.spec.ts

import { test, expect } from '@playwright/test';

test.describe('Onboarding Flow', () => {
  test('completes full onboarding journey', async ({ page }) => {
    // Step 1: Landing page
    await page.goto('/');
    await expect(page.getByRole('heading', { name: /You don't read/i })).toBeVisible();
    
    await page.getByRole('link', { name: /Start your 14-day trial/i }).click();
    
    // Step 2: Signup
    await expect(page).toHaveURL('/signup');
    
    await page.getByLabel('Email').fill('test@example.com');
    await page.getByLabel('Password').fill('securepassword123');
    await page.getByRole('button', { name: /Create account/i }).click();
    
    // Step 3: Topic selection
    await expect(page).toHaveURL('/onboarding/topics');
    await expect(page.getByText(/What do you pretend to read/i)).toBeVisible();
    
    await page.getByLabel('AI/ML').check();
    await page.getByLabel('Frontend').check();
    await page.getByRole('button', { name: /Continue/i }).click();
    
    // Step 4: Synthetic digest preview
    await expect(page).toHaveURL('/onboarding/preview');
    await expect(page.getByText(/Here's a sample/i)).toBeVisible();
    
    // Wait for digest to generate (mocked in test)
    await expect(page.getByTestId('digest-preview')).toBeVisible({ timeout: 10000 });
    
    await page.getByRole('button', { name: /Continue/i }).click();
    
    // Step 5: Extension install prompt
    await expect(page).toHaveURL('/onboarding/extension');
    await expect(page.getByText(/Add to Chrome/i)).toBeVisible();
    
    // Skip extension for test
    await page.getByRole('button', { name: /Skip for now/i }).click();
    
    // Step 6: Dashboard
    await expect(page).toHaveURL('/app');
    await expect(page.getByText(/Welcome to Unread/i)).toBeVisible();
  });
  
  test('shows trial days remaining in header', async ({ page }) => {
    // Login as trial user
    await loginAsTrialUser(page);
    
    await page.goto('/app');
    
    await expect(page.getByText(/13 days left/i)).toBeVisible();
  });
});
```

#### Capture Flow (Extension Simulation)
```typescript
// apps/api/test/e2e/capture.spec.ts

import { test, expect } from '@playwright/test';

test.describe('Capture Flow', () => {
  test.beforeEach(async ({ page }) => {
    await loginAsUser(page);
  });
  
  test('captures article via API simulation', async ({ page, request }) => {
    const token = await getApiToken(page);
    
    // Simulate extension capture
    const response = await request.post('/api/v1/captures', {
      headers: { Authorization: `Bearer ${token}` },
      data: {
        url: 'https://example.com/test-article',
        title: 'Test Article Title',
        content: 'This is the article content for testing purposes.',
        content_type: 'article'
      }
    });
    
    expect(response.ok()).toBeTruthy();
    const data = await response.json();
    expect(data.status).toBe('queued');
    
    // Verify capture appears in dashboard
    await page.goto('/app');
    await expect(page.getByText('Test Article Title')).toBeVisible();
    await expect(page.getByText(/Processing/i)).toBeVisible();
  });
  
  test('shows resurfaced message for duplicate', async ({ page, request }) => {
    const token = await getApiToken(page);
    
    // First capture
    await request.post('/api/v1/captures', {
      headers: { Authorization: `Bearer ${token}` },
      data: { url: 'https://example.com/duplicate-test', title: 'First Save' }
    });
    
    // Duplicate capture
    const response = await request.post('/api/v1/captures', {
      headers: { Authorization: `Bearer ${token}` },
      data: { url: 'https://example.com/duplicate-test', title: 'Second Save' }
    });
    
    const data = await response.json();
    expect(data.status).toBe('resurfaced');
    expect(data.message).toContain('Moved to top');
  });
});
```

#### Billing Flow
```typescript
// apps/api/test/e2e/billing.spec.ts

import { test, expect } from '@playwright/test';

test.describe('Billing Flow', () => {
  test('trial user sees upgrade prompt after trial ends', async ({ page }) => {
    await loginAsExpiredTrialUser(page);
    
    await page.goto('/app');
    
    // Should see upgrade modal
    await expect(page.getByRole('dialog')).toBeVisible();
    await expect(page.getByText(/Your trial has ended/i)).toBeVisible();
    await expect(page.getByText(/47 unread articles waiting/i)).toBeVisible();
    
    // Pro features should be blocked
    await page.goto('/app/digests');
    await expect(page.getByText(/Upgrade to access/i)).toBeVisible();
  });
  
  test('redirects to Stripe checkout on upgrade click', async ({ page }) => {
    await loginAsExpiredTrialUser(page);
    
    await page.goto('/app/settings/billing');
    await page.getByRole('button', { name: /Upgrade to Pro/i }).click();
    
    // Should redirect to Stripe (mocked in test to verify redirect URL)
    await expect(page).toHaveURL(/checkout\.stripe\.com/);
  });
});
```

---

## Appendix A: API Reference

### Capture Endpoints

```yaml
# OpenAPI 3.0 Specification (excerpt)

paths:
  /api/v1/captures:
    post:
      summary: Create a new capture
      security:
        - bearerAuth: []
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required:
                - url
              properties:
                url:
                  type: string
                  format: uri
                  description: URL of the content to capture
                title:
                  type: string
                  description: Page title
                content:
                  type: string
                  description: Extracted DOM content
                content_type:
                  type: string
                  enum: [article, code, thread, image, unknown]
                tags:
                  type: array
                  items:
                    type: string
                urgent:
                  type: boolean
                  default: false
      responses:
        '201':
          description: Capture created successfully
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/CaptureResponse'
        '200':
          description: Duplicate detected (resurfaced)
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ResurfacedResponse'
        '429':
          description: Rate limited
          
    get:
      summary: List user's captures
      security:
        - bearerAuth: []
      parameters:
        - name: page
          in: query
          schema:
            type: integer
            default: 1
        - name: per_page
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: status
          in: query
          schema:
            type: string
            enum: [pending, processed, archived]
      responses:
        '200':
          description: List of captures
          content:
            application/json:
              schema:
                type: object
                properties:
                  data:
                    type: array
                    items:
                      $ref: '#/components/schemas/Capture'
                  meta:
                    $ref: '#/components/schemas/PaginationMeta'

components:
  schemas:
    CaptureResponse:
      type: object
      properties:
        id:
          type: string
          format: uuid
        status:
          type: string
          enum: [queued, processing]
        message:
          type: string
        estimated_processing:
          type: string
          
    ResurfacedResponse:
      type: object
      properties:
        id:
          type: string
          format: uuid
        status:
          type: string
          enum: [resurfaced, similar]
        message:
          type: string
        duplicate:
          type: object
          properties:
            original_id:
              type: string
              format: uuid
            saved_at:
              type: string
              format: date-time
              
    Capture:
      type: object
      properties:
        id:
          type: string
          format: uuid
        url:
          type: string
          format: uri
        title:
          type: string
        summary:
          type: string
          nullable: true
        summary_confidence:
          type: number
          nullable: true
        content_type:
          type: string
        tags:
          type: array
          items:
            type: string
        processed_at:
          type: string
          format: date-time
          nullable: true
        created_at:
          type: string
          format: date-time
```

---

## Appendix B: Environment Variables

```bash
# .envrc.example

# Core
export SECRET_KEY_BASE="generate-with-mix-phx-gen-secret"
export PHX_HOST="api.tryunread.com"
export DATABASE_URL="postgres://user:pass@localhost:5432/unread_dev"
export REDIS_URL="redis://localhost:6379"

# AI Services
export ANTHROPIC_API_KEY="sk-ant-..."
export VOYAGE_API_KEY="voy-..."

# Email
export RESEND_API_KEY="re_..."
export FROM_EMAIL="digest@tryunread.com"

# Billing
export STRIPE_SECRET_KEY="sk_test_..."
export STRIPE_WEBHOOK_SECRET="whsec_..."
export STRIPE_PRICE_PRO_MONTHLY="price_..."
export STRIPE_PRICE_PRO_ANNUAL="price_..."

# Analytics (optional)
export POSTHOG_API_KEY="phc_..."

# Development
export MIX_ENV="dev"
export OBAN_QUEUES="default,5;processing,10;digests,3;emails,3"
```

---

## Appendix C: Deployment Checklist

### Pre-Launch (MVP)
- [ ] Fly.io app created with PostgreSQL
- [ ] pgvector extension enabled
- [ ] Redis provisioned for rate limiting
- [ ] Stripe products/prices configured
- [ ] Resend domain verified (tryunread.com)
- [ ] SSL certificates provisioned
- [ ] Chrome extension submitted for review
- [ ] Error monitoring (Sentry) configured
- [ ] Oban cron jobs scheduled
- [ ] Database migrations run
- [ ] Seed data for synthetic "Day 0" digest

### Post-Launch Monitoring
- [ ] Digest delivery rate (target: >99%)
- [ ] AI processing success rate (target: >95%)
- [ ] Email open rate (target: >45%)
- [ ] Trial conversion (target: >8%)
- [ ] p95 API latency (target: <200ms)
- [ ] Error rate (target: <1%)