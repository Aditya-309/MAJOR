# MATHEMATICS — conventions, frames and models

Block 12 display: let M map NED to [East, North, -Down]. A body point with display scale s and body-to-NED rotation R is at M(p + s R x). In Follow, the parent transform subtracts M p_selected from every 3D point, including the reference and event markers. This is a translation, not a rotation or a change to the physical baseline. The Relative view plots M(p_selected - p_reference).

Block 12 GUI: for row i, time budget = (number of recorded rows − i) times the native step. The verified nominal request time is round(t₁ + (i − 1) dt, 8); require the recorded time to match within 1e−8 s. The scheduler uses the nominal decimal interval and three-tick endpoint, allowing only one floating-point spacing for addition at that endpoint. No change to JSBSim predicates for registered runs, physical history, or the estimator's t ≤ origin cutoff. Requested timing and observed activation are distinct.

Block 12 refinement compares **event-equivalent** initial-value problems. Script predicates at target minus 1.25 ms select a common target tick on 10, 5 and 2.5 ms grids; assert actual event notifications and compare all aligned samples, including trim. The paired effect is `(alternative − baseline)_coarse − (alternative − baseline)_fine`. The historical native-switch test still fails. See [numerical evidence](BLOCK12_CORRECTIONS.md) and [prediction equations and assumptions](blocks/BLOCK_12.md#predictions-and-probability).

[Block 12](blocks/BLOCK_12.md) distinguishes physical prefix replay and local step sensitivities from short-horizon causal forecasts. First-order propagation, sigma-point approximations and empirical intervals are not aircraft certification or estimator consistency tests.

All statements verified against source headers; formulas are the implemented ones, not textbook aspirations.

## Frames, units, attitude

- **SI units throughout.** WGS-84 ellipsoid (`+coordinates/WGS84.m`; curvature radii recomputed in `+estimation/ConvertLLA2NED.m` from "FROZEN Block 2 constants" because packaged classdef methods are not callable there — documented workaround, `ConvertLLA2NED.m:43-93`).
- **Local NED** navigation frame anchored at the run navigation origin; **flat-Earth**: Earth rotation (Coriolis) and transport-rate terms neglected (`StateTransitionModel.m` header). Justification: flights ≤300 s, <10 m/s, terms far below sensor noise. **Limitation:** not valid for long-duration or high-latitude navigation without revisiting.
- Body axes: X forward, Y right, Z down. Attitude: **ZYX** Euler (roll φ, pitch θ, yaw ψ), body→NED DCM `Cbn(η)` identical to `+coordinates/Euler2DCM`. Quaternion export scalar-first `[w x y z]`. Roll/yaw carried continuous/unwrapped internally; wrapped only for presentation and measurement residuals (`StateDefinition.m:38-43`).
- Gravity: `g_n = [0; 0; +9.80665]` (Down positive), frozen `+dynamics/GravityModel("NED")`.
- Specific force convention: `f = a − g`; at rest level, `f_body = [0; 0; −9.80665]`. Frozen generator: `f_b = dv_b/dt + ω_b×v_b − g_b` (`GenerateIdealIMU.m`).

## Process model (implemented)

`+estimation/StateTransitionModel.m` — strapdown, first-order Euler, ZOH input over the **actual** event-to-event dt:

```
ṗ   = v
v̇   = Cbn(η)·(f_m − b_a) + g_n
η̇   = T(η)·(ω_m − b_g)          (ZYX Euler rate map)
ḃ_a = w_ba                      (accelerometer bias random walk)
ḃ_g = w_bg                      (gyroscope bias random walk)
```

- `f_m`, `ω_m` are held body-frame measurements (most recent eligible IMU sample at/before interval start).
- Discretization error O(dt²)/step, characterized in the numerical test suite against high-order reference integration (header claim; test evidence external).
- Analytical Jacobian: `+estimation/StateTransitionJacobian.m` (EKF).

## Measurement models (implemented)

`+estimation/MeasurementModel.m` — state-only measurement functions, bound per type before each update (`RunFilter` swaps `MeasurementFcn`/`MeasurementJacobianFcn`):

| Type | Model | Notes |
|---|---|---|
| `GNSSPosition` | `z = [pN; pE; pD]` (m, local NED) | Params optional |
| `GNSSVelocity` | `z = [vN; vE; vD]` (m/s, NED) | Params optional |
| `MagneticField` | `z = Cbn(η)'·B_NED(p)` (T, body) | WMM reference at **estimated** position (`MagneticReferenceNED`, epoch 2024); same model/epoch as frozen simulator |
| Air data | — | **never fused**; diagnostic-only (RunFilter rule 5) |

## Noise models (implemented)

`+estimation/BuildNoiseModels.m` (Q/R derived from Block 5 `SensorNoiseConfig`, provenance recorded; Q and R never zero):

- Continuous: `q_a = AccelVRW²`, `q_g = GyroARW²`, `q_ba = (σ_ba·√(2/τ))²`, `q_bg = (σ_bg·√(2/τ))²` — bias RW diffusion matched to the Block 5 Gauss-Markov in-run bias model via initial-variance-rate matching `σ_RW = σ_GM·√(2/τ)`.
- Discrete: `Q(x,dt) = G(x)·Qc·G(x)'·dt` with `G`: v-block←`Cbn(η)`, η-block←`T(η)`, bias blocks←`I3`; `Qc = diag(q_a×3, q_g×3, q_ba×3, q_bg×3)`. Linear-in-dt valid for dt ≪ τ (nominal dt ≤ 0.01 s vs τ = 100 s).
- Measurement: `R.GNSSPosition = diag(σ_h²+σ_bh², σ_h²+σ_bh², σ_v²+σ_bv²)` (bias sigmas folded in), `R.GNSSVelocity = σ_vel²·I3`; magnetometer R from Block 5 magnetometer noise config.

## Consider-parameter channel (Schmidt-Kalman)

`+estimation/InitializeConsider.m` + `ConsiderPredict/ConsiderMeasurementUpdate/ConsiderPostUpdate/ConsiderInitCrossCovariance`:

- `c = [b_gm(3); s_a(3); s_g(3)]` — GNSS position GM bias (σ=[0.30 0.30 0.45] m, τ=60 s), accel/gyro scale factors (constant per flight, σ from `SensorNoiseConfig`). **Not estimated** (means stay zero); covariance `Pc` (9×9) and cross-covariance `Pxc` (n×9) propagated; per-step contribution `PExtra` added to the toolbox predict.
- Scale-factor injection matches the production discretization exactly (verified by finite differences, TestConsiderChannel K4 — external evidence): `dv/ds_a = dt·Cbn·diag(f_body)`, `dη/ds_g = dt·T(η)·diag(w_body)`, one-step `dp/ds_a = 0` (explicit Euler on old velocity).
- GNSS-anchor initialization correlation seeded by `ConsiderInitCrossCovariance` (production fix: `Cov(dx_p, b) = −ρ·Var(b)`).
- Covariance safeguards: `ProtectNullSpaceCovariance`, `ProtectVerticalConsiderCovariance` (numerical PSD/singularity protection).

## UKF specifics

`+estimation/CreateUKF.m`: scaled unscented transform **α=1e-3, β=2, κ=0** (spread `α·√(n+κ)` = 1e-3·√15), recorded in the estimation report. Same state definition, models, noise, gating as EKF; only the filtering algorithm differs. No performance assumption between EKF/UKF — comparison from results only.

## Evaluation statistics

- NEES (state), per-type NIS with effective-sample-size correction and exact mean CIs (`CalculateNISPerType.m`), sigma coverage, RMSE, chi-square gate quantiles (`ChiSquareQuantile.m`), confidence intervals over contiguous intervals (`CalculateConfidence.m`).
- Monte Carlo formal tests use **fixed-time ensemble ANEES** with exact chi-square bands `[chi2inv(0.025,M·d)/M, chi2inv(0.975,M·d)/M]`, d=9 navigation DoF; sequential timestamps never treated as independent trials (`ValidationLab/RunMonteCarlo.m` header).
