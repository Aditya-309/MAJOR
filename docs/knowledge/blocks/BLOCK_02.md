# BLOCK 02 — Coordinate frames and conventions (`+coordinates`)

- **Purpose (source-verified "frozen Block 2 package"):** WGS-84 constants and every attitude/position transformation; defines the project-wide conventions.
- **Source:** `+coordinates/` — 15 files, 2 classes/functions per [../DIRECTORY_MAP.md](../DIRECTORY_MAP.md).
- **Public functions:** `DCM2Euler, DCM2Quaternion, Euler2DCM, Euler2Quaternion, Quaternion2DCM, Quaternion2Euler, QuaternionDerivative, PropagateQuaternion, NormalizeQuaternion, SkewSymmetric, LLA2ECEF, ECEF2LLA, ECEF2NED, NED2ECEF`; `classdef WGS84` (`meridianRadius`, `primeVerticalRadius`).
- **Conventions established here (frozen):** ZYX Euler (yaw-pitch-roll) order; body→NED DCM; quaternion scalar-first `[w x y z]`; SI units; WGS-84 ellipsoid.
- **Math models:** standard DCM/quaternion algebra; WGS-84 curvature radii (documented as "FROZEN Block 2 constants" — reproduced locally in `+estimation/ConvertLLA2NED.m:43-93` because packaged classdef methods are not callable from that context, a demonstrated defect kept as-is).
- **Timing:** stateless functions.
- **Validation mechanisms:** exercised indirectly by Block 4/7/10 consumers; direct unit tests external.
- **Known limitations:** the packaged-classdef callability defect (L-11) forces formula duplication downstream.
- **Upstream:** — **Downstream:** Blocks 3, 4, 7, 9, 10 (transformations everywhere; see `../DEPENDENCIES.md`).
- **Freeze status:** FROZEN — never modify.
