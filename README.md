# ExtrSystemCore

Shared offline infrastructure for the ExtrSystem ecosystem.

The first version provides:

- versioned AES-256-GCM envelopes;
- readable legacy `EXTR1` envelopes;
- platform secure key storage with a test store;
- strict rejection of unknown or unauthenticated envelopes;
- SHA-256 helpers for content integrity.

The package has no network or paid-service dependency. It is designed to be
embedded by standalone modules as well as the ExtrSystem Shell.
