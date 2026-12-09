# syntax=docker/dockerfile:1
FROM --platform=$BUILDPLATFORM golang:1.27.5-trixie@sha256:523e75d7317f946a01ec5c2be132f9b54a7440a23c82cc1c05410652921e8001 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download && go mod verify
COPY . .
ARG TARGETOS TARGETARCH
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /usr/bin/wellspring ./cmd/wellspring
RUN mkdir /data

FROM gcr.io/distroless/static-debian13:nonroot@sha256:aafe993665bf6200db38a02c11a9351e782a84b6a45e7f33b6695638c88e3931
COPY --from=build /usr/bin/wellspring /usr/bin/wellspring
# A fresh volume copies this directory, so the nonroot user can write to it.
COPY --from=build --chown=65532:65532 /data /data
ENV WELLSPRING_DB_PATH=/data/wellspring.db
VOLUME /data
EXPOSE 8080 9090
# Numeric, so Kubernetes runAsNonRoot can verify it.
USER 65532:65532
ENTRYPOINT ["/usr/bin/wellspring"]
