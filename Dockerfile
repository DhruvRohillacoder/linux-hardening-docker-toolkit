FROM alpine:3.21 AS site
WORKDIR /site
COPY site/ /site/

FROM nginxinc/nginx-unprivileged:1.27-alpine
COPY --from=site --chown=101:101 /site/ /usr/share/nginx/html/
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/ || exit 1
