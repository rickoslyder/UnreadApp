# Configuration

## Environment Variables

See `.envrc.example` for required variables. At minimum:

- `DATABASE_URL`
- `REDIS_URL`
- `SECRET_KEY_BASE`
- `ANTHROPIC_API_KEY`
- `VOYAGE_API_KEY`
- `RESEND_API_KEY`
- Stripe price and webhook keys

## Local Development

1. Copy `.envrc.example` to `.envrc`.
2. Install dependencies in `apps/api`.
3. Run `mix ecto.setup` and start the server with `mix phx.server`.

