FROM python:3.12-alpine AS build
WORKDIR /build
COPY app/server.py .
RUN python -m compileall -b server.py

FROM python:3.12-alpine AS runtime
RUN apk upgrade --no-cache && addgroup -S -g 10001 app && adduser -S -D -H -u 10001 -G app app
WORKDIR /app
COPY --from=build /build/server.pyc /app/server.pyc
ENV PORT=8080 PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
EXPOSE 8080
USER 10001:10001
HEALTHCHECK --interval=30s --timeout=3s CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/healthz',timeout=2)"
ENTRYPOINT ["python", "server.pyc"]
