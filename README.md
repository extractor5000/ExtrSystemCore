# ExtrSystemCore

Shared, offline infrastructure for the ExtrSystem Shell and its standalone
modules. The package is deliberately UI-independent at its public boundary:
each module can use security, storage, document metadata, PDF tokens,
archives, backups, handoff envelopes and diagnostics without depending on the
Shell.

Security uses AES-256-GCM. Existing `EXTR1` envelopes remain readable through
the migration adapter; new data is written as versioned `EXTR2` envelopes.
SHA-256 is used for integrity manifests and never replaces GCM authentication.

## UI-contract és külső Test Protocol

Az aktuális kompatibilitási baseline minden Shell- és modul-fogyasztónál
`ExtrUiContract.current = extrsystem.ui.v150`, vagyis v1.50.0. Az
`ExtrUiContract.v2` csak a v2.0.0 UI-migráció kezdetekor válhat aktuálissá.
Az `ExtrTestProtocol` minden `--extr-test --json` riportba beírja ezt az
azonosítót, így a FlutterTestTool és minden célalkalmazás ugyanazt a publikus
Core-szerződést használja forráskód-másolás nélkül.
