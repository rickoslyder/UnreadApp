# Admin TODO (Pending/Incomplete)

## Critical
- [ ] Wire full user signup (password hashing, validation) and login error handling.
- [~] Add plan gating to API and LiveView routes (digests gated; extend to other features).
- [ ] Replace inline HTML digest email with React Email rendering (use `packages/emails`).
- [ ] Build extension auth flow (login token storage, refresh).

## Auth & Onboarding
- [ ] Google OAuth flow (request + callback) and account linking.
- [ ] Email verification / password reset flow.
- [ ] Magic link login (optional).
- [ ] Onboarding “Day 0” synthetic digest (real sources + summaries).

## Digest & Email
- [ ] AI-based digest grouping/top story (currently rule-based).
- [ ] Weekend “Deep Dive” digest.
- [ ] Retry/backoff for email sends and a delivery log.
- [x] “Forgotten Gems” monthly digest should send via email.

## Capture Clients
- [ ] Extension: element capture should produce image (not just text).
- [x] Extension: tag input should persist and send tags.
- [ ] Extension: capture status UI (queued/processing/resurfaced).
- [ ] Safari packaging for extension.
- [ ] iOS share sheet implementation (currently placeholder).

## AI Processing
- [ ] Model routing for multi-doc synthesis (Opus vs Sonnet).
- [ ] Confidence scoring based on model logprobs or response metadata.
- [ ] Key quote extraction for low-confidence summaries (improve heuristics).

## Billing & Teams
- [ ] Team billing workflows (seat counts, shared tags, admin roles).
- [x] Billing UI: upgrade/downgrade/cancel via portal.
- [ ] Webhook validation + idempotency.

## Analytics
- [~] Track additional events (onboarding completed + archive tracked; add signup/search).
- [ ] Surface “Unread Ratio” in dashboard.
- [ ] Optional PostHog integration.

## UI & Dashboard
- [ ] LiveView styling/UX polish.
- [ ] Captures pagination + semantic search.
- [ ] Digest detail view enhancements (click tracking, stats).

## Tests & CI
- [ ] Integration tests for billing and digest flow.
- [ ] Mock external services (Anthropic, Voyage, Resend).
- [ ] Add extension unit tests.

## Infra / DevOps
- [ ] `assets.deploy` pipeline (currently empty).
- [ ] Dockerfile assets step may fail without assets pipeline.
- [ ] Add staging environment config.

