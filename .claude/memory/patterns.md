# Established Patterns
> ⚠️ PROJECT SCOPED: This file lives in .claude/memory/ only.
> Run /r-memory-scan to auto-fill from codebase.

[Patterns will be added here as they are discovered]

## Template
#### [Pattern Name]
- **When to use**:
- **Example**: [file path + snippet]
- **Anti-pattern**:

#### Extending the hall protocol without a version bump
- **When to use**: New node/phone message kinds (health, identify, future probe sightings).
- **Example**: `HallProtocol.nodeStatus` / `identify` (lib/features/hall/repository/hall_protocol.dart). Host `_onHubMessage` ignores unknown `t`; firmware `onSocketEvent` ignores unknown `t`. Host re-stamps `from` and only accepts node-only messages from peers whose member kind is `node`. Decoders tolerate missing/garbage fields.
- **Anti-pattern**: Bumping `version` (old nodes get `bad_version` and stop working mid-exam).

