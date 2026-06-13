# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-06-12

### Added

- Subscriber registry: `Solrengine::Realtime.subscribe(name, &block)` and
  `Solrengine::Realtime.unsubscribe(name)`. Multiple consumers can now react
  to account changes without clobbering each other.
- `Solrengine::Realtime.dispatch(wallet_address)` calls all registered
  subscribers. A subscriber raising is rescued and logged (to `Rails.logger`
  when available, otherwise to stderr); the remaining subscribers still run.
  Dispatch with zero subscribers is a no-op.

### Changed

- `AccountMonitor` now dispatches account changes to all registered
  subscribers instead of a single global callback.

### Deprecated

- Bare assignment via `Solrengine::Realtime.on_account_change=` is
  soft-deprecated in favor of `subscribe`/`unsubscribe`. It still works:
  the callable is registered under the reserved name
  `:legacy_on_account_change`, and re-assignment replaces it (preserving the
  0.1 replace semantics).

## [0.1.0] - 2026-03-21

### Added

- Initial release: real-time Solana account monitoring via WebSocket
  (`accountSubscribe`) with a single global `on_account_change` callback,
  reconnect handling, and debounced broadcast.
