# UnreadApp — Implementation Status

This file tracks remaining work to complete **all features in `product_spec.md`** (v2.1) and align the codebase with `technical_spec.md`.

## Working definition of “done”
- Feature exists end-to-end (API + UI/client + background jobs where applicable)
- Feature is gated correctly by plan (trial/free/pro/team)
- Happy path + at least one failure mode handled
- Minimal tests for core logic

## Current focus (critical path)
1) Digest email: replace inline HTML with React Email rendering
2) Auth: full signup/login + JWT for extension
3) Extension auth flow (store token, call API)
4) Digest grouping/top story AI logic (and low-confidence fallback)
5) Billing/webhook hardening (idempotency)
6) Onboarding “Day 0” synthetic digest

## Known incomplete (from `admin-todo.md` + quick scan)
### Critical
- Signup/login correctness (password hashing + errors)
- Plan gating coverage
- React Email digest rendering
- Extension auth flow

### Digest & Email
- AI digest grouping/top story (currently basic)
- Weekend deep-dive digest
- Email delivery log + retries

### Capture clients
- Element/screenshot capture to image
- Capture status UI (queued/processing/resurfaced)
- Safari packaging
- iOS share sheet (placeholder)

### AI processing
- Model routing (Sonnet vs Opus)
- Confidence scoring
- Key quote extraction improvements

### Billing & teams
- Team billing workflows
- Webhook validation + idempotency

### Analytics
- Unread Ratio in dashboard

## Execution plan
I’ll implement in small PR-sized slices, keeping `main` green. Next slice: **React Email digest rendering**.
