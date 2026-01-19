Let me get more details from the middle sections of the technical spec:Now I have a comprehensive understanding of both specifications. Let me create the detailed implementation plan.

<brainstorming>

## Analysis Summary

**Core Application**: "Unread" - an AI-powered read-later service that summarizes captured content and delivers daily email digests.

**Tech Stack**:
- **Backend**: Elixir/Phoenix with Oban job queue
- **Database**: PostgreSQL + pgvector for embeddings + Redis for rate limiting
- **Extension**: TypeScript/React browser extension (Manifest V3)
- **Email**: React Email + Resend
- **AI**: Anthropic Claude (Sonnet/Opus) + Voyage embeddings
- **Payments**: Stripe with reverse-trial model
- **Deployment**: Fly.io

**Key Architecture Decisions**:
1. Monorepo structure with `apps/api`, `apps/extension`, `packages/emails`
2. Phoenix contexts for domain separation (Accounts, Captures, Processing, Digests, Billing)
3. Oban for background job processing (capture processing, digest generation, email sending)
4. LiveView for dashboard with real-time updates via PubSub
5. JWT auth for API/extension, session-based for web
6. Plan-based feature gating (trial → free → pro → team)

**Implementation Priority Order**:
1. **Foundation**: Project scaffold, config, database schema
2. **Core Domain**: Accounts, Captures contexts
3. **Auth**: Session + JWT + OAuth
4. **API Layer**: Capture endpoints, rate limiting
5. **Processing**: AI summarization, embedding generation
6. **Digests**: Generation, scheduling, email rendering
7. **Frontend**: LiveView dashboard, extension popup
8. **Billing**: Stripe integration, webhooks
9. **Polish**: Error handling, testing, observability

**Complexity Considerations**:
- Timezone handling for 6 AM local delivery
- Duplicate detection (URL canonicalization + SimHash)
- Model routing based on content complexity
- Graceful degradation for low-confidence summaries
- Offline queue with Background Sync API
- Rate limiting with queue overflow (not rejection)

**Breaking into Steps**:
Each step should be ~10-15 files max, atomic, and build on previous steps. I'll organize by Phoenix context first, then layer in extension and email components.

</brainstorming>

---

# Implementation Plan

## Phase 1: Project Foundation

- [ ] Step 1: Initialize Phoenix project and monorepo structure
  - **Task**: Create the Elixir/Phoenix application with proper umbrella structure, configure Mix dependencies (Oban, Ecto, Swoosh, etc.), set up basic directory layout matching the monorepo spec.
  - **Files**:
    - `mix.exs`: Root mix file with umbrella config
    - `apps/api/mix.exs`: Phoenix app dependencies
    - `apps/api/config/config.exs`: Base configuration
    - `apps/api/config/dev.exs`: Development config
    - `apps/api/config/test.exs`: Test config
    - `apps/api/config/prod.exs`: Production config
    - `apps/api/config/runtime.exs`: Runtime config for env vars
    - `apps/api/lib/unread/application.ex`: OTP application
    - `apps/api/lib/unread/repo.ex`: Ecto repo
    - `apps/api/lib/unread_web.ex`: Web module
    - `apps/api/lib/unread_web/endpoint.ex`: Phoenix endpoint
    - `apps/api/lib/unread_web/router.ex`: Initial router skeleton
    - `.formatter.exs`: Elixir formatter config
  - **Step Dependencies**: None
  - **User Instructions**: Run `mix deps.get` and `mix ecto.create` after this step

- [ ] Step 2: Configure Oban job queue and telemetry
  - **Task**: Set up Oban for background job processing with queues for processing, digests, and emails. Configure telemetry for observability.
  - **Files**:
    - `apps/api/lib/unread/application.ex`: Update to start Oban
    - `apps/api/config/config.exs`: Add Oban configuration
    - `apps/api/config/runtime.exs`: Add Oban queue config from env
    - `apps/api/lib/unread_web/telemetry.ex`: Telemetry setup
    - `apps/api/priv/repo/migrations/00000000000001_add_oban_jobs_table.exs`: Oban migration
  - **Step Dependencies**: Step 1
  - **User Instructions**: Run `mix ecto.migrate` after this step

- [ ] Step 3: Initialize browser extension project structure
  - **Task**: Create TypeScript browser extension scaffold with Manifest V3, React, Vite bundling, and directory structure for popup, content scripts, and background worker.
  - **Files**:
    - `apps/extension/package.json`: NPM dependencies
    - `apps/extension/tsconfig.json`: TypeScript config
    - `apps/extension/vite.config.ts`: Vite bundler config
    - `apps/extension/src/manifest.json`: Chrome extension manifest
    - `apps/extension/src/popup/index.html`: Popup HTML
    - `apps/extension/src/popup/index.tsx`: Popup entry point
    - `apps/extension/src/background/service-worker.ts`: Service worker skeleton
    - `apps/extension/src/content/content-script.ts`: Content script skeleton
    - `apps/extension/src/lib/api-client.ts`: API client skeleton
    - `apps/extension/src/lib/storage.ts`: Chrome storage utilities
    - `apps/extension/tailwind.config.js`: Tailwind config
    - `apps/extension/postcss.config.js`: PostCSS config
  - **Step Dependencies**: None
  - **User Instructions**: Run `cd apps/extension && npm install` after this step

- [ ] Step 4: Initialize React Email package
  - **Task**: Set up React Email package for digest and transactional email templates with shared components.
  - **Files**:
    - `packages/emails/package.json`: NPM dependencies
    - `packages/emails/tsconfig.json`: TypeScript config
    - `packages/emails/src/index.ts`: Package exports
    - `packages/emails/src/styles.ts`: Shared email styles
    - `packages/emails/src/components/index.ts`: Component exports
    - `packages/emails/src/templates/index.ts`: Template exports
  - **Step Dependencies**: None
  - **User Instructions**: Run `cd packages/emails && npm install` after this step

## Phase 2: Database Schema

- [ ] Step 5: Create users table migration and schema
  - **Task**: Create the users table with fields for email, password, preferences (digest_time, timezone), billing state (plan, trial_ends_at, stripe_customer_id), and OAuth (google_id).
  - **Files**:
    - `apps/api/priv/repo/migrations/00000000000002_create_users.exs`: Migration
    - `apps/api/lib/unread/accounts/user.ex`: User Ecto schema
    - `apps/api/lib/unread/accounts.ex`: Accounts context skeleton
  - **Step Dependencies**: Step 2
  - **User Instructions**: Run `mix ecto.migrate`

- [ ] Step 6: Create captures table with pgvector
  - **Task**: Create captures table with URL, content, AI processing fields (summary, confidence, embedding), and state fields. Enable pgvector extension for embedding storage.
  - **Files**:
    - `apps/api/priv/repo/migrations/00000000000003_enable_pgvector.exs`: Enable vector extension
    - `apps/api/priv/repo/migrations/00000000000004_create_captures.exs`: Captures migration
    - `apps/api/lib/unread/captures/capture.ex`: Capture Ecto schema
    - `apps/api/lib/unread/captures.ex`: Captures context skeleton
  - **Step Dependencies**: Step 5
  - **User Instructions**: Run `mix ecto.migrate`

- [ ] Step 7: Create tags and captures_tags junction table
  - **Task**: Create tags table (user-defined and AI-generated) and many-to-many junction table with captures.
  - **Files**:
    - `apps/api/priv/repo/migrations/00000000000005_create_tags.exs`: Tags migration
    - `apps/api/lib/unread/captures/tag.ex`: Tag Ecto schema
    - `apps/api/lib/unread/captures/capture.ex`: Update with tag association
  - **Step Dependencies**: Step 6
  - **User Instructions**: Run `mix ecto.migrate`

- [ ] Step 8: Create digests table
  - **Task**: Create digests table with groups (JSONB), delivery scheduling, and tracking fields (opened_at, clicked_capture_ids).
  - **Files**:
    - `apps/api/priv/repo/migrations/00000000000006_create_digests.exs`: Migration
    - `apps/api/lib/unread/digests/digest.ex`: Digest Ecto schema
    - `apps/api/lib/unread/digests.ex`: Digests context skeleton
  - **Step Dependencies**: Step 6
  - **User Instructions**: Run `mix ecto.migrate`

- [ ] Step 9: Create subscriptions and analytics_events tables
  - **Task**: Create subscriptions table for Stripe billing state and analytics_events table for event tracking.
  - **Files**:
    - `apps/api/priv/repo/migrations/00000000000007_create_subscriptions.exs`: Subscriptions migration
    - `apps/api/priv/repo/migrations/00000000000008_create_analytics_events.exs`: Analytics migration
    - `apps/api/lib/unread/billing/subscription.ex`: Subscription schema
    - `apps/api/lib/unread/billing.ex`: Billing context skeleton
    - `apps/api/lib/unread/analytics/event.ex`: Event schema
    - `apps/api/lib/unread/analytics.ex`: Analytics context skeleton
  - **Step Dependencies**: Step 5
  - **User Instructions**: Run `mix ecto.migrate`

## Phase 3: Authentication System

- [ ] Step 10: Implement user registration and password authentication
  - **Task**: Implement user registration with email/password, password hashing with Argon2, email verification tokens, and session-based authentication.
  - **Files**:
    - `apps/api/lib/unread/accounts.ex`: Add registration and auth functions
    - `apps/api/lib/unread/accounts/user.ex`: Add password changeset, validation
    - `apps/api/lib/unread/accounts/user_token.ex`: Token schema for sessions/verification
    - `apps/api/priv/repo/migrations/00000000000009_create_user_tokens.exs`: Tokens table
    - `apps/api/lib/unread_web/controllers/auth_controller.ex`: Auth controller
    - `apps/api/lib/unread_web/plugs/auth_plug.ex`: Session auth plug
  - **Step Dependencies**: Step 5
  - **User Instructions**: Run `mix ecto.migrate`

- [ ] Step 11: Implement JWT authentication for API/extension
  - **Task**: Add JWT-based authentication using Guardian for API endpoints and browser extension, with token generation and validation.
  - **Files**:
    - `apps/api/lib/unread/guardian.ex`: Guardian configuration
    - `apps/api/lib/unread_web/plugs/api_auth_plug.ex`: JWT auth plug
    - `apps/api/lib/unread_web/controllers/api/auth_controller.ex`: API auth endpoints
    - `apps/api/config/config.exs`: Guardian config
    - `apps/api/config/runtime.exs`: JWT secret from env
  - **Step Dependencies**: Step 10
  - **User Instructions**: None

- [ ] Step 12: Implement Google OAuth authentication
  - **Task**: Add Google OAuth2 flow for single sign-on, handling callback, user creation/linking, and session establishment.
  - **Files**:
    - `apps/api/lib/unread/accounts/oauth.ex`: OAuth user lookup/creation
    - `apps/api/lib/unread_web/controllers/auth_controller.ex`: Add OAuth routes
    - `apps/api/config/runtime.exs`: Google OAuth credentials
  - **Step Dependencies**: Step 10
  - **User Instructions**: Set up Google OAuth credentials in Google Cloud Console and add to environment variables

- [ ] Step 13: Implement plan-based authorization
  - **Task**: Create plan gate plug that enforces feature access based on user's subscription plan (trial/free/pro/team) with appropriate error messages.
  - **Files**:
    - `apps/api/lib/unread_web/plugs/plan_gate_plug.ex`: Plan gating plug
    - `apps/api/lib/unread_web/plugs/require_auth_plug.ex`: Require auth plug
    - `apps/api/lib/unread_web/controllers/fallback_controller.ex`: Error handling
    - `apps/api/lib/unread/billing.ex`: Add plan checking functions
  - **Step Dependencies**: Step 10, Step 9
  - **User Instructions**: None

## Phase 4: Capture System

- [ ] Step 14: Implement URL canonicalization and duplicate detection
  - **Task**: Create URL canonicalizer (strip tracking params, normalize) and duplicate detector using canonical URL matching and SimHash for content similarity.
  - **Files**:
    - `apps/api/lib/unread/captures/url_canonicalizer.ex`: URL normalization
    - `apps/api/lib/unread/captures/duplicate_detector.ex`: Duplicate detection logic
    - `apps/api/test/unread/captures/url_canonicalizer_test.exs`: Unit tests
    - `apps/api/test/unread/captures/duplicate_detector_test.exs`: Unit tests
  - **Step Dependencies**: Step 6
  - **User Instructions**: None

- [ ] Step 15: Implement captures context CRUD operations
  - **Task**: Complete the Captures context with create, list, archive, resurface, and search functions including embedding-based semantic search.
  - **Files**:
    - `apps/api/lib/unread/captures.ex`: Full context implementation
    - `apps/api/lib/unread/captures/capture.ex`: Complete changeset validations
    - `apps/api/test/unread/captures_test.exs`: Context tests
  - **Step Dependencies**: Step 14
  - **User Instructions**: None

- [ ] Step 16: Implement rate limiting with Hammer
  - **Task**: Set up rate limiting using Hammer with Redis backend, implementing token bucket (50 burst, 200/day) with graceful queue overflow instead of rejection.
  - **Files**:
    - `apps/api/lib/unread_web/plugs/rate_limit_plug.ex`: Rate limit plug
    - `apps/api/config/config.exs`: Hammer configuration
    - `apps/api/config/runtime.exs`: Redis URL from env
    - `apps/api/test/unread_web/plugs/rate_limit_plug_test.exs`: Plug tests
  - **Step Dependencies**: Step 13
  - **User Instructions**: Ensure Redis is running locally or configure REDIS_URL

- [ ] Step 17: Create capture API endpoints
  - **Task**: Implement REST API endpoints for captures: create (POST), list (GET), show (GET), delete (DELETE), archive (POST), and update tags (POST).
  - **Files**:
    - `apps/api/lib/unread_web/controllers/api/capture_controller.ex`: Controller
    - `apps/api/lib/unread_web/views/api/capture_json.ex`: JSON view
    - `apps/api/lib/unread_web/router.ex`: Add API routes
    - `apps/api/test/unread_web/controllers/api/capture_controller_test.exs`: Tests
  - **Step Dependencies**: Step 15, Step 16
  - **User Instructions**: None

## Phase 5: AI Processing Pipeline

- [ ] Step 18: Create Anthropic API client
  - **Task**: Implement HTTP client for Anthropic Claude API with support for both Sonnet and Opus models, including JSON response parsing and error handling.
  - **Files**:
    - `apps/api/lib/unread/processing/anthropic_client.ex`: API client
    - `apps/api/lib/unread/processing/model_router.ex`: Model selection logic
    - `apps/api/config/runtime.exs`: API key config
    - `apps/api/test/unread/processing/model_router_test.exs`: Router tests
  - **Step Dependencies**: Step 1
  - **User Instructions**: Set ANTHROPIC_API_KEY environment variable

- [ ] Step 19: Create Voyage API client for embeddings
  - **Task**: Implement HTTP client for Voyage AI API to generate embeddings with proper vector formatting for pgvector storage.
  - **Files**:
    - `apps/api/lib/unread/processing/voyage_client.ex`: API client
    - `apps/api/lib/unread/processing/embedder.ex`: Embedding generation logic
    - `apps/api/config/runtime.exs`: Voyage API key config
    - `apps/api/test/unread/processing/embedder_test.exs`: Tests with mocked responses
  - **Step Dependencies**: Step 1
  - **User Instructions**: Set VOYAGE_API_KEY environment variable

- [ ] Step 20: Implement summarization with confidence scoring
  - **Task**: Create summarizer module with Smart Brevity prompting, JSON response parsing, confidence scoring from log probabilities, and fallback to key quotes extraction.
  - **Files**:
    - `apps/api/lib/unread/processing/summarizer.ex`: Summarization logic
    - `apps/api/lib/unread/processing/confidence_scorer.ex`: Confidence calculation
    - `apps/api/lib/unread/processing/quote_extractor.ex`: Extractive fallback
    - `apps/api/lib/unread/processing.ex`: Processing context module
    - `apps/api/test/unread/processing/summarizer_test.exs`: Tests
  - **Step Dependencies**: Step 18
  - **User Instructions**: None

- [ ] Step 21: Create ProcessCaptureWorker
  - **Task**: Implement Oban worker that processes captures: selects model, generates summary, generates embedding, handles failures with retry logic and fallbacks.
  - **Files**:
    - `apps/api/lib/unread/workers/process_capture_worker.ex`: Worker implementation
    - `apps/api/lib/unread/captures.ex`: Add update_capture function
    - `apps/api/test/unread/workers/process_capture_worker_test.exs`: Worker tests
  - **Step Dependencies**: Step 20, Step 19, Step 15
  - **User Instructions**: None

## Phase 6: Digest System

- [ ] Step 22: Implement digest grouping with AI categorization
  - **Task**: Create grouper module that uses Claude to categorize captures into thematic groups (2-5 categories) and select the "Top Story" for each digest.
  - **Files**:
    - `apps/api/lib/unread/digests/grouper.ex`: AI categorization logic
    - `apps/api/lib/unread/digests.ex`: Digests context functions
    - `apps/api/test/unread/digests/grouper_test.exs`: Tests with mocked AI
  - **Step Dependencies**: Step 18, Step 8
  - **User Instructions**: None

- [ ] Step 23: Implement timezone-aware digest scheduling
  - **Task**: Create digest generation worker with Oban cron scheduling by timezone buckets, calculating 6 AM local delivery time for each user.
  - **Files**:
    - `apps/api/lib/unread/workers/generate_digest_worker.ex`: Worker
    - `apps/api/lib/unread/accounts.ex`: Add timezone bucket queries
    - `apps/api/config/config.exs`: Oban cron configuration
    - `apps/api/test/unread/workers/generate_digest_worker_test.exs`: Tests
  - **Step Dependencies**: Step 22
  - **User Instructions**: None

- [ ] Step 24: Create digest email template with React Email
  - **Task**: Build the main digest email template using React Email with TopStoryCard, CategorySection components, stats footer, and tracking pixel.
  - **Files**:
    - `packages/emails/src/templates/DigestEmail.tsx`: Main template
    - `packages/emails/src/components/TopStoryCard.tsx`: Featured story card
    - `packages/emails/src/components/CategorySection.tsx`: Category group
    - `packages/emails/src/components/DigestItem.tsx`: Individual item card
    - `packages/emails/src/components/Footer.tsx`: Email footer
    - `packages/emails/src/components/Header.tsx`: Email header
  - **Step Dependencies**: Step 4
  - **User Instructions**: None

- [ ] Step 25: Implement email sending with Resend
  - **Task**: Create mailer module using Swoosh with Resend adapter, including digest email rendering, transactional emails (welcome, trial ending), and delivery tracking.
  - **Files**:
    - `apps/api/lib/unread/mailer.ex`: Swoosh mailer
    - `apps/api/lib/unread/mailer/digest_email.ex`: Digest email builder
    - `apps/api/lib/unread/mailer/transactional_email.ex`: Other emails
    - `apps/api/lib/unread/workers/send_digest_worker.ex`: Send worker
    - `apps/api/config/runtime.exs`: Resend API key
  - **Step Dependencies**: Step 24
  - **User Instructions**: Set RESEND_API_KEY environment variable and verify domain

- [ ] Step 26: Implement email tracking (opens and clicks)
  - **Task**: Create tracking controller with pixel endpoint for opens and redirect endpoint for clicks, updating digest records with tracking data.
  - **Files**:
    - `apps/api/lib/unread_web/controllers/tracking_controller.ex`: Tracking endpoints
    - `apps/api/lib/unread/digests.ex`: Add tracking functions
    - `apps/api/lib/unread_web/router.ex`: Add tracking routes
    - `apps/api/test/unread_web/controllers/tracking_controller_test.exs`: Tests
  - **Step Dependencies**: Step 25
  - **User Instructions**: None

## Phase 7: LiveView Dashboard

- [ ] Step 27: Create dashboard layout and shared components
  - **Task**: Build the main LiveView layout with navigation, header, dark mode support, and shared function components (stats_card, content_type_badge, etc.).
  - **Files**:
    - `apps/api/lib/unread_web/components/layouts.ex`: Layout components
    - `apps/api/lib/unread_web/components/layouts/root.html.heex`: Root layout
    - `apps/api/lib/unread_web/components/layouts/app.html.heex`: App layout
    - `apps/api/lib/unread_web/components/core_components.ex`: Shared components
    - `apps/api/assets/css/app.css`: Tailwind styles
    - `apps/api/assets/tailwind.config.js`: Tailwind config
  - **Step Dependencies**: Step 1
  - **User Instructions**: None

- [ ] Step 28: Implement DashboardLive
  - **Task**: Create main dashboard LiveView with recent captures, latest digest preview, stats cards (captures, time saved, streak), and real-time updates via PubSub.
  - **Files**:
    - `apps/api/lib/unread_web/live/dashboard_live.ex`: Dashboard LiveView
    - `apps/api/lib/unread_web/live/components/capture_card.ex`: Capture card component
    - `apps/api/lib/unread_web/live/components/digest_preview.ex`: Digest preview
    - `apps/api/lib/unread_web/live/components/stats_card.ex`: Stats display
  - **Step Dependencies**: Step 27, Step 15, Step 22
  - **User Instructions**: None

- [ ] Step 29: Implement CapturesLive with pagination and search
  - **Task**: Create captures list LiveView with infinite scroll pagination, search (semantic via embeddings), filtering by content type/tags, and archive/delete actions.
  - **Files**:
    - `apps/api/lib/unread_web/live/captures_live.ex`: Captures list LiveView
    - `apps/api/lib/unread_web/live/captures_live/index.html.heex`: Template
    - `apps/api/lib/unread/captures.ex`: Add pagination and search functions
  - **Step Dependencies**: Step 28
  - **User Instructions**: None

- [ ] Step 30: Implement DigestsLive for archive viewing
  - **Task**: Create digest archive LiveView to view past digests, their content, and tracking stats (opens, clicks).
  - **Files**:
    - `apps/api/lib/unread_web/live/digests_live.ex`: Digests list LiveView
    - `apps/api/lib/unread_web/live/digests_live/show.ex`: Single digest view
    - `apps/api/lib/unread/digests.ex`: Add list and stats functions
  - **Step Dependencies**: Step 28
  - **User Instructions**: None

- [ ] Step 31: Implement SettingsLive
  - **Task**: Create settings LiveView with sections for profile, preferences (digest time, timezone, weekend digest), and billing (current plan, upgrade/manage).
  - **Files**:
    - `apps/api/lib/unread_web/live/settings_live.ex`: Settings LiveView
    - `apps/api/lib/unread_web/live/settings_live/profile.ex`: Profile section
    - `apps/api/lib/unread_web/live/settings_live/preferences.ex`: Preferences
    - `apps/api/lib/unread_web/live/settings_live/billing.ex`: Billing section
    - `apps/api/lib/unread/accounts.ex`: Add update preference functions
  - **Step Dependencies**: Step 28
  - **User Instructions**: None

## Phase 8: Browser Extension

- [ ] Step 32: Implement DOM extraction and content script
  - **Task**: Build content script with Readability.js integration for article extraction, content type detection (article/code/thread), and metadata extraction.
  - **Files**:
    - `apps/extension/src/content/content-script.ts`: Main content script
    - `apps/extension/src/content/dom-extractor.ts`: DOM extraction logic
    - `apps/extension/src/content/reader-view.ts`: Readability wrapper
    - `apps/extension/src/content/type-detector.ts`: Content type detection
  - **Step Dependencies**: Step 3
  - **User Instructions**: None

- [ ] Step 33: Implement service worker with capture handler
  - **Task**: Build service worker handling keyboard commands, capture orchestration, offline queueing with IndexedDB, and background sync.
  - **Files**:
    - `apps/extension/src/background/service-worker.ts`: Main service worker
    - `apps/extension/src/background/capture-handler.ts`: Capture logic
    - `apps/extension/src/background/sync-queue.ts`: IndexedDB queue
    - `apps/extension/src/background/auth-manager.ts`: Token management
  - **Step Dependencies**: Step 32
  - **User Instructions**: None

- [ ] Step 34: Implement extension popup UI
  - **Task**: Create React popup with login prompt, capture button, success/resurfaced states, tag input, and settings link.
  - **Files**:
    - `apps/extension/src/popup/Popup.tsx`: Main popup component
    - `apps/extension/src/popup/CaptureSuccess.tsx`: Success state
    - `apps/extension/src/popup/LoginPrompt.tsx`: Login prompt
    - `apps/extension/src/popup/TagInput.tsx`: Tag selector
    - `apps/extension/src/popup/styles.css`: Popup styles
    - `apps/extension/src/lib/hooks/useAuth.ts`: Auth hook
    - `apps/extension/src/lib/hooks/useCapture.ts`: Capture hook with Zustand
  - **Step Dependencies**: Step 33
  - **User Instructions**: None

- [ ] Step 35: Implement extension API client
  - **Task**: Create typed API client for extension with auth token handling, optimistic updates, error handling, and retry logic.
  - **Files**:
    - `apps/extension/src/lib/api-client.ts`: Full API client
    - `apps/extension/src/lib/types.ts`: TypeScript interfaces
    - `apps/extension/src/lib/errors.ts`: Error classes
    - `apps/extension/src/lib/config.ts`: API configuration
  - **Step Dependencies**: Step 33
  - **User Instructions**: None

- [ ] Step 36: Implement extension options page
  - **Task**: Create options page for extension settings (API endpoint, hotkey customization, logged-in state display).
  - **Files**:
    - `apps/extension/src/options/Options.tsx`: Options component
    - `apps/extension/src/options/index.html`: Options HTML
    - `apps/extension/src/options/styles.css`: Options styles
  - **Step Dependencies**: Step 34
  - **User Instructions**: None

## Phase 9: Stripe Billing Integration

- [ ] Step 37: Implement Stripe checkout flow
  - **Task**: Create billing context with Stripe Checkout Session creation for trial-to-paid conversion, supporting monthly/annual pro and team plans.
  - **Files**:
    - `apps/api/lib/unread/billing.ex`: Checkout session functions
    - `apps/api/lib/unread/billing/stripe_client.ex`: Stripe API wrapper
    - `apps/api/lib/unread_web/controllers/billing_controller.ex`: Checkout endpoints
    - `apps/api/lib/unread_web/router.ex`: Add billing routes
    - `apps/api/config/runtime.exs`: Stripe keys
  - **Step Dependencies**: Step 9
  - **User Instructions**: Set STRIPE_SECRET_KEY and configure Stripe products/prices

- [ ] Step 38: Implement Stripe webhook handling
  - **Task**: Create webhook controller with signature verification, handling checkout.session.completed, subscription.updated, subscription.deleted, and invoice.payment_failed events.
  - **Files**:
    - `apps/api/lib/unread_web/controllers/webhook_controller.ex`: Webhook handler
    - `apps/api/lib/unread/billing.ex`: Add webhook handlers
    - `apps/api/lib/unread_web/plugs/raw_body_plug.ex`: Raw body capture
    - `apps/api/lib/unread_web/router.ex`: Add webhook routes
    - `apps/api/test/unread_web/controllers/webhook_controller_test.exs`: Tests
  - **Step Dependencies**: Step 37
  - **User Instructions**: Set STRIPE_WEBHOOK_SECRET and configure webhook endpoint in Stripe dashboard

- [ ] Step 39: Implement Stripe Customer Portal integration
  - **Task**: Add Customer Portal session creation for self-serve subscription management (upgrade, downgrade, cancel, update payment).
  - **Files**:
    - `apps/api/lib/unread/billing.ex`: Portal session function
    - `apps/api/lib/unread_web/controllers/billing_controller.ex`: Portal endpoint
    - `apps/api/lib/unread_web/live/settings_live/billing.ex`: Portal link
  - **Step Dependencies**: Step 37
  - **User Instructions**: Configure Customer Portal in Stripe dashboard

## Phase 10: Onboarding Flow

- [ ] Step 40: Create onboarding LiveView wizard
  - **Task**: Build multi-step onboarding flow: topic selection ("What do you pretend to read?"), Day 0 synthetic digest preview, extension install prompt.
  - **Files**:
    - `apps/api/lib/unread_web/live/onboarding_live.ex`: Onboarding LiveView
    - `apps/api/lib/unread_web/live/onboarding_live/topic_selection.ex`: Step 1
    - `apps/api/lib/unread_web/live/onboarding_live/synthetic_digest.ex`: Step 2
    - `apps/api/lib/unread_web/live/onboarding_live/extension_install.ex`: Step 3
    - `apps/api/lib/unread/accounts.ex`: Add onboarding completion
  - **Step Dependencies**: Step 28
  - **User Instructions**: None

- [ ] Step 41: Implement Day 0 synthetic digest generation
  - **Task**: Create service to fetch trending articles matching user's selected topics, generate real-time summaries, and display sample digest preview.
  - **Files**:
    - `apps/api/lib/unread/onboarding/synthetic_digest.ex`: Synthetic digest generator
    - `apps/api/lib/unread/onboarding/trending_fetcher.ex`: Trending content fetcher
    - `apps/api/lib/unread_web/live/onboarding_live/synthetic_digest.ex`: Update with generation
  - **Step Dependencies**: Step 40, Step 20
  - **User Instructions**: None

## Phase 11: Landing Page and Public Routes

- [ ] Step 42: Create landing page
  - **Task**: Build marketing landing page with hero section, value proposition, feature highlights, pricing cards, and signup CTA.
  - **Files**:
    - `apps/api/lib/unread_web/controllers/page_controller.ex`: Page controller
    - `apps/api/lib/unread_web/controllers/page_html.ex`: View
    - `apps/api/lib/unread_web/controllers/page_html/home.html.heex`: Landing page
    - `apps/api/assets/css/landing.css`: Landing page styles
  - **Step Dependencies**: Step 27
  - **User Instructions**: None

- [ ] Step 43: Create login and signup pages
  - **Task**: Build authentication pages with email/password forms, Google OAuth button, magic link option, and error handling.
  - **Files**:
    - `apps/api/lib/unread_web/controllers/auth_html.ex`: Auth view
    - `apps/api/lib/unread_web/controllers/auth_html/login.html.heex`: Login page
    - `apps/api/lib/unread_web/controllers/auth_html/signup.html.heex`: Signup page
    - `apps/api/lib/unread_web/controllers/auth_html/forgot_password.html.heex`: Password reset
  - **Step Dependencies**: Step 10
  - **User Instructions**: None

## Phase 12: Analytics and Observability

- [ ] Step 44: Implement analytics event tracking
  - **Task**: Create analytics context with event tracking (capture_created, digest_sent, digest_opened, trial_converted, churned) and metrics calculation.
  - **Files**:
    - `apps/api/lib/unread/analytics.ex`: Analytics context
    - `apps/api/lib/unread/analytics/event.ex`: Event schema functions
    - `apps/api/lib/unread/analytics/metrics.ex`: Metrics calculations
    - `apps/api/test/unread/analytics_test.exs`: Tests
  - **Step Dependencies**: Step 9
  - **User Instructions**: None

- [ ] Step 45: Implement API endpoints for digest tracking
  - **Task**: Create digest API endpoints: get today's digest, list historical digests, with proper plan gating.
  - **Files**:
    - `apps/api/lib/unread_web/controllers/api/digest_controller.ex`: Digest API
    - `apps/api/lib/unread_web/views/api/digest_json.ex`: JSON view
    - `apps/api/lib/unread_web/router.ex`: Update API routes
    - `apps/api/test/unread_web/controllers/api/digest_controller_test.exs`: Tests
  - **Step Dependencies**: Step 22
  - **User Instructions**: None

## Phase 13: Background Jobs and Scheduled Tasks

- [ ] Step 46: Implement Forgotten Gems worker
  - **Task**: Create monthly worker that identifies stale captures (>90 days untouched) and includes them in a "Forgotten Gems" section of monthly digests.
  - **Files**:
    - `apps/api/lib/unread/workers/forgotten_gems_worker.ex`: Worker
    - `apps/api/lib/unread/captures.ex`: Add forgotten gems query
    - `apps/api/config/config.exs`: Add cron schedule
  - **Step Dependencies**: Step 21
  - **User Instructions**: None

- [ ] Step 47: Implement cleanup and maintenance workers
  - **Task**: Create workers for database cleanup (old analytics events), stale job removal, and health checks.
  - **Files**:
    - `apps/api/lib/unread/workers/cleanup_worker.ex`: Cleanup worker
    - `apps/api/lib/unread/workers/health_check_worker.ex`: Health monitoring
    - `apps/api/config/config.exs`: Add cron schedules
  - **Step Dependencies**: Step 2
  - **User Instructions**: None

## Phase 14: Testing Suite

- [ ] Step 48: Create test helpers and factories
  - **Task**: Set up ExMachina factories for users, captures, digests, and test helpers for authentication, API calls, and mocked external services.
  - **Files**:
    - `apps/api/test/support/factory.ex`: ExMachina factories
    - `apps/api/test/support/conn_case.ex`: Connection test case
    - `apps/api/test/support/data_case.ex`: Data test case
    - `apps/api/test/support/fixtures/accounts_fixtures.ex`: Account fixtures
    - `apps/api/test/support/fixtures/captures_fixtures.ex`: Capture fixtures
    - `apps/api/test/support/mocks/anthropic_mock.ex`: Mocked Claude API
    - `apps/api/test/support/mocks/voyage_mock.ex`: Mocked Voyage API
  - **Step Dependencies**: Step 9
  - **User Instructions**: None

- [ ] Step 49: Write integration tests for capture flow
  - **Task**: Create integration tests covering the full capture flow: API submission → duplicate detection → job queuing → processing → digest inclusion.
  - **Files**:
    - `apps/api/test/integration/capture_flow_test.exs`: Capture integration tests
    - `apps/api/test/integration/duplicate_detection_test.exs`: Duplicate tests
    - `apps/api/test/integration/processing_pipeline_test.exs`: Processing tests
  - **Step Dependencies**: Step 48
  - **User Instructions**: Run `mix test test/integration`

- [ ] Step 50: Write integration tests for billing flow
  - **Task**: Create integration tests for Stripe billing: checkout flow, webhook handling, plan upgrades/downgrades, and feature gating.
  - **Files**:
    - `apps/api/test/integration/billing_flow_test.exs`: Billing tests
    - `apps/api/test/integration/plan_gating_test.exs`: Feature gate tests
    - `apps/api/test/support/mocks/stripe_mock.ex`: Mocked Stripe API
  - **Step Dependencies**: Step 48
  - **User Instructions**: Run `mix test test/integration`

## Phase 15: Deployment Configuration

- [ ] Step 51: Configure Fly.io deployment
  - **Task**: Create Fly.io configuration with Phoenix release, Dockerfile, health checks, and multi-region read replica setup.
  - **Files**:
    - `apps/api/fly.toml`: Fly.io configuration
    - `apps/api/Dockerfile`: Production Dockerfile
    - `apps/api/rel/overlays/bin/migrate`: Migration script
    - `apps/api/rel/overlays/bin/server`: Server script
    - `apps/api/.dockerignore`: Docker ignore
    - `.github/workflows/deploy-api.yml`: GitHub Actions deployment
  - **Step Dependencies**: All previous steps
  - **User Instructions**: Run `fly launch` and configure secrets with `fly secrets set`

- [ ] Step 52: Configure CI pipeline
  - **Task**: Set up GitHub Actions for continuous integration: tests, linting, type checking, and automated deployments.
  - **Files**:
    - `.github/workflows/ci.yml`: CI workflow
    - `.github/workflows/deploy-extension.yml`: Extension deployment
    - `.github/CODEOWNERS`: Code ownership
  - **Step Dependencies**: Step 51
  - **User Instructions**: Configure GitHub repository secrets for deployment

- [ ] Step 53: Create environment configuration documentation
  - **Task**: Document all required environment variables, Stripe configuration, and deployment checklist.
  - **Files**:
    - `apps/api/.envrc.example`: Example environment file
    - `docs/deployment.md`: Deployment guide
    - `docs/configuration.md`: Configuration reference
    - `README.md`: Project overview and setup
  - **Step Dependencies**: Step 51
  - **User Instructions**: Copy `.envrc.example` to `.envrc` and fill in values

---

## Summary

This implementation plan covers all aspects of the Unread application across **53 discrete steps** organized into **15 phases**:

1. **Foundation (Steps 1-4)**: Project scaffolding for Phoenix, extension, and email packages
2. **Database (Steps 5-9)**: Complete schema with pgvector support
3. **Authentication (Steps 10-13)**: Session, JWT, OAuth, and authorization
4. **Capture System (Steps 14-17)**: URL canonicalization, duplicate detection, API endpoints
5. **AI Processing (Steps 18-21)**: Claude/Voyage clients, summarization, background workers
6. **Digest System (Steps 22-26)**: Grouping, scheduling, email templates, tracking
7. **LiveView Dashboard (Steps 27-31)**: All dashboard views with real-time updates
8. **Browser Extension (Steps 32-36)**: Full extension with offline support
9. **Billing (Steps 37-39)**: Complete Stripe integration
10. **Onboarding (Steps 40-41)**: Multi-step wizard with synthetic digest
11. **Public Pages (Steps 42-43)**: Landing and auth pages
12. **Analytics (Steps 44-45)**: Event tracking and metrics
13. **Background Jobs (Steps 46-47)**: Scheduled maintenance tasks
14. **Testing (Steps 48-50)**: Factories, integration tests
15. **Deployment (Steps 51-53)**: Fly.io, CI/CD, documentation

**Key Considerations**:

- **Elixir-first architecture**: Leverages Phoenix contexts for clean domain separation and Oban for reliable background processing
- **Progressive enhancement**: Extension works offline-first with IndexedDB queue
- **Graceful degradation**: Rate limiting queues instead of rejecting, low-confidence summaries fall back to quotes
- **Timezone complexity**: Digest scheduling uses timezone buckets for efficient batch processing
- **Cost optimization**: Model routing selects Sonnet vs Opus based on content complexity

Each step modifies ≤20 files and builds logically on previous steps. The plan can be executed sequentially by an AI code generation system.