# syntax=docker/dockerfile:1

FROM golang:1.27-alpine AS build

ARG GOPROXY=https://goproxy.io,https://goproxy.cn,direct

WORKDIR /src

COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

ENV GOMAXPROCS=2 \
    GOMEMLIMIT=1GiB \
    GOGC=50

COPY . .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    mkdir -p /out \
    && CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/server ./server 

# Run stage
FROM alpine:3.22

RUN apk add --no-cache ca-certificates \
    && addgroup -S app \
    && adduser -S -G app app \
    && mkdir -p /data \
    && chown app:app /data

USER app

WORKDIR /app

COPY --from=build --chown=app:app /out/server /app/server

EXPOSE 8080

ENTRYPOINT ["/app/server"]
