# Unread

Unread is an AI-powered read-later product that delivers daily digests instead of backlogs.
Capture content with a hotkey or share sheet, process it overnight, and wake up to
an AI-synthesized briefing.

## Features

- Capture content via extension or share sheet
- Deduplication and resurfacing behavior
- AI summaries with confidence fallback to key quotes
- Daily digest generation and delivery
- LiveView dashboard for captures and digests
- Stripe billing hooks + plan groundwork
- Analytics events and metrics (Unread Ratio, open rate)

## Tech Stack

- Elixir / Phoenix / LiveView
- Postgres + pgvector
- Oban job queue
- Redis for rate limiting
- Resend API for email delivery
- Chrome/Safari extension (Manifest V3)

## Repo Layout

- `apps/api` — Phoenix backend, Oban workers, billing, digest delivery
- `apps/extension` — Chrome/Safari extension
- `packages/emails` — React Email templates
- `packages/shared` — shared TypeScript types
- `mobile` — share sheet placeholder

## Quickstart (Neon + Redis)

1. Copy `.envrc.example` to `.envrc` and fill in secrets.
2. Set `DATABASE_URL` to your Neon connection string.
3. Start Redis:
   - `redis-server --daemonize yes`
4. Install deps + migrate:
   - `cd apps/api`
   - `mix deps.get`
   - `mix ecto.migrate`
5. Run the API:
   - `mix phx.server`

Note: `mix ecto.setup` will try to create local databases; for Neon use `mix ecto.migrate`.

## Local Postgres (optional)

If you prefer local Postgres, install `postgresql@16`, start it, and use:

- `mix ecto.setup`

You must enable extensions:

```sql
create extension if not exists "vector";
create extension if not exists "pgcrypto";
create extension if not exists "pg_trgm";
create extension if not exists "uuid-ossp";
```

## Extension (Chrome)

1. `cd apps/extension`
2. `npm install`
3. `npm run build`
4. Load unpacked extension from `apps/extension/dist`

## Environment Variables

See `.envrc.example` for required values. At minimum:

- `DATABASE_URL`
- `REDIS_URL`
- `SECRET_KEY_BASE`
- `ANTHROPIC_API_KEY`
- `VOYAGE_API_KEY`
- `RESEND_API_KEY`
- Stripe price and webhook keys

## Tests

`mix test` expects a local Postgres test DB with `ecto.create` privileges.

## Deployment

See `docs/deployment.md` and `apps/api/fly.toml`.

## Project Status

Pending and placeholder implementations are tracked in `admin-todo.md`.

## License

Private

