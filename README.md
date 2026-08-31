# jaspRoboReport

A deterministic R scripting layer for generating **annotated statistical
reports** in JASP. It provides ergonomic wrappers around the JASP JSON-RPC
toolset (the same methods the AI agent uses) plus a small element-builder API
(`el_md`/`el_ref`) for composing prose and result references into reports.

Unlike the AI annotation path, RoboReport scripts are fully deterministic:
the same analysis always produces the same report. Scripts ship with their
JASP module (e.g. `jaspTTests`) and are fired from the **RoboReport** button
in the analysis UI.

---

## How it fits together

```mermaid
graph TD
    BTN[RoboReport button] --> MGR[RoboReportManager C++ singleton]
    MGR --> RUN["run_script(path, analysisId, rpcHost, rpcPort)"]
    RUN --> MAIN["roboreport_main(analysisId)  [defined in the script]"]
    MAIN --> RPC["rr_* helpers -> HTTP JSON-RPC -> JASP"]
    RPC --> COMPOSE["rr_create_annotation() / rr_compose_results()"]
    COMPOSE --> OUT[Annotated report in the workspace]
```

1. The user clicks **RoboReport** on an analysis.
2. The C++ `RoboReportManager` resolves the script for that
   `module::analysis`, ensures the RPC server + a shared R engine are ready,
   and fires typed R code that calls `jaspRoboReport::run_script(...)`.
3. `run_script()` sources the script into a fresh environment (whose parent
   is this package's namespace, so `rr_*` helpers resolve without a `::`
   prefix) and calls the script's `roboreport_main(analysisId)`.
4. The script reads the source analysis, optionally creates and runs an
   enhanced "sibling" analysis, extracts results, builds prose, and composes
   an annotation/report back into JASP over RPC.

---

## Installation

The package is installed into its own R library during the JASP build and put
on `R_LIBS` for the engine process (see `Tools/CMake/R.cmake`). Script authors
do not install it manually.

For local development you can load it directly:

```r
devtools::load_all("Engine/jaspRoboReport")
```

Runtime dependencies (declared in `DESCRIPTION`): `httr2`, `jsonlite`, `glue`.

---

## The script contract

Every RoboReport script **must** define:

```r
roboreport_main <- function(analysisId) {
  # 1. Read the source analysis options
  opts <- rr_get_options(analysisId)

  # 2. (optional) create + run an enhanced sibling analysis
  sib <- rr_create_and_run("jaspTTests", "TTestIndependentSamples", opts)

  # 3. Extract clean results
  res <- rr_results(sib)

  # 4. Build prose + reference result elements, then compose
  rr_create_annotation(analysisId, elements = list(
    el_md("## Abstract\n\n..."),
    el_ref("ttestDescriptives_table", sourceAnalysisId = sib),
    el_md("## Conclusion\n\n...")
  ))
}
```

`run_script()` errors out if `roboreport_main` is missing or is not a
function. Errors raised inside the script (via `stop()`) are surfaced to the
user by the C++ manager as a warning dialog.

See `tmp/roboreport/SCRIPT_GUIDE.md` in the `jasp-desktop` repo for the full
authoring guide (element-naming rules, validation playbook, worked examples).

---

## Where scripts live — resolution order & the dev override

When you click **RoboReport**, the C++ `RoboReportManager` resolves the script
for the analysis's `module::analysis` by checking these locations **in order**
(first match wins):

| Priority | Location | Purpose |
|---|---|---|
| 1 | `<appData>/roboreport/<module>/<AnalysisName>.R` | **User / dev override** |
| 2 | `<module>/inst/scripts/roboreport/<AnalysisName>.R` | Ships with the module |
| 3 | `Resources/roboreport/<module>/<AnalysisName>.R` | App-bundled **demo** fallback |

`<appData>` is JASP's roaming app-data directory
(`QStandardPaths::AppDataLocation`):

| OS | `<appData>` |
|---|---|
| Linux   | `~/.local/share/JASP/JASP` |
| macOS   | `~/Library/Application Support/JASP/JASP` |
| Windows | `C:\Users\<USER>\AppData\Roaming\JASP\JASP` |

So on Linux the override for the independent-samples t-test is:

```
~/.local/share/JASP/JASP/roboreport/jaspTTests/TTestIndependentSamples.R
```

### Why this is great for development

You can **shadow a module's shipped script without reinstalling the module**
(or rebuilding JASP). Drop a script into the app-data `roboreport/<module>/`
folder and the very next RoboReport click picks it up — priority 1 beats the
copy in `inst/scripts/roboreport/`. Iterate on prose/logic, click the button,
repeat. No module rebuild, no reinstall.

It is also a handy **diagnostic**: drop a script whose `roboreport_main()` just
calls `stop("[marker]")`. If the error dialog appears, the override (priority 1)
is winning; if the normal report appears, a shipped copy (priority 2 or 3) is in
effect. This is how the resolution order itself was verified.

> **Note:** `Resources/roboreport/` (priority 3) is an app-bundled fallback
> meant for **demos**: it lets a demo ship a RoboReport script even when the
> target module ships none. Because it has the *lowest* priority, it never
> overrides the module's own script or your app-data override.

> ⚠️ **Remove your override when done**, or it keeps shadowing the real script
> for that analysis:
>
> ```bash
> rm -rf <appData>/roboreport/<module>
> ```

---

## API overview

### Entry point

| Function | Purpose |
|---|---|
| `run_script()` | C++ entry point; sources a script and runs `roboreport_main()`. |

### RPC transport

| Function | Purpose |
|---|---|
| `rr_call()` | Low-level JSON-RPC 2.0 POST to the JASP server. |

### Analysis lifecycle

| Function | Purpose |
|---|---|
| `rr_analysis_create()` | Create a new analysis by `module` + `analysis`. |
| `rr_analysis_run()` | Set options and run, optionally blocking for results. |
| `rr_analysis_results()` | Poll for results of a running analysis. |
| `rr_get_analyses_state()` | Snapshot options/results for one or more analyses. |
| `rr_analysis_context()` | Retrieve help markdown for a `module::analysis`. |

### Pipeline helpers

| Function | Purpose |
|---|---|
| `rr_get_options()` | Read the current options of one analysis. |
| `rr_create_and_run()` | Create + run a sibling analysis; returns its ID. |
| `rr_results()` | Read and normalize the RDS results into clean data.frames. |
| `rr_select()` | Select existing columns from a data.frame (drops missing). |
| `rr_get()` | Safe `[[` that returns `NULL` for absent elements. |

### Discovery

| Function | Purpose |
|---|---|
| `rr_modules_list()` | List installed modules and their analyses. |
| `rr_analyses_list()` | List analyses in the workspace. |
| `rr_data_info()` | Describe the loaded dataset. |

### Result composition

| Function | Purpose |
|---|---|
| `rr_compose_results()` | Compose elements into an existing analysis. |
| `rr_create_annotation()` | Duplicate an analysis and compose into the copy (primary output path). |
| `rr_write_report()` | Create/update a top-level Report aggregating multiple analyses. |
| `el_ref()` | Build a result-reference element (`{ name, sourceAnalysisId? }`). |
| `el_md()` | Build a markdown-text element (`{ md_text }`). |

### Formatting helpers (APA-style strings)

| Function | Example output |
|---|---|
| `fmt_p()` | `p < .001` / `p = .023` |
| `fmt_ci()` | `95% CI [0.12, 0.45]` |
| `fmt_effect_size()` | `Cohen's d = 0.45 (small)` |
| `fmt_stat()` | `t(98) = 2.34` |
| `fmt_mean_sd()` | `M = 5.23, SD = 1.45` |
| `fmt_bf()` | `BF10 = 4.50 (moderate evidence for H1)` |
| `bf_evidence_category()` | Jeffreys' evidence category as a list. |

---

## The RDS adapter (`rr_results`)

`rr_results()` is the **only** code that knows about jaspBase's RDS format.
It reads the `jaspResultsRds` path from the RPC response, then recursively
strips jaspBase wrapper machinery so scripts see plain R objects:

- Removes the `jaspObjectEnvironment` XPtr attribute (the main source of
  file-size bloat).
- Drops internal bookkeeping columns (`.isNewGroup`).
- Normalizes placeholder strings (`.`, `""`, `"NaN"`) to `NA`.
- Returns bare `data.frame`s for tables and plain lists with `$plotObject`
  (and `$export`, when the analysis author tagged machine-readable data) for
  plots.

> **Note:** jaspBase names result elements by their *localized title*, not a
> stable key. Per-analysis getters therefore use positional indexing; prefer
> `el_ref()` with the exact `.meta` name when composing output.

---

## Documentation

Function reference pages live in [`man/`](man/). They are currently
hand-written to mirror the roxygen2 comments in `R/`; once the roxygen2
toolchain is set up they can be regenerated with `devtools::document()`.

## License

GPL (>= 2). See [`LICENSE`](LICENSE).
