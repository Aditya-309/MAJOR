#!/usr/bin/env python3
"""Render visual/MAJOR_MINDMAP.html — a self-contained, offline, interactive
engineering knowledge map. Deterministic: same inputs -> byte-identical HTML.

Usage: python docs/knowledge/maintenance/render_mindmap.py [repo_root]
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[3]
KDIR = ROOT / "docs" / "knowledge"


def load(rel):
    return json.loads((KDIR / rel).read_text(encoding="utf-8"))


def build_data():
    kg = load("graph/knowledge_graph.json")
    manifest = load("graph/source_manifest.json")
    dep = load("graph/dependency_graph.json")

    # Aggregate file dependency edges to package level.
    def pkg_of(path):
        p = path.split("/")[0]
        return p if p.startswith("+") else ("(root)" if path.endswith(".m") else p)

    pkg_edges = {}
    for e in dep["edges"]:
        a, b = pkg_of(e["from"]), pkg_of(e["to"])
        if a != b:
            k = (a, b)
            pkg_edges[k] = pkg_edges.get(k, 0) + e["count"]

    # Top files per package (by lines) for the hierarchy view.
    per_pkg = {}
    for f in manifest["files"]:
        per_pkg.setdefault(pkg_of(f["path"]), []).append(
            {"path": f["path"], "lines": f["lines"],
             "functions": f["functions"][:6], "kind": f["kind"]})
    for v in per_pkg.values():
        v.sort(key=lambda x: -x["lines"])

    return {
        "curated": kg["curated"],
        "structural": kg["structural"],
        "packages": per_pkg,
        "pkg_edges": [{"from": a, "to": b, "count": c}
                      for (a, b), c in sorted(pkg_edges.items())],
        "totals": manifest["totals"],
    }


# ---------------------------------------------------------------------------
# Per-view layouts: nodes carry {id,label,col,row,status,meta}, edges {from,to,label}
# meta: paths (source refs), functions, io, notes, validation, limitations
# ---------------------------------------------------------------------------

def view_architecture(d):
    N, E = [], []
    stages = [
        ("launcher", "RunFullPipeline.m", "implemented", ["RunFullPipeline.m"],
         ["Operations: FullPipeline / GenerateOnly / PreprocessExisting / EstimateExisting / PreprocessAndEstimate / ViewResults / BrowseRuns"],
         "Interactive menu or programmatic Options dispatch", "Result.Status never reports failure as success"),
        ("b6", "B6 +flightscenario", "implemented", ["+flightscenario/ScenarioConfig.m"],
         ["ScenarioSelector 1..7 -> Scenario struct, control schedule, wind, timeline"],
         "7 deterministic scenarios incl. GPSOutageReference", ""),
        ("b7", "B7 +groundtruthtelemetry", "implemented", ["+groundtruthtelemetry/GenerateGroundTruth.m"],
         ["Scenario+Timeline -> 200 Hz ground truth (SI/NED/Body/WGS-84/ZYX/[wxyz])"],
         "JSBSim 1.3.1 c172p; ValidateGroundTruthState", "truth quality = JSBSim fidelity"),
        ("b4", "B4 +sensormodels", "implemented", ["+sensormodels/GenerateIdealIMU.m"],
         ["GroundTruth -> ideal GNSS/IMU/mag/airdata on native timelines"],
         "deterministic ideal generation", ""),
        ("b5", "B5 +noisemodels", "implemented", ["+noisemodels/SensorNoiseConfig.m"],
         ["Noise/bias/scale models + independent RNG streams"],
         "single authoritative parameter source", "textbook error realism"),
        ("b8", "B8 +sensorsimulation", "implemented", ["+sensorsimulation/ApplySensorSimulation.m", "production/ApplyScenarioSensorEvents.m"],
         ["ideal + errors -> realistic telemetry; GPS outage -> GNSS.Available=false"],
         "ValidateSensorSimulationInput", "rectangular outage windows only"),
        ("b9", "B9 +preprocessing", "implemented", ["+preprocessing/PreprocessRun.m"],
         ["raw telemetry -> aligned/quality-flagged contract data (production/Preprocessed/)"],
         "RunPreprocessingTests + stress suites", "protected package"),
        ("b10", "B10 +estimation", "implemented", ["+estimation/RunStateReconstruction.m"],
         ["preprocessed data -> 15-state EKF/UKF + smoothing + evaluation + reports"],
         "NEES/NIS/RMSE/coverage; external acceptance evidence", "L-02..L-05"),
    ]
    for i, (nid, label, status, paths, io, notes, lim) in enumerate(stages):
        N.append({"id": nid, "label": label, "col": i, "row": 0, "status": status,
                  "meta": {"paths": paths, "io": io, "notes": notes, "limitations": lim}})
    for a, b, lbl in [("launcher", "b6", "generate"), ("launcher", "b9", "preprocess"),
                      ("launcher", "b10", "estimate"), ("b6", "b7", "truth"),
                      ("b6", "b4", "timeline"), ("b7", "b4", "truth"),
                      ("b4", "b5", "errors"), ("b5", "b8", "noise"),
                      ("b4", "b8", "ideal"), ("b6", "b8", "events"),
                      ("b8", "b9", "raw"), ("b9", "b10", "clean")]:
        E.append({"from": a, "to": b, "label": lbl})
    return {"name": "System architecture", "nodes": N, "edges": E}


def view_blocks(d):
    N, E = [], []
    blocks = d["curated"]["blocks"]
    for b in blocks:
        bid = f"blk{b['id']}"
        pkg = b["package"]
        files = d["packages"].get(pkg, []) if pkg != "-" else []
        N.append({"id": bid, "label": f"Block {b['id']}: {b['title']}", "col": 0,
                  "row": b["id"] - 1, "status": b["status"],
                  "meta": {"paths": [f["path"] for f in files],
                           "functions": [fn for f in files for fn in f["functions"]][:15],
                           "notes": f"package {pkg}; in-source label "
                                    f"{'verified' if b['label_verified'] else 'INFERRED'}",
                           "io": ""}})
        if pkg != "-":
            pid = f"pkg_{pkg}"
            N.append({"id": pid, "label": pkg, "col": 1, "row": b["id"] - 1,
                      "status": "implemented",
                      "meta": {"paths": [f["path"] for f in d["packages"].get(pkg, [])],
                               "functions": [],
                               "notes": f"{d['structural']['packages'] and ''}"
                                        f"see DIRECTORY_MAP.md", "io": ""}})
            E.append({"from": bid, "to": pid, "label": "implements"})
    for b in blocks:
        if b["status"] == "planned":
            for other in (10, 9):
                E.append({"from": f"blk{other}", "to": f"blk{b['id']}", "label": "feeds"})
    return {"name": "Block hierarchy", "nodes": N, "edges": E}


def view_dependencies(d):
    N, E = [], []
    pkgs = sorted({e["from"] for e in d["pkg_edges"]} | {e["to"] for e in d["pkg_edges"]})
    for i, p in enumerate(pkgs):
        stats = next((s for s in d["structural"]["packages"] if s["name"] == p), {})
        N.append({"id": f"p_{p}", "label": p, "col": i % 5, "row": i // 5,
                  "status": "implemented",
                  "meta": {"paths": [f["path"] for f in d["packages"].get(p, [])],
                           "functions": [fn for f in d["packages"].get(p, [])
                                         for fn in f["functions"]][:15],
                           "io": [f"files={stats.get('files', '?')}",
                                  f"functions={stats.get('functions', '?')}",
                                  f"lines={stats.get('lines', '?')}"],
                           "notes": "aggregated file-level call/inherit/import edges",
                           "limitations": ""}})
    for e in d["pkg_edges"]:
        E.append({"from": f"p_{e['from']}", "to": f"p_{e['to']}",
                  "label": str(e["count"])})
    return {"name": "Source dependencies", "nodes": N, "edges": E}


def view_sensors(d):
    N, E = [], []
    sens = d["curated"]["sensors"]
    N.append({"id": "truth", "label": "Ground truth (B7, 200 Hz)", "col": 0, "row": 1,
              "status": "implemented",
              "meta": {"paths": ["+groundtruthtelemetry/GenerateGroundTruth.m"],
                       "io": ["p,v,attitude,rates (truth only)"], "notes": "JSBSim c172p",
                       "limitations": "never a measurement"}})
    for i, s in enumerate(sens):
        N.append({"id": f"s_{s['name']}", "label": s["name"], "col": 1, "row": i,
                  "status": "implemented",
                  "meta": {"paths": [f"+sensormodels/GenerateIdeal{s['name'].replace('AirData','AirData')}.m"],
                           "io": s["measures"], "notes": "; ".join(s["errors"]),
                           "limitations": s["availability"]}})
        E.append({"from": "truth", "to": f"s_{s['name']}", "label": "ideal"})
        N.append({"id": f"r_{s['name']}", "label": f"{s['name']} (realistic)", "col": 2,
                  "row": i, "status": "implemented",
                  "meta": {"paths": [f"+sensorsimulation/Simulate{s['name'].replace('AirData','Airspeed')}.m"],
                           "io": ["corrupted measurements"], "notes": "B5 errors injected",
                           "limitations": ""}})
        E.append({"from": f"s_{s['name']}", "to": f"r_{s['name']}", "label": "+noise/bias"})
    N.append({"id": "pp", "label": "B9 preprocessing", "col": 3, "row": 1,
              "status": "implemented",
              "meta": {"paths": ["+preprocessing/PreprocessRun.m"],
                       "io": ["RowValid/MeasurementValid/Available flags"],
                       "notes": "outages: Available=false, segments intact",
                       "limitations": ""}})
    N.append({"id": "est", "label": "B10 EKF/UKF", "col": 4, "row": 1,
              "status": "implemented",
              "meta": {"paths": ["+estimation/RunFilter.m"],
                       "io": ["GNSS pos/vel fused", "mag attitude updates",
                              "AirData diagnostic-only"],
                       "notes": "skipped updates recorded with reason",
                       "limitations": "IMU+mag only during outages"}})
    for s in sens:
        E.append({"from": f"r_{s['name']}", "to": "pp", "label": "raw"})
    E.append({"from": "pp", "to": "est", "label": "events"})
    N.append({"id": "outage", "label": "GPS outage event", "col": 2, "row": 4,
              "status": "experimental",
              "meta": {"paths": ["production/ApplyScenarioSensorEvents.m"],
                       "io": ["GNSS.Available=false in window"],
                       "notes": "scenario 6 GPSOutageReference",
                       "limitations": "rectangular windows only"}})
    E.append({"from": "outage", "to": "r_GNSS", "label": "corrupts"})
    return {"name": "Sensor and data flow", "nodes": N, "edges": E}


def view_estimator(d):
    N, E = [], []
    est = d["curated"]["estimator"]
    rows = [
        ("init", "InitializeState (leveling, P0)", 0, 0, "implemented",
         ["+estimation/InitializeState.m"], ["x0, P0"], ""),
        ("stm", "StateTransitionModel (strapdown ZOH)", 1, 0, "implemented",
         ["+estimation/StateTransitionModel.m", "+estimation/StateTransitionJacobian.m"],
         ["p_dot=v; v_dot=Cbn(f-ba)+g; eta_dot=T(eta)(w-bg)"], "flat-Earth L-05"),
        ("kf", "trackingEKF / trackingUKF (a=1e-3, b=2, k=0)", 2, 0, "implemented",
         ["+estimation/CreateEKF.m", "+estimation/CreateUKF.m"], ["x, P per event"],
         "shared models; algorithm differs"),
        ("upd", "Measurement updates (chi-square gate)", 3, 0, "implemented",
         ["+estimation/MeasurementModel.m", "+estimation/MeasurementJacobian.m",
          "+estimation/RunFilter.m"],
         ["GNSSPosition", "GNSSVelocity", "MagneticField"], "AirData never fused"),
        ("cons", "Consider channel c=[b_gm; s_a; s_g]", 1, 1, "implemented",
         ["+estimation/InitializeConsider.m", "+estimation/ConsiderPredict.m"],
         ["Pc 9x9, Pxc nx9", "PExtra added to predict"], "non-estimated (D-03)"),
        ("fdir", "SensorHealthMonitor (CUSUM, truth-free)", 2, 1, "implemented",
         ["+estimation/SensorHealthMonitor.m", "+estimation/MonitorUpdate.m"],
         ["HEALTHY/DEGRADED/UNAVAILABLE"], "never isolate mag (S5)"),
        ("smooth", "RunSmoothing + SlerpQuaternions", 3, 1, "implemented",
         ["+estimation/RunSmoothing.m"], ["smoothed states"], ""),
        ("eval", "Evaluation + reports", 4, 1, "implemented",
         ["+estimation/EvaluateAgainstGroundTruth.m", "+estimation/ExportEstimationResults.m"],
         ["RMSE", "NEES/NIS", "coverage", "EstimationReport.json"],
         "ground truth only here (gated)"),
    ]
    for nid, label, col, row, status, paths, io, lim in rows:
        N.append({"id": nid, "label": label, "col": col, "row": row, "status": status,
                  "meta": {"paths": paths, "io": io,
                           "notes": "see MATHEMATICS.md / STATE_ESTIMATION.md",
                           "limitations": lim}})
    for a, b, l in [("init", "stm", "x0"), ("stm", "kf", "predict"),
                    ("kf", "upd", "residual"), ("upd", "kf", "correct"),
                    ("cons", "kf", "P+PExtra"), ("fdir", "upd", "eligibility"),
                    ("kf", "smooth", "history"), ("kf", "eval", "forward"),
                    ("smooth", "eval", "smoothed")]:
        E.append({"from": a, "to": b, "label": l})
    return {"name": "EKF/UKF architecture", "nodes": N, "edges": E}


def view_validation(d):
    N, E = [], []
    v = d["curated"]["validation"]
    N.append({"id": "metrics", "label": "Metrics", "col": 0, "row": 0,
              "status": "implemented",
              "meta": {"paths": ["+estimation/CalculateEstimationMetrics.m",
                                 "+estimation/CalculateNISPerType.m"],
                       "io": v["metrics"], "notes": "effective-sample-size corrected",
                       "limitations": "correlated samples (L-04)"}})
    N.append({"id": "suites", "label": "Test suites", "col": 0, "row": 1,
              "status": "implemented",
              "meta": {"paths": v["in_repo_suites"], "io": ["168 checks (reported)"],
                       "notes": "MC: fixed-time ensemble ANEES",
                       "limitations": ""}})
    N.append({"id": "evidence", "label": "Evidence locations", "col": 1, "row": 0,
              "status": "unverified",
              "meta": {"paths": v["evidence_locations"],
                       "io": [v["headline_reported"]], "notes": "external archive",
                       "limitations": "not re-run (L-08)"}})
    N.append({"id": "lims", "label": "Known limitations", "col": 1, "row": 1,
              "status": "limitation",
              "meta": {"paths": ["docs/knowledge/KNOWN_LIMITATIONS.md"],
                       "io": d["curated"]["limitations"], "notes": "",
                       "limitations": "S5 attitude-NEES unresolved (L-02)"}})
    E.append({"from": "suites", "to": "metrics", "label": "produce"})
    E.append({"from": "metrics", "to": "evidence", "label": "reported in"})
    E.append({"from": "metrics", "to": "lims", "label": "qualified by"})
    return {"name": "Validation and robustness", "nodes": N, "edges": E}


def view_roadmap(d):
    N, E = [], []
    ready = [
        ("outage", "Outage generation + masks", "implemented"),
        ("dr", "IMU dead reckoning + bias RW", "implemented"),
        ("mag", "Mag attitude aiding", "implemented"),
        ("gate", "Gating + FDIR + recovery", "implemented"),
        ("airspeed", "Airspeed aiding", "missing"),
        ("wind", "Wind sensitivity quantification", "experimental"),
        ("reacq", "Reacquisition management", "partial"),
    ]
    for i, (nid, label, status) in enumerate(ready):
        N.append({"id": nid, "label": label, "col": 0, "row": i, "status": status,
                  "meta": {"paths": ["docs/knowledge/blocks/BLOCK_11_READINESS.md"],
                           "io": [], "notes": "Block 11 starting point",
                           "limitations": ""}})
    for i, (bid, title) in enumerate([(11, "GPS-denied navigation"),
                                      (12, "What-if simulation"),
                                      (13, "Dashboard")]):
        N.append({"id": f"b{bid}", "label": f"Block {bid}: {title}", "col": 1,
                  "row": i * 2, "status": "planned",
                  "meta": {"paths": ["docs/knowledge/ROADMAP.md"], "io": [],
                           "notes": "not implemented; no algorithm selected",
                           "limitations": ""}})
    for nid, _, status in ready:
        if status != "missing":
            E.append({"from": nid, "to": "b11", "label": "supports"})
    E.append({"from": "b11", "to": "b12", "label": ""})
    E.append({"from": "b12", "to": "b13", "label": ""})
    return {"name": "Future development roadmap", "nodes": N, "edges": E}


VIEWS = [view_architecture, view_blocks, view_dependencies, view_sensors,
         view_estimator, view_validation, view_roadmap]

HTML = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<title>MAJOR — Engineering Knowledge Map</title>
<style>
 :root{--bg:#0e1117;--panel:#161b24;--border:#2a3241;--text:#d7dde8;--muted:#8b94a7;
 --accent:#4da3ff;--ok:#3fb96f;--exp:#d8a63a;--unv:#8b7ddb;--lim:#e06c5a;--plan:#6b7688}
 *{box-sizing:border-box;margin:0;padding:0}
 body{background:var(--bg);color:var(--text);font:14px/1.5 'Segoe UI',system-ui,sans-serif;overflow:hidden}
 header{display:flex;align-items:center;gap:12px;padding:10px 16px;background:var(--panel);
   border-bottom:1px solid var(--border);flex-wrap:wrap}
 h1{font-size:16px;font-weight:600;letter-spacing:.3px}
 .toolbar{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-left:auto}
 button,select,input[type=search]{background:#1f2633;color:var(--text);border:1px solid var(--border);
   border-radius:6px;padding:6px 10px;font-size:13px;cursor:pointer}
 button:hover{border-color:var(--accent)}
 input[type=search]{cursor:text;min-width:200px}
 #stage{position:absolute;top:57px;left:0;right:0;bottom:0}
 svg{width:100%;height:100%;display:block;cursor:grab;user-select:none}
 svg.panning{cursor:grabbing}
 .node rect{stroke-width:1.5;rx:8}
 .node text{fill:var(--text);font-size:12.5px;pointer-events:none}
 .node.sel rect{stroke:var(--accent);stroke-width:3}
 .node.dim{opacity:.18}
 .node.hit rect{stroke:#fff;stroke-width:2.5}
 .edge{stroke:#455066;stroke-width:1.6;fill:none;marker-end:url(#arrow)}
 .edge.up{stroke:#4da3ff;stroke-width:2.6}
 .edge.down{stroke:#f0a24d;stroke-width:2.6}
 .edge.dim{opacity:.1}
 .elabel{fill:var(--muted);font-size:10.5px;pointer-events:none}
 .status-implemented{fill:#1c3227;stroke:var(--ok)}
 .status-experimental{fill:#33290f;stroke:var(--exp)}
 .status-unverified{fill:#241f3d;stroke:var(--unv)}
 .status-limitation{fill:#3a1a15;stroke:var(--lim)}
 .status-partial{fill:#2a2f1c;stroke:#a8b34d}
 .status-missing{fill:#3a1a15;stroke:var(--lim)}
 .status-planned{fill:#1c222c;stroke:var(--plan);stroke-dasharray:5 4}
 #panel{position:absolute;top:67px;right:12px;width:330px;max-height:calc(100% - 90px);
   overflow:auto;background:var(--panel);border:1px solid var(--border);border-radius:10px;
   padding:14px;display:none}
 #panel h2{font-size:14px;margin-bottom:6px}
 #panel h3{font-size:11px;text-transform:uppercase;letter-spacing:.6px;color:var(--muted);
   margin:10px 0 3px}
 #panel ul{padding-left:16px}
 #panel li{font-size:12px;margin:2px 0;word-break:break-all}
 .tag{display:inline-block;font-size:10.5px;padding:2px 8px;border-radius:10px;
   border:1px solid var(--border);margin:2px 3px 0 0}
 #legend{display:flex;gap:10px;align-items:center;flex-wrap:wrap}
 .dot{width:11px;height:11px;border-radius:3px;display:inline-block;border:1.5px solid;
   margin-right:4px;vertical-align:-1px}
 .hint{color:var(--muted);font-size:11.5px}
</style></head><body>
<header>
 <h1>MAJOR — Engineering Knowledge Map</h1>
 <span class="hint" id="rev"></span>
 <div class="toolbar">
  <select id="viewSel"></select>
  <input type="search" id="search" placeholder="Search nodes (name, path, function)…">
  <select id="blockFilter"><option value="">All blocks</option></select>
  <button id="fit">Fit</button><button id="reset">Reset</button>
  <button id="upBtn" title="Traverse upstream from selection">← Upstream</button>
  <button id="downBtn" title="Traverse downstream from selection">Downstream →</button>
 </div>
</header>
<div id="stage"><svg id="svg">
 <defs><marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7"
  orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="#455066"/></marker></defs>
 <g id="world"></g></svg></div>
<div id="panel"></div>
<div style="position:absolute;bottom:10px;left:16px" id="legend"></div>
<script>
const DATA = __DATA__;
const NS='http://www.w3.org/2000/svg';
const svg=document.getElementById('svg'), world=document.getElementById('world');
const panel=document.getElementById('panel');
const COLW=340, ROWH=120;
let view=null, nodes=[], edges=[], sel=null, traverse={up:new Set(),down:new Set()};
let vb={x:-40,y:-40,w:1600,h:900};

function el(tag,attrs,parent){const e=document.createElementNS(NS,tag);
 for(const k in attrs)e.setAttribute(k,attrs[k]);if(parent)parent.appendChild(e);return e;}

function layout(){
 // deterministic layered layout from col/row
 const cols={};
 nodes.forEach(n=>{(cols[n.col]=cols[n.col]||[]).push(n);});
 let maxRow=0;
 for(const c in cols){cols[c].sort((a,b)=>a.row-b.row||a.label.localeCompare(b.label));
  cols[c].forEach((n,i)=>{n.x=80+Number(c)*COLW; n.y=60+i*ROWH; maxRow=Math.max(maxRow,i);});}
}

function nodeTextLines(label,max){const w=max||26;const words=label.split(' ');
 const lines=[];let cur='';
 for(const wd of words){if((cur+' '+wd).trim().length>w){lines.push(cur.trim());cur=wd;}else cur+=' '+wd;}
 if(cur.trim())lines.push(cur.trim());return lines.slice(0,3);}

function render(){
 world.innerHTML='';
 const W=120+Math.max(...nodes.map(n=>n.col))*COLW+COLW;
 const H=80+Math.max(...nodes.map(n=>n.row))*ROWH+ROWH*3;
 svg.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);
 const byId=Object.fromEntries(nodes.map(n=>[n.id,n]));
 edges.forEach(e=>{
  const a=byId[e.from],b=byId[e.to];if(!a||!b)return;
  const x1=a.x+230,y1=a.y+28,x2=b.x,y2=b.y+28;
  const mx=(x1+x2)/2;
  const cls=['edge'];
  if(traverse.up.has(e.from+'>'+e.to))cls.push('up');
  if(traverse.down.has(e.from+'>'+e.to))cls.push('down');
  const dimmed=dimEdge(e);
  if(dimmed)cls.push('dim');
  el('path',{class:cls.join(' '),d:`M${x1},${y1} C${mx},${y1} ${mx},${y2} ${x2},${y2}`},world);
  if(e.label)el('text',{class:'elabel',x:(x1+x2)/2,y:(y1+y2)/2-6,'text-anchor':'middle'},world)
   .textContent=e.label;
 });
 nodes.forEach(n=>{
  const g=el('g',{class:'node status-'+n.status+(sel===n.id?' sel':'')+(dimNode(n)?' dim':'')+
   (searchHit(n)?' hit':''),'data-id':n.id},world);
  el('rect',{x:n.x,y:n.y,width:230,height:56},g);
  nodeTextLines(n.label).forEach((ln,i)=>{
   el('text',{x:n.x+12,y:n.y+22+i*16},g).textContent=ln;});
  el('text',{x:n.x+12,y:n.y+50,fill:'#8b94a7','font-size':10},g).textContent=n.status;
  g.addEventListener('click',ev=>{ev.stopPropagation();select(n.id);});
 });
}

function dimNode(n){
 const bf=document.getElementById('blockFilter').value;
 if(bf){
  const m=(n.meta.paths||[]).some(p=>p.includes('+')&&blockOfPath(p)===bf)||
   (n.label||'').includes('Block '+bf);
  if(!m)return true;
 }
 return false;}
function blockOfPath(p){const map={config:'1',coordinates:'2',dynamics:'3',sensormodels:'4',
 noisemodels:'5',flightscenario:'6',groundtruthtelemetry:'7',sensorsimulation:'8',
 preprocessing:'9',estimation:'10'};
 for(const k in map)if(p.includes('+'+k))return map[k];return '';}
function dimEdge(e){if(!document.getElementById('blockFilter').value)return false;
 const byId=Object.fromEntries(nodes.map(n=>[n.id,n]));
 const a=byId[e.from],b=byId[e.to];return dimNode(a)||dimNode(b);}
function searchHit(n){
 const q=document.getElementById('search').value.trim().toLowerCase();
 if(!q)return false;
 const hay=(n.label+' '+(n.meta.paths||[]).join(' ')+' '+(n.meta.functions||[]).join(' ')
  +' '+(n.meta.io||[]).join(' ')+' '+(n.meta.notes||'')).toLowerCase();
 return hay.includes(q);}

function select(id){
 sel=id;traverse={up:new Set(),down:new Set()};
 const n=nodes.find(x=>x.id===id);
 panel.style.display='block';
 const m=n.meta||{};
 let h='<h2>'+n.label+'</h2>'+
  '<span class="tag">status: '+n.status+'</span><span class="tag">view: '+view.name+'</span>';
 if(m.paths&&m.paths.length)h+='<h3>Source paths</h3><ul>'+
  m.paths.map(p=>'<li>'+p+'</li>').join('')+'</ul>';
 if(m.functions&&m.functions.length)h+='<h3>Functions</h3>'+
  m.functions.map(f=>'<span class="tag">'+f+'</span>').join('');
 if(m.io&&m.io.length)h+='<h3>Inputs / outputs</h3><ul>'+
  m.io.map(x=>'<li>'+x+'</li>').join('')+'</ul>';
 if(m.notes)h+='<h3>Engineering notes</h3><div class="hint">'+m.notes+'</div>';
 if(m.validation)h+='<h3>Validation</h3><div class="hint">'+m.validation+'</div>';
 if(m.limitations)h+='<h3>Known limitations</h3><div class="hint">'+m.limitations+'</div>';
 h+='<h3>Traversal</h3><div class="hint">Use Upstream / Downstream buttons to expand dependency highlighting step by step.</div>';
 panel.innerHTML=h;
 render();}

function neighbors(id,dir){
 const out=new Set(),keys=new Set();
 edges.forEach(e=>{
  if(dir==='up'&&e.to===id){out.add(e.from);keys.add(e.from+'>'+e.to);}
  if(dir==='down'&&e.from===id){out.add(e.to);keys.add(e.from+'>'+e.to);}});
 return [out,keys];}

function traverseStep(dir){
 if(!sel)return;
 const [nbrs,keys]=neighbors(sel,dir);
 traverse[dir]=new Set([...traverse[dir],...keys]);
 nbrs.forEach(nb=>{const [n2,k2]=neighbors(nb,dir);
  traverse[dir]=new Set([...traverse[dir],...k2]);});
 render();}

function fit(){
 const xs=nodes.map(n=>n.x),ys=nodes.map(n=>n.y);
 const x0=Math.min(...xs)-60,y0=Math.min(...ys)-60;
 const x1=Math.max(...xs)+300,y1=Math.max(...ys)+120;
 vb={x:x0,y:y0,w:x1-x0,h:y1-y0};
 const ar=svg.clientWidth/svg.clientHeight;
 if(vb.w/vb.h>ar)vb.h=vb.w/ar;else vb.w=vb.h*ar;
 svg.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);}

function setView(i){
 view=DATA.views[i];nodes=view.nodes;edges=view.edges;sel=null;traverse={up:new Set(),down:new Set()};
 panel.style.display='none';layout();fit();render();
 const bs=[...new Set(nodes.map(n=>blockOfPath((n.meta.paths||[])[0]||'')).filter(Boolean))];
 const sel_=document.getElementById('blockFilter');
 sel_.innerHTML='<option value="">All blocks</option>'+
  bs.map(b=>`<option value="${b}">Block ${b}</option>`).join('');}

// pan / zoom
let drag=null;
svg.addEventListener('mousedown',e=>{if(e.target.closest('.node'))return;
 drag={x:e.clientX,y:e.clientY,vx:vb.x,vy:vb.y};svg.classList.add('panning');});
window.addEventListener('mousemove',e=>{if(!drag)return;
 const sx=vb.w/svg.clientWidth,sy=vb.h/svg.clientHeight;
 vb.x=drag.vx-(e.clientX-drag.x)*sx;vb.y=drag.vy-(e.clientY-drag.y)*sy;
 svg.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);});
window.addEventListener('mouseup',()=>{drag=null;svg.classList.remove('panning');});
svg.addEventListener('wheel',e=>{e.preventDefault();
 const f=e.deltaY>0?1.12:0.89;
 const sx=vb.w/svg.clientWidth,sy=vb.h/svg.clientHeight;
 const mx=vb.x+e.offsetX*sx,my=vb.y+e.offsetY*sy;
 vb.x=mx-(mx-vb.x)*f;vb.y=my-(my-vb.y)*f;vb.w*=f;vb.h*=f;
 svg.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);},{passive:false});

document.getElementById('fit').onclick=fit;
document.getElementById('reset').onclick=()=>{setView(document.getElementById('viewSel').value);};
document.getElementById('upBtn').onclick=()=>traverseStep('up');
document.getElementById('downBtn').onclick=()=>traverseStep('down');
document.getElementById('search').oninput=render;
document.getElementById('blockFilter').onchange=render;
document.getElementById('viewSel').onchange=e=>setView(Number(e.target.value));

// boot
const vs=document.getElementById('viewSel');
DATA.views.forEach((v,i)=>{const o=document.createElement('option');
 o.value=i;o.textContent=(i+1)+'. '+v.name;vs.appendChild(o);});
document.getElementById('rev').textContent='rev '+DATA.structural.git_head.slice(0,12)
 +' · '+DATA.totals.files+' files · '+DATA.totals.functions+' functions · '
 +DATA.totals.dependency_edges+' edges';
document.getElementById('legend').innerHTML=
 ['implemented','experimental','unverified','partial','missing','limitation','planned']
 .map(s=>`<span class="hint"><span class="dot" style="border-color:var(--${
 {implemented:'ok',experimental:'exp',unverified:'unv',partial:'exp',missing:'lim',
  limitation:'lim',planned:'plan'}[s]})"></span>${s}</span>`).join('');
setView(0);
</script></body></html>
"""


def main():
    d = build_data()
    views = [f(d) for f in VIEWS]
    payload = {"curated": d["curated"], "structural": d["structural"],
               "totals": d["totals"], "views": views}
    html = HTML.replace("__DATA__", json.dumps(payload, sort_keys=True))
    out = KDIR / "visual" / "MAJOR_MINDMAP.html"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(html, encoding="utf-8", newline="\n")
    print(f"wrote {out} ({out.stat().st_size} bytes, {len(views)} views, "
          f"{sum(len(v['nodes']) for v in views)} nodes)")


if __name__ == "__main__":
    main()
