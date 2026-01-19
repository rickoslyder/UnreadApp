# Deployment

## Fly.io

1. Install `flyctl` and authenticate.
2. Create the app: `fly launch` in `apps/api`.
3. Provision Postgres + Redis.
4. Enable pgvector extension in the database.
5. Set secrets using values in `.envrc.example`.
6. Deploy: `fly deploy -c apps/api/fly.toml`.

## Webhooks

Configure Stripe to send events to `https://api.tryunread.com/webhooks/stripe`.

