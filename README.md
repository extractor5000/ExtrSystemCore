# ExtrSystemCore

Shared, offline infrastructure for the ExtrSystem Shell and its standalone
modules. The package is deliberately UI-independent at its public boundary:
each module can use security, storage, document metadata, PDF tokens,
archives, backups, handoff envelopes and diagnostics without depending on the
Shell.

Security uses AES-256-GCM. Existing `EXTR1` envelopes remain readable through
the migration adapter; new data is written as versioned `EXTR2` envelopes.
SHA-256 is used for integrity manifests and never replaces GCM authentication.
