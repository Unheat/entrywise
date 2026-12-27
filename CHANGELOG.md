# Changelog

Versions follow [Semantic Versioning](https://semver.org). Published versions are never changed.

## 0.2.2

### Security

- Go 1.27.5 (was 1.27.3) in `go.mod` and in the build image. 1.27.4 fixes GO-2026-6859, an HTTP/1
  server crash caused by a `MaxBytesReader` header race in `net/http`; the API server reads every
  request body through `MaxBytesReader`, so it was affected. 1.27.5 fixes six standard-library
  vulnerabilities that `govulncheck` reported against 1.27.4: GO-2026-7052 (excessive CPU in
  `ReverseProxy` trailer forwarding), GO-2026-7051 (excessive CPU in IDNA processing), GO-2026-7049
  (an HTTPS proxy HTTP/2 connection pooled under the target authority), GO-2026-7039 (small
  multipart field names pinning large `Content-Disposition` headers), GO-2026-7038 (excessive
  memory from unused JSON decoding errors) and GO-2026-7037 (excessive allocations in media type
  parsing). The service binary is on the scan paths for all but GO-2026-7039 and GO-2026-7037,
  which are reached only through the OpenAPI contract checks in the tests.
- `github.com/klauspost/compress` v1.20.2 (was v1.20.1), for GO-2026-6865, a panic on two-block
  frames. The call path comes in through the test containers, not the service binary, but the CI
  scan fails on it either way.

### Compatibility

The API, the migrations and the application code are those of 0.2.0 and 0.2.1. Only the compiler
version in the build image and one indirect dependency change.

## 0.2.1

### Fixed

- `docker-compose.yml`: on a fresh volume the stack failed to start about one time in six
  (2 of 12 starts measured; none in 24 after the fix). The PostgreSQL image runs its init scripts
  on a temporary server that listens only on a Unix socket, then restarts as the real server. The
  health check asked over the socket, so it passed during the first phase; `migrate` then started,
  connected over TCP and was refused. The check now asks over TCP (`pg_isready -h 127.0.0.1`), so
  it passes only when the real server is listening. A test (`deploy/compose_test.go`) fails if the
  check goes back to the socket.

### Security

- Go 1.27.3 (was 1.27.2) in `go.mod` and in the build image, for GO-2026-6809, a vulnerability in
  `crypto/x509` that `govulncheck` reported against 1.27.2 (it is in the call path of the HTTP
  server). The CI scan failed on it, which would have stopped this release.

### Compatibility

The API, the migrations and the application code are those of 0.2.0. The 0.2.1 service image is
built with the patched Go; the database image differs from 0.2.0's only in its version label. Anyone
who starts entrywise with this repository's `docker-compose.yml` (`make up`, `make smoke-images`) gets
the health-check fix.

## 0.2.0

### Added

- `GET /v1/accounts`: list accounts, newest first, with keyset pagination and the optional
  filters `code_prefix` (a plain prefix; `_` is not a wildcard) and `currency`. Each account
  includes its current balance. Pages are stable while accounts are being created.
- Migration `00004`: an index on `accounts (created_at DESC, id DESC)` that serves the listing.
- Release images on GitHub Container Registry, tested exactly as published and never overwritten:
  `ghcr.io/entrywise/entrywise` and `ghcr.io/entrywise/entrywise-postgres`, with OCI labels (version,
  commit, source).
- `docker-compose.images.yml`, `make images` and `make smoke-images` to run the stack from them.
- A `release` workflow: tag, test, build, smoke-test the images, push, create the release with the digests.

### Compatibility

The 0.1.0 API is unchanged. The migration is additive.

## 0.1.0

First release: balanced double-entry transactions, exact integer money, idempotent writes,
overdraft protection under concurrency, reversals, historical balances, keyset-paginated
history, snapshot reconciliation, an OpenAPI contract verified by the tests, a Docker Compose
stack, a k6 benchmark, and CI.
