## TRUSTWORTHY — GDScript Style Guide & Project Notes
# Version 0.1.0 — Phase 0 Prototype

## Architecture Overview
- All persistent world state lives in Autoloads (singletons)
- Hazards are self-contained scenes with HazardBase.gd
- Oath negotiation is mediated entirely through OathEngine autoload
- No scene directly modifies another scene's state — always go through autoloads

## Autoloads (Global Singletons)
- GameState       — current run data, scene transitions
- TrustLedger     — per-hazard trust history (persisted to disk)
- GrudgeMap       — per-hazard grudge history (persisted to disk)
- OathEngine      — oath negotiation logic, clause validation, fracture events
- IntegrityManager — Vera's integrity score, threshold events
- DistrictManager — district state tracking, civic services
- AudioManager    — music buses, Auditor proximity DSP
- ClauseLibrary   — all oath fragment definitions

## Key Constants (match GDD specs exactly)
- PHYSICS_SCALE: 32px = 1 meter
- PHYSICS_TICK: 60Hz
- VERA_RUN_SPEED: 240.0 px/s
- VERA_JUMP_VELOCITY: -520.0 px/s (negative = up)
- OATH_TIME_SCALE: 0.15
- NEEDLE_CONE_RADIUS: 180.0 px
- INK_BASE_CAPACITY: 10
- INK_MAX_CAPACITY: 30
- INTEGRITY_MAX: 100.0
- COYOTE_TIME: 0.1 seconds
- JUMP_BUFFER: 0.12 seconds
- WALL_CLING_MAX: 1.8 seconds
