# BLOCK 03 — Aircraft dynamics (`+dynamics`)

- **Purpose (source-verified "Block 3"):** 6-DOF equations of motion, atmosphere, gravity, propulsion and trim — a supporting/analytic dynamics layer. **Not in the production ground-truth path** (production truth is Block 7 JSBSim).
- **Source:** `+dynamics/` — 11 files, 98 functions.
- **Key functions:** `AircraftDynamics6DOF` (+`runAircraftDynamics6DOF`, validators), `ForcesAndMoments`, `AerodynamicForces` (400 ln), `AerodynamicMoments` (599 ln), `TranslationalDynamics`, `RotationalDynamics`, `StateDerivatives`, `AtmosphereModel`, `GravityModel`, `PropulsionModel` (725 ln), `TrimState` (1164 ln, optimization-based trim).
- **Consumers (verified call edges):** `+estimation/InitializeState.m`, `+estimation/StateTransitionModel.m` (gravity), `+sensormodels/GenerateIdealIMU.m` (specific-force derivation), internal dynamics calls, ValidationLab analytic truth.
- **Math/assumptions:** rigid-body 6-DOF; standard atmosphere; constant gravity magnitude 9.80665 m/s² in NED (Down positive); aerodynamic coefficient tables with limits/clamping (`applyAerodynamicLimits`, `clamp` helpers).
- **Units/frames:** SI; body [X fwd, Y right, Z down]; NED navigation frame (Block 2 conventions).
- **Validation mechanisms:** ValidationLab analytic-truth comparisons ("B1 is KINEMATIC truth by design … Block 3 6-DOF" limitation, `ValidationLab/GenerateAnalyticGroundTruth.m:25`); numerical test suite external.
- **Known limitations:** analytic truth in ValidationLab is kinematic, not this 6-DOF physics (documented limitation); unused-by-truth status means flight-truth accuracy rests on JSBSim (Block 7), not this package.
- **Upstream:** Block 1 (config), Block 2 (transforms). **Downstream:** Blocks 4, 10, ValidationLab.
- **Freeze status:** FROZEN — never modify.
