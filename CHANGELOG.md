# Changelog

## 0.3.0

- Added atomic, module-scoped storage helpers.
- Added attachment metadata and split-document summaries.
- Added central PDF design tokens and profiles.
- Added integrity-checked handoff envelopes.
- Added ZIP archive creation and verified extraction.
- Added `checksums.sha256` export and backup type/module validation on restore.
- Added shared TXT, JSON, CSV and verified ZIP import/export primitives.
- Added the path provider dependency required by module-scoped storage.
- Hardened atomic storage and handoff replacement with rollback backups.
- Added orphan and temporary file discovery for controlled storage maintenance.
- Added automatic redaction of sensitive diagnostic fields.
- Added immutable document records with separate original and derived variants.
- Added encrypted read/write operations to module-scoped storage.
- Added shared A4 portrait/landscape PDF report generation with profile tokens.
- Added archive path traversal protection for export and import.
- Added pinned build-free GitHub Actions verification for format, analysis and tests.
- Added backup metadata helpers and diagnostics.
- Preserved EXTR1 AES-GCM compatibility and EXTR2 versioning.
