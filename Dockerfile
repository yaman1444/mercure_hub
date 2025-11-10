FROM dunglas/mercure:v0.16

COPY Caddyfile /etc/caddy/Caddyfile

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --retries=5 \
    CMD wget -q --spider http://localhost/healthz || exit 1

