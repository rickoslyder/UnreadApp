# Unread — Product Specification v2.1

**Document Version**: 2.1  
**Date**: January 2026  
**Status**: Final  
**Domain**: tryunread.com

---

## Executive Summary

**Unread** is an AI-powered productivity tool built on a provocative premise: *you shouldn't have to read*. Knowledge workers save articles, threads, and documentation they never consume. Unread solves this by reading for them—capturing content via hotkey or share sheet, processing it with AI overnight, and delivering a synthesized daily briefing by morning.

**Core Thesis**: Reading is overrated. The product is the digest, not the database.

**Tagline**: *"You don't read. We do."*

**Target Market**: Knowledge workers (developers, PMs, researchers) displaced by Pocket's July 2025 shutdown, seeking intelligent content processing rather than passive storage.

**Business Model**: Reverse-trial ($12/mo individual, $22/seat team) with capture-only free tier post-trial.

---

## Part I: Product Strategy

### 1.1 The Anti-List Philosophy

Traditional read-later apps suffer from the "infinite list trap"—users save content, backlogs grow, guilt accumulates, churn follows. Pocket's average user had 500+ unread items before abandonment.

**Unread's solution**: Eliminate the list entirely as the primary interface. The product delivers:
- A **daily email digest** (6:00 AM local time) containing AI-synthesized summaries
- **Completion psychology**: When the digest is read, the user is "done"
- **Zero backlog visibility**: Users never see an accumulating list

The name itself is the philosophy: your articles stay *unread* — by you. We read them instead.

### 1.2 Value Proposition

| For | Who | Unread |
|-----|-----|--------|
| Knowledge workers | Who save articles/code/threads but never read them | Delivers a daily briefing that extracts the value without requiring consumption |
| Developers | Who bookmark documentation and tutorials | Provides synthesized technical summaries with code context preserved |
| Researchers | Who accumulate reference material | Enables multi-document synthesis across captures |

### 1.3 Brand Voice

**Tone**: Confident, slightly irreverent, anti-productivity-porn

**Key Messages**:
- "Reading is overrated."
- "You don't read. We do."
- "47 articles processed. 0 read by you."
- "Stay informed. Stay unread."

**What we're NOT**:
- Another "read-later" app (we're a "never-read" app)
- A productivity tool that adds to your to-do list
- Software that makes you feel guilty about your backlog

---

## Part II: 14 Strategic Decisions

### Decision 1: Digest Bundling Strategy

**Recommendation**: AI-categorized modular cards, 6-10 items, 6:00 AM local delivery

**Implementation**:
- **Grouping**: AI-generated thematic categories (e.g., "React Ecosystem", "Market Analysis", "Security Updates") rather than chronological
- **Format**: Modular card layout inspired by TLDR/Morning Brew
- **Top Card**: Most significant capture with "Why it matters" context (Center-Stage Effect)
- **Summary Style**: Smart Brevity (Axios style)—sentences of 8-14 words maximum
- **Weekend Option**: "Deep Dive" digest with expanded synthesis for Saturday delivery

**Rationale**: Chronological ordering is lazy and doesn't aid comprehension. Thematic grouping enables scanning and leverages the Zeigarnik Effect—completing themed sections creates psychological satisfaction.

---

### Decision 2: Failed Summarization Handling

**Recommendation**: Show original with "Low Confidence" badge + inline "Key Quotes" fallback

**Implementation**:
```
IF model_logprobs < 0.7:
  display: "Key Quotes" extraction (non-generative)
  badge: "Low Confidence Summary"
  action: "View Original" prominently displayed
ELSE IF api_timeout OR rate_limit:
  display: Original content snippet (first 200 words)
  action: "Retry" button (max 2 retries)
  queue: Background reprocessing
```

**UX Pattern**:
- Never hide failures—transparency maintains trust
- Degrade gracefully to extractive quotes rather than generative hallucinations
- Offer "Retry" but don't auto-retry (burns tokens)

**Rationale**: Users have low tolerance for AI errors. A wrong summary damages trust more than no summary.

---

### Decision 3: Screenshot Capture Scope

**Recommendation**: Yes—element-level visual capture (Arc Easel style)

**Implementation**:
- **Mechanism**: Hover over element → hotkey → capture DOM element as image + source URL
- **Storage**: PNG with metadata (source URL, capture timestamp, surrounding text context)
- **Phase 2**: OCR for searchability via Claude's vision capabilities
- **Mobile**: Long-press screenshot selection from Photos app

**Rationale**: High demand signal from developers/designers. Capturing a chart or code block (not the whole page) serves visual thinkers and matches Arc's successful pattern.

---

### Decision 4: Duplicate Detection Behavior

**Recommendation**: Silent deduplication with "Resurfaced" notification on re-save

**Implementation**:
```python
def check_duplicate(url: str, content_hash: str) -> DuplicateResult:
    # Step 1: Canonicalize URL
    canonical = strip_tracking_params(url)  # Remove UTM, fbclid, session IDs
    
    # Step 2: Check URL match
    if existing := db.find_by_canonical_url(canonical):
        return DuplicateResult(type="url_match", original=existing)
    
    # Step 3: Check content hash (95% similarity threshold)
    if similar := db.find_similar_content(content_hash, threshold=0.95):
        return DuplicateResult(type="content_match", original=similar)
    
    return DuplicateResult(type="new")
```

**UX Pattern**: On re-save, display "Resurfaced" toast: "You saved this in [Month]. Moved to top of your queue."

**Rationale**: Turns potential frustration (error message) into validation ("I knew this was good") and task management (item resurfaced).

---

### Decision 5: Content Expiry/Archival

**Recommendation**: No auto-expiry. User-initiated archive only. "Forgotten Gems" monthly resurface.

**Implementation**:
- **Default**: Content persists indefinitely
- **Stale Detection**: Items untouched >90 days flagged internally
- **Resurface Mechanism**: Monthly digest section "Forgotten Gems" featuring 3-5 stale items with fresh summaries
- **Manual Archive**: User can archive from digest or dashboard

**Rationale**: Auto-expiry creates anxiety. Users fear losing content. The "Forgotten Gems" feature turns stale content from guilt into rediscovery.

---

### Decision 6: Rate Limiting Strategy

**Recommendation**: Token bucket per user (50 items/hour burst, 200/day sustained) + queue overflow

**Implementation**:
```elixir
defmodule RateLimiter do
  @bucket_size 50        # Max burst
  @refill_rate 8.33      # Items per hour to reach 200/day
  
  def check_and_consume(user_id) do
    case Hammer.check_rate("capture:#{user_id}", 3600_000, @bucket_size) do
      {:allow, _count} -> {:ok, :immediate}
      {:deny, _limit} -> {:ok, :queued}  # Never reject, just defer
    end
  end
end
```

**Behavior**:
- Burst allowed (Sunday "content dump" scenario)
- Excess items queued for background processing
- User sees "Queued for processing" toast, not rejection
- Queue depth visible in dashboard (optional)

**Rationale**: Hard rejections frustrate users. Queueing maintains UX while protecting infrastructure.

---

### Decision 7: AI Model Selection

**Recommendation**: 
- **Summarization**: Claude Sonnet 4.5 (routine) / Claude Opus 4.5 (complex synthesis)
- **Embeddings**: Voyage 3.5 (code-optimized)

#### Summarization Model Strategy

| Task | Model | Cost (per 1M tokens) | Rationale |
|------|-------|---------------------|-----------|
| Single-article summary | Claude Sonnet 4.5 | $3 input / $15 output | Cost-effective, 77.2% SWE-bench |
| Multi-document synthesis | Claude Opus 4.5 | $5 input / $25 output | Superior reasoning for cross-document analysis |
| Code explanation | Claude Opus 4.5 | $5 input / $25 output | Best-in-class code understanding (80.9% SWE-bench Verified) |

**Routing Logic**:
```python
def select_model(captures: list[Capture]) -> str:
    if len(captures) > 5:  # Multi-doc synthesis
        return "claude-opus-4-5-20251101"
    if any(c.content_type == "code" for c in captures):
        return "claude-opus-4-5-20251101"
    if any(c.word_count > 5000 for c in captures):  # Long-form
        return "claude-opus-4-5-20251101"
    return "claude-sonnet-4-5-20250929"  # Default
```

#### Embedding Model Selection

| Model | Use Case | Dimensions | Cost |
|-------|----------|------------|------|
| Voyage 3.5 | Primary search/retrieval | 1024 (truncatable) | ~$0.06/1M tokens |
| voyage-code-3 | Code-specific captures | 1024 | ~$0.06/1M tokens |

**Rationale**: Voyage 3.5 leads MTEB benchmarks for mixed content retrieval, particularly strong on code and technical documentation. The Matryoshka representation learning allows dimension truncation (1024→512→256) for cost/accuracy tradeoffs.

---

### Decision 8: Multi-Region Deployment

**Recommendation**: Yes—edge deployment via Fly.io with read replicas

**Implementation**:
```
Primary Write Region: EU (fra) or US-East (iad)
Read Replicas: 
  - US-West (sjc)
  - EU-West (lhr)
  - Asia-Pacific (nrt)

Latency Target: <150ms for capture confirmation
```

**Architecture**:
- **Capture Path**: Write to nearest edge, async replicate to primary
- **Digest Generation**: Run in primary region (batch job, latency-insensitive)
- **Search/Retrieval**: Read from nearest replica

**Rationale**: Knowledge workers are global. Capture latency >200ms breaks flow. Fly.io's Elixir support is mature, and their global Postgres works well for read-heavy workloads.

---

### Decision 9: Mobile Capture UX

**Recommendation**: Share sheet primary + Safari/Chrome extension with DOM capture

**Implementation**:

**iOS Share Sheet**:
```
User shares URL → Extension activates → 
  1. Capture URL
  2. Attempt Reader View DOM extraction (bypass paywalls user can see)
  3. Fall back to URL-only if DOM unavailable
  4. Show "Saved" confirmation with optional tag input (3-second timeout)
```

**Critical Feature**: Pass DOM content (Reader View), not just URL. This solves the "Paywall Paradox" where users can read content on mobile but server-side scrapers cannot.

**Widget**: Skip for v1 (low value, high dev cost)

---

### Decision 10: Offline-First Architecture

**Recommendation**: Partial—local queue + optimistic UI, NOT full CRDT sync (Phase 1)

**Implementation**:
```typescript
// IndexedDB queue for offline captures
interface QueuedCapture {
  id: string;
  url: string;
  content?: string;
  capturedAt: Date;
  syncStatus: 'pending' | 'synced' | 'failed';
}

// Optimistic UI
async function capture(url: string): Promise<void> {
  const capture = createLocalCapture(url);
  await localDb.queue.add(capture);  // Immediate local persistence
  showToast("Saved!");  // Instant feedback
  
  // Background sync
  syncQueue.process();  // Non-blocking
}
```

**Phase 2 (if validated)**: Full ElectricSQL + PGlite for offline digest reading

**Rationale**: Full offline-first (CRDTs, conflict resolution) adds 3-4 weeks of complexity. For a capture-focused tool with reliable knowledge-worker connectivity, local queue + optimistic UI delivers 90% of the value at 20% of the cost.

---

### Decision 11: Freemium vs. Trial

**Recommendation**: Reverse-Trial (14 days full Pro → downgrade to Capture-Only)

**Implementation**:
```
Day 0-14: Full Pro access
  - Unlimited AI summaries
  - Daily digest delivery
  - Search & retrieval
  - All integrations
  - Dashboard shows: "13 days left of not reading"

Day 15+: Capture-Only mode
  - Can still capture content
  - NO AI processing
  - NO digest generation
  - Dashboard shows: "You have 47 unread articles waiting.
                      Upgrade to let us read them for you."
```

**Psychology**: Loss aversion. The user has integrated the 6 AM digest into their routine. Taking it away hurts more than never having it. The messaging reinforces the brand: "You've been *not reading* for 14 days. Don't start now."

**Why not perpetual freemium**: AI inference costs make heavy free tiers unsustainable. Each active user costs ~$2-5/month in API calls.

---

### Decision 12: Annual Discount Percentage

**Recommendation**: 20% (~2 months free)

**Pricing Structure**:
| Plan | Monthly | Annual | Savings |
|------|---------|--------|---------|
| Pro | $12/mo | $115/year | $29 (20%) |
| Team | $22/seat/mo | $211/seat/year | $53/seat (20%) |

**Rationale**: Industry standard that "feels" generous. Improves cash flow, reduces churn measurement noise. The "$115/year" price point is psychologically below the $120 threshold.

---

### Decision 13: Team Tier Minimum Seats

**Recommendation**: No minimum. $22/seat/month.

**Team Features**:
- **Shared Tags**: Tag an article `#engineering` → auto-populates "Engineering Weekly Digest"
- **Team Digest**: Aggregated view of what the team is reading
- **Admin Dashboard**: Usage analytics, seat management
- **SSO**: Phase 2 (adds enterprise complexity)

**Growth Strategy**: Let individuals expense it, then expand organically. Minimum seat counts block PLG motion.

---

### Decision 14: Enterprise Sales Pursuit

**Recommendation**: No dedicated sales until $500K-1M ARR

**Strategy**:
1. **PLG Only**: Browser extension + individual signups
2. **Monitor PQAs**: Domains with 5+ active users
3. **Founder-Led Outreach**: Manual outreach to PQAs for Team upsell
4. **Sales Hire Trigger**: When founder playbook is repeatable and deal sizes justify headcount

**Rationale**: Early sales hire disrupts product feedback loop and burns runway. Founder-led sales maintains market pulse.

---

## Part III: Technical Architecture

### 3.1 System Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                         CAPTURE LAYER                          │
│                  "Save now, never read later"                   │
├─────────────────────────────────────────────────────────────────┤
│  Browser Extension    │    iOS Share Sheet    │    Web Clipper  │
│  (Manifest V3)        │    (DOM capture)      │    (Fallback)   │
└──────────────┬────────┴──────────┬────────────┴────────┬────────┘
               │                   │                     │
               ▼                   ▼                     ▼
┌─────────────────────────────────────────────────────────────────┐
│                    EDGE LAYER (Fly.io)                          │
│                   api.tryunread.com                             │
├─────────────────────────────────────────────────────────────────┤
│  API Gateway (Phoenix)  │  Rate Limiter  │  Queue (Oban)        │
└──────────────┬──────────┴────────────────┴──────────┬───────────┘
               │                                      │
               ▼                                      ▼
┌──────────────────────────┐        ┌─────────────────────────────┐
│     PRIMARY DATABASE     │        │      PROCESSING LAYER       │
│   (Postgres + pgvector)  │◄──────►│     "We read overnight"     │
│                          │        │                             │
│  - Captures              │        │   Summarization Workers     │
│  - Users                 │        │   Embedding Workers         │
│  - Embeddings            │        │   Digest Generation         │
│  - Digests               │        │                             │
│                          │        │   Claude Opus 4.5 / Sonnet  │
│                          │        │   Voyage 3.5                │
└──────────────────────────┘        └─────────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────────────────────────────┐
│                       DELIVERY LAYER                            │
│                  "Wake up informed"                             │
├─────────────────────────────────────────────────────────────────┤
│  Email Service (Resend/Postmark)  │  Web Dashboard (LiveView)   │
│  digest@tryunread.com             │  app.tryunread.com          │
└─────────────────────────────────────────────────────────────────┘
```

### 3.2 Tech Stack

| Layer | Technology | Rationale |
|-------|------------|-----------|
| Backend | Elixir / Phoenix | Concurrency for real-time sync, fault tolerance, Fly.io native |
| Database | PostgreSQL + pgvector | Proven reliability, vector search for embeddings |
| Queue | Oban | Native Elixir, Postgres-backed, excellent observability |
| Cache | Redis | Session storage, rate limiting buckets |
| Email | Resend | Modern API, excellent deliverability, React email templates |
| Extension | TypeScript + Manifest V3 | Chrome/Safari compatibility, `activeTab` only |
| Mobile | React Native (Share Extension) | Code sharing with web dashboard |
| Infrastructure | Fly.io | Global edge, native Elixir/Postgres support |

### 3.3 Browser Extension Architecture

**Permissions**: `activeTab` only (no broad permissions)

```json
{
  "manifest_version": 3,
  "permissions": ["activeTab", "storage"],
  "host_permissions": [],
  "action": {
    "default_popup": "popup.html"
  },
  "commands": {
    "capture": {
      "suggested_key": { "default": "Ctrl+Shift+S", "mac": "Command+Shift+S" },
      "description": "Capture current page"
    }
  }
}
```

**Store Compliance**:
- No remote code execution
- Minimal permissions = fast review (3-5 days Chrome, 24-48h Safari)
- `activeTab` avoids "Excessive Permissions" rejection

### 3.4 Data Model

```sql
-- Core tables
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  digest_time TIME DEFAULT '06:00',
  timezone TEXT DEFAULT 'UTC',
  plan TEXT DEFAULT 'trial',  -- trial, free, pro, team
  trial_ends_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE captures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  url TEXT NOT NULL,
  canonical_url TEXT NOT NULL,
  title TEXT,
  content TEXT,
  content_hash TEXT,
  content_type TEXT,  -- article, code, thread, image
  summary TEXT,
  summary_model TEXT,
  summary_confidence FLOAT,
  embedding vector(1024),
  processed_at TIMESTAMP,
  archived_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE digests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  sent_at TIMESTAMP,
  opened_at TIMESTAMP,
  items JSONB,  -- Array of capture summaries with grouping
  created_at TIMESTAMP DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_captures_user_created ON captures(user_id, created_at DESC);
CREATE INDEX idx_captures_canonical ON captures(canonical_url);
CREATE INDEX idx_captures_embedding ON captures USING ivfflat (embedding vector_cosine_ops);
```

---

## Part IV: UX Specifications

### 4.1 Digest Email Format

```
┌─────────────────────────────────────────────────────────────────┐
│  [Unread Logo]                              January 18, 2026    │
│                                                                 │
│  ☀️ Good morning. Here's what you didn't read yesterday.        │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ★ TOP STORY                                                    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  [Title: Claude Opus 4.5 Leads SWE-bench]               │    │
│  │                                                         │    │
│  │  Anthropic's latest model achieves 80.9% on SWE-bench   │    │
│  │  Verified, the first to cross 80%. Key implications     │    │
│  │  for agentic coding workflows.                          │    │
│  │                                                         │    │
│  │  WHY IT MATTERS: Sets new bar for AI-assisted           │    │
│  │  development. Expect competitor responses within 90d.   │    │
│  │                                                         │    │
│  │  [Read Original →]  [Archive]  [More Like This]         │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ─────────────────────────────────────────────────────────────  │
│                                                                 │
│  REACT ECOSYSTEM (3 items)                                      │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  • Server Components in Production — Key patterns for   │    │
│  │    data fetching and caching at scale.                  │    │
│  │                                                         │    │
│  │  • Remix vs Next.js 15 — Performance comparison with    │    │
│  │    real benchmarks on e-commerce workloads.             │    │
│  │                                                         │    │
│  │  • React 19 RC Notes — Compiler improvements, use()     │    │
│  │    hook stabilization timeline.                         │    │
│  │                                                         │    │
│  │  [Expand All →]                                         │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                 │
│  SECURITY (2 items)                                             │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  • npm Supply Chain Alert — New dependency confusion    │    │
│  │    vector targeting @scope packages.                    │    │
│  │                                                         │    │
│  │  • OAuth 2.1 Draft Finalized — Breaking changes from    │    │
│  │    2.0, migration timeline recommendations.             │    │
│  │                                                         │    │
│  │  [Expand All →]                                         │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                 │
│  ─────────────────────────────────────────────────────────────  │
│  8 articles processed • 0 read by you • You saved 47 minutes   │
│  [View Dashboard] [Manage Preferences] [Unsubscribe]            │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 Capture Modal (Extension)

```
┌─────────────────────────────────────┐
│  ✓ Saved to Unread                  │
│                                     │
│  We'll read this so you don't       │
│  have to.                           │
│                                     │
│  [Add tags...]           (optional) │
│                                     │
│  ┌─────────────────────────────┐   │
│  │ #engineering  #react  #new  │   │
│  └─────────────────────────────┘   │
│                                     │
│  [_] Urgent (include in today's    │
│      digest)                        │
│                                     │
│           [Done]  (auto-close 3s)   │
└─────────────────────────────────────┘
```

### 4.3 Error States

**AI Summarization Failed**:
```
┌─────────────────────────────────────────────────────────────────┐
│  ⚠️ Low Confidence Summary                                      │
│                                                                 │
│  We couldn't fully process this article. Here are key quotes:   │
│                                                                 │
│  > "The framework introduces a new mental model..."             │
│  > "Performance improvements of 40% in cold starts..."          │
│                                                                 │
│  [View Original →]  [Retry Summary]                             │
└─────────────────────────────────────────────────────────────────┘
```

**Parsing Failed**:
```
┌─────────────────────────────────────────────────────────────────┐
│  ⚠️ Couldn't extract text from this page                        │
│                                                                 │
│  This might be a dynamic app or require login.                  │
│                                                                 │
│  [Try Visual Capture →]  [Save URL Only]                        │
└─────────────────────────────────────────────────────────────────┘
```

### 4.4 Onboarding Flow

**Goal**: Demonstrate value within 60 seconds. Show the OUTPUT before requiring INPUT.

```
Step 1: Landing Page
        Headline: "You don't read. We do."
        Subhead: "Save articles. We'll summarize them overnight.
                  Wake up informed."
        CTA: [Start your 14-day trial]
         ↓
Step 2: Signup (email/Google SSO)
        Minimal friction — email + password or OAuth
         ↓
Step 3: Topic Selection
        "What do you pretend to read?"
        [ ] AI/ML  [ ] Frontend  [ ] Backend  [ ] Security
        [ ] Product  [ ] Design  [ ] Business  [ ] Other
         ↓
Step 4: "Day 0" Synthetic Digest
        "Here's a sample of what tomorrow morning looks like."
        Immediately fetch 3 trending articles matching topics
        Generate sample digest in real-time (30-45 seconds)
        Display: Full digest preview with real summaries
         ↓
Step 5: Extension Install
        "Now let's capture your first article."
        [Add to Chrome] → Chrome Web Store
         ↓
Step 6: First Real Capture
        Guide overlay: "Press ⌘+Shift+S on any page"
        Celebration: "Nice. We'll read that tonight. Check your
                      inbox tomorrow at 6 AM."
```

**Key Copy Moments**:
- Topic selection: "What do you *pretend* to read?" (self-aware humor)
- Post-capture: "We'll read that tonight" (reinforces the value prop)
- Trial reminder: "13 days left of not reading"

---

## Part V: Metrics & Success Criteria

### 5.1 North Star Metric

**Unread Ratio**: Percentage of captured items that get processed into digests without the user ever opening them.

*The higher this number, the better we're doing our job.*

| Ratio | Health | Interpretation |
|-------|--------|----------------|
| >80% | Excellent | Users trust us to read for them |
| 60-80% | Healthy | Good adoption, some users still click through |
| <60% | Warning | Users aren't trusting the summaries — quality issue |

### 5.2 Key Performance Indicators

| Metric | Target | Why It Matters |
|--------|--------|----------------|
| Digest Open Rate | >45% | Are users checking their morning briefing? |
| Time Saved (reported) | >30 min/day | Core value prop — show this in digest footer |
| Capture Frequency | 10-20/week | Healthy engagement without hoarding |
| Trial-to-Paid Conversion | >8% | Reverse-trial should drive this high |
| Monthly Churn (Pro) | <5% | Habit formation = retention |
| Time-to-First-Digest | <24 hours | Fast value demonstration |

### 5.3 Vanity Metrics to AVOID

| Metric | Why It's Dangerous |
|--------|-------------------|
| Total items saved | Encourages hoarding behavior |
| DAU on dashboard | The product is email-first; dashboard visits aren't success |
| Articles "read" | We want users to NOT read |

### 5.3 Cost Metrics

| Metric | Target | Calculation |
|--------|--------|-------------|
| AI Cost per Active User | <$3/month | (Total API spend) / (MAU) |
| Gross Margin | >70% | (Revenue - COGS) / Revenue |
| LTV:CAC | >3:1 | (ARPU × Avg Lifespan) / CAC |

---

## Part VI: Roadmap

### Phase 1: MVP (8 weeks)

**Goal**: Launch with core capture + digest functionality. Validate the "you don't read" premise.

- [ ] Browser extension (Chrome) with global hotkey (⌘+Shift+S)
- [ ] Email digest generation (daily, 6 AM local)
- [ ] Basic web dashboard (app.tryunread.com) — view captures, manual archive
- [ ] Single AI model (Claude Sonnet 4.5) for all summarization
- [ ] Stripe integration (reverse-trial flow)
- [ ] Onboarding with synthetic "Day 0" digest
- [ ] Landing page (tryunread.com) with waitlist/signup

### Phase 2: Polish (4 weeks)

**Goal**: Improve quality and expand capture surfaces

- [ ] Safari extension
- [ ] iOS Share Sheet extension
- [ ] Screenshot/element capture
- [ ] Multi-model routing (Sonnet vs Opus based on complexity)
- [ ] Duplicate detection + "Resurfaced" UX
- [ ] Digest A/B testing framework
- [ ] "Time saved" tracking and display

### Phase 3: Team (6 weeks)

**Goal**: Launch team tier for expansion revenue

- [ ] Shared tags + team digests ("What engineering didn't read this week")
- [ ] Admin dashboard
- [ ] Seat management + billing
- [ ] Team onboarding flow
- [ ] "Invite team" viral loop
- [ ] Team-specific summarization (shared context)

### Phase 4: Scale (Ongoing)

- [ ] Full offline-first (ElectricSQL evaluation)
- [ ] SSO (Google Workspace, Okta)
- [ ] Public API for integrations
- [ ] "Deep Research" mode (multi-document synthesis on demand)
- [ ] Obsidian/Notion export
- [ ] Slack integration (capture from Slack, digest to Slack)

---

## Appendix A: Competitive Reference

| Competitor | Strength | Weakness | Unread Differentiation |
|------------|----------|----------|------------------------|
| Pocket (RIP July 2025) | Universal capture | Write-only database, no AI | We process, they stored |
| Readwise Reader | Power-user features | Overwhelming complexity | We're for busy people, not students |
| Matter | Clean reading UX | Audio focus, parsing errors | We deliver digests, not reading lists |
| Superhuman | Email speed, keyboard-first | $30/mo, steep learning curve | We're 60% cheaper, zero learning curve |
| Arc Easel | Visual capture | Limited processing | We add AI synthesis to visual captures |
| Readless | Newsletter consolidation | Newsletters only, no web capture | We capture anything, not just email |

---

## Appendix B: Cost Projections

### Per-User Monthly Cost (Active User)

| Component | Cost | Assumption |
|-----------|------|------------|
| Claude Sonnet 4.5 | $1.50 | 15 articles × 2K tokens avg × $3/$15 per 1M |
| Claude Opus 4.5 | $0.75 | 5 complex items × 3K tokens × $5/$25 per 1M |
| Voyage Embeddings | $0.15 | 20 items × 1K tokens × $0.06 per 1M |
| Email (Resend) | $0.05 | 30 emails/month × $0.001 |
| Infrastructure | $0.50 | Fly.io allocation per user |
| **Total** | **$2.95** | |

### Unit Economics

| Metric | Value |
|--------|-------|
| ARPU (Pro) | $12/month |
| COGS | $2.95/month |
| Gross Margin | 75.4% |
| Target Payback | 6 months |

---

## Appendix C: API Reference (Internal)

### Capture Endpoint

```
POST /api/v1/captures
Authorization: Bearer <token>
Host: api.tryunread.com

{
  "url": "https://example.com/article",
  "content": "<optional DOM content>",
  "content_type": "article",
  "tags": ["engineering"],
  "urgent": false
}

Response:
{
  "id": "cap_abc123",
  "status": "queued",
  "message": "We'll read this tonight.",
  "estimated_processing": "2 minutes"
}
```

### Digest Endpoint

```
GET /api/v1/digests/today
Authorization: Bearer <token>
Host: api.tryunread.com

Response:
{
  "id": "dig_xyz789",
  "date": "2026-01-18",
  "headline": "Here's what you didn't read yesterday.",
  "groups": [
    {
      "name": "React Ecosystem",
      "items": [
        {
          "capture_id": "cap_abc123",
          "title": "Server Components in Production",
          "summary": "Key patterns for data fetching...",
          "confidence": 0.92,
          "source_url": "https://...",
          "reading_time_saved": "6 min"
        }
      ]
    }
  ],
  "stats": {
    "total_items": 8,
    "items_read_by_you": 0,
    "time_saved_minutes": 47
  }
}
```

---

*Unread Product Specification v2.1 — January 2026*  
*"You don't read. We do."*  
*tryunread.com*