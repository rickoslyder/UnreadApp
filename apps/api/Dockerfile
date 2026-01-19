FROM hexpm/elixir:1.15.7-erlang-26.1.2-alpine AS build

RUN apk add --no-cache build-base git npm

WORKDIR /app

ENV MIX_ENV=prod

COPY ../../mix.exs ./mix.exs
COPY ../../apps ./apps

WORKDIR /app/apps/api

RUN mix local.hex --force && mix local.rebar --force
RUN mix deps.get --only prod
RUN mix compile

RUN mix assets.deploy
RUN mix release

FROM alpine:3.18 AS app
RUN apk add --no-cache openssl ncurses-libs

WORKDIR /app
COPY --from=build /app/apps/api/_build/prod/rel/unread ./

ENV HOME=/app
CMD ["/app/bin/unread", "start"]

