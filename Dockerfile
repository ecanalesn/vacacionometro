# Compila la release en una imagen con Elixir y la copia a otra mínima.
ARG ELIXIR=1.18.4
ARG OTP=27.3.4.16
ARG DEBIAN=bookworm-20260824-slim

FROM hexpm/elixir:${ELIXIR}-erlang-${OTP}-debian-${DEBIAN} AS compilacion
RUN apt-get update && apt-get install -y --no-install-recommends build-essential git ca-certificates \
  && rm -rf /var/lib/apt/lists/*
WORKDIR /app
ENV MIX_ENV=prod
RUN mix local.hex --force && mix local.rebar --force

# Las dependencias van aparte para reutilizarlas si solo cambia el código.
COPY mix.exs mix.lock ./
RUN mix deps.get --only prod
COPY config/config.exs config/prod.exs config/
RUN mix deps.compile

COPY lib lib
COPY priv priv
RUN mix compile
COPY config/runtime.exs config/
RUN mix release

FROM debian:${DEBIAN}
RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 libncurses6 openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*
ENV LANG=C.UTF-8 PHX_SERVER=true DATABASE_PATH=/app/data/vacacionometro.db
WORKDIR /app
RUN mkdir data && chown nobody data
COPY --from=compilacion --chown=nobody /app/_build/prod/rel/vacacionometro ./
USER nobody
CMD ["/app/bin/vacacionometro", "start"]
