# Block 12 — First-Time User Manual

**What this application does.** It loads a recorded Cessna 172P flight (or generates one
from the frozen scenario engine), lets you watch it, change one condition — a control
command, a wind, or a sensor fault — and compute a new alternative flight with the
physics simulator and the navigation estimators. Everything is simulated. There are no
real-world probability or safety claims.

**Launch (exact command).** Open MATLAB R2024b, set the folder to the MAJOR project root,
then run:

```matlab
addpath(pwd); app=simulation.RunSimulationGUI();
```

A dark window opens with an orange-accent interface. Nothing runs until you press **Load**.

## Choose a source

`RunFullPipeline` → **14** opens the lab; **15** opens the lab with Library. For a new scenario expand **Settings**, choose span and noise seed, and optionally select custom GNSS, IMU, airspeed and magnetometer percentages. A value of 0% adds no Block 8 corruption; other noise may still be present.

For saved data choose a label such as **SIM039 — S1 Straight and Level Cruise**. Changing the dropdown only changes the pending selection. Press **Load** and check the loaded summary, including saved interventions. SIM039 records GNSS/IMU/air/magnetic severities of 40/20/10/5%. SIM030 is a saved EKF forecast at 80 s with a 2 s horizon. Missing historical corruption metadata is not zero. Library → select → **Load selected experiment** opens the same saved result without rerunning the engine. See [release limits](BLOCK12_CLOSURE.md).

## The standard workflow (one pass)

**1. Load a flight.**
- **Use demo** (top bar) — fills the Source box with the demonstration flight and a 30 s span.
- **Load** (orange button, top-left panel) — builds the flight. The timeline, 3D scene and
  tree populate. The status line at the very bottom tells you what to do next.

**2. Play and Pause.**
- **Play** (bottom bar) — watches the flight at 1× (change with the **Speed** list).
- **Pause** — freezes the aircraft. You can also drag the timeline slider or type an exact
  time in **Start (s)**. All times are real simulation seconds.

**3. Change conditions.**
- In the right panel choose a **Mode**:
  - *Physical What-If* — change a control or wind (the flight itself changes).
  - *Navigation What-If* — change sensor data only (the aircraft path stays identical).
  - *Future Prediction* — a short forward forecast from the current estimate.
  - *Combined Experiment* — a physical change plus a sensor window together.
- Fill in **Parameter** (e.g. Aileron), **Shape** (*window* returns to zero afterwards),
  **Change (normalized)** (a fraction of control range — NOT degrees), **Start** and **Duration**.
- The orange-outlined **request summary** above the compute button restates exactly what
  will be computed, in plain language, with units and allowed limits. Disabled buttons show
  a tooltip explaining why they are unavailable.

**4. Compute Alternative Flight** (big orange button).
- A new experiment is saved automatically with a readable name (`SIMnnn_...`).
- White = the reference flight, orange = your alternative. The tree on the right shows the
  parent-child history.

**5. Compare.**
- **Resume** overlays both flights from the same time.
- **Compare** list (right panel): *Immediate parent*, *Original root flight*, or another
  scientifically compatible branch. Switching updates every metric on screen.

**6. Analyse.**
- **Analysis** tab (top) → pick a **group** and a **view**: separation, N/E/D components,
  speed/attitude comparisons, estimator error, forecast vs flight, covariance, Monte Carlo,
  sensitivity. Click legend entries to hide/show series. Dotted orange lines are requested
  interventions, solid amber lines the realized times.

## The extra controls (all optional)

| Control | Where | What it does |
|---|---|---|
| **Library** | top bar | Browse every saved experiment (search, filters, sort). Select a row → **Load selected experiment** (big orange button in the footer). Double-click also loads. **Show technical details** reveals IDs and hashes. Archived experiments load read-only: they play and analyse but never compute. |
| **Catalog** | Library footer | Writes `ExperimentIndex.csv/.json/.html` next to the experiment store. |
| **Details** | right panel | IDs, timing, event history, comparison target. |
| **Camera** | scene bar | Default *Follow aircraft*. *Full flight* shows the complete geometry. |
| **Plan scale** | scene bar | *Plan: equal scale* (default) is physically correct; the independent option is clearly marked distorted. |
| **Aircraft size** | scene bar | Display magnification only — never changes numbers. |
| **After trim (hide init)** | layer checkboxes | On by default when a verified initialization reset exists (demo: at 2 s). It hides only the display portion before the reset; toggle it off to see the complete raw history. The stored data are never edited. |
| **Quick start** | top bar | The in-app guide. |

## Good to know

- Every saved experiment has a readable name **and** an immutable ID. The name can change;
  the ID never does.
- If the application says **Playback only**, that experiment can be watched and analysed but
  not branched from (it predates the provenance separation or lives in the read-only
  archive). Load the source flight fresh to compute.
- A comparison of a flight with itself honestly reports "no alternative is selected".
- Navigation reconstruction (EKF dashed, UKF dotted) is an estimate, not truth. Forecast
  bands are conditional and not calibrated. The navigation model is restricted to
  <10 m/s ground speed; results outside it are exploratory.

## Where things live

- Saved experiments: `production/Simulation/<category>/SIMnnn_.../` (manifest, `Result.mat`,
  human-readable `SUMMARY.md`, `events.csv`, `metrics.csv`).
- Archived pre-release set (read-only): `MAJOR_ARCHIVE/Simulation/`.
- Experiment index: `production/Simulation/ExperimentIndex.html`.

## View and interaction controls (updated 2026-12-17)

- **Camera bar (Flight view):** `Follow aircraft` is the default and ordinary source loading
  never changes it. The camera modes stay in effect until you change them.
- **Reset view** restores the selected mode's default framing and clears any manual zoom.
  **Fit all** frames the complete displayed geometry (switches to Full flight).
  **Fit event** frames the realized intervention point (switches to Intervention focus).
- **Mouse (3-D view):** scroll wheel zooms around the current viewing target without moving
  the camera sideways; left-drag rotates around the target; shift-drag pans. A manually
  zoomed/rotated view is kept during playback and scrubbing until Reset view.
- **Analysis chart:** the `Zoom: combined / horizontal / vertical` selector controls what the
  scroll wheel changes. Manually zoomed limits are kept while the timeline moves; Reset view
  restores automatic limits. Forecast plots default to the forecast interval.
- **Relative NED mode** shows physical deviation (selected − reference) plus, when enabled,
  EKF − truth, UKF − truth and forecast − realized-truth curves. The title bar reports each
  estimator's navigation status (or "status unknown" when no authoritative record exists).
- **Right panel wording:** "LOADED EXPERIMENT (saved data)" lists stored identity, root,
  parent, interventions and saved forecast values (fixed at save time). "REFERENCE
  EXPERIMENT" is the comparison target. "NEW REQUEST (not computed yet)" describes only the
  proposed intervention — it never describes saved data. Wind is shown in m/s; GNSS loss is
  described as a binary outage; persistent steps omit duration.
- **Monte Carlo and forecast views** offer per-component (North/East/Down) variants with
  independent vertical scales next to the combined views. Legend entries are paired to the
  plotted series explicitly; any mismatch is flagged in the caption.
