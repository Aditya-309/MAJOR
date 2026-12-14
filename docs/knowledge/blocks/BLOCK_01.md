# BLOCK 01 — Aircraft configuration (`+config`)

> Block label **inferred** (no in-source "Block 1" label exists; see [ARCHITECTURE.md](../ARCHITECTURE.md)). This is the only package whose block number is not source-verified.

- **Purpose:** Aircraft constants for the Cessna 172P (mass, inertia, aerodynamic parameters) as a single authoritative object.
- **Source:** `+config/AircraftConfig.m` — `classdef AircraftConfig` (114 lines), methods `getAerodynamics`, `getStruct`.
- **Entry points:** instantiated by generation/dynamics consumers (fan-in recorded in `../DEPENDENCIES.md`).
- **Inputs/outputs:** constructor parameters → immutable config object; `getStruct()` for serialization/provenance.
- **Dependencies:** none within the repo (leaf package); consumed by `+dynamics` and generation drivers.
- **Units/frames:** SI (kg, kg·m², per README conventions).
- **Validation mechanisms:** none in-package (validated indirectly through dynamics/trim usage).
- **Known limitations:** single-aircraft scope (c172p only).
- **Upstream:** — **Downstream:** Block 3 (`+dynamics`), production generation.
