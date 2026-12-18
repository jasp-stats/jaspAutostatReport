# jaspAutostatReport

A deterministic R scripting layer for generating **annotated statistical
reports** in JASP. It provides ergonomic wrappers around the JASP JSON-RPC
toolset (the same methods the AI agent uses) plus a small element-builder API
(`el_md`/`el_ref`) for composing prose and result references into reports.

Unlike the AI annotation path, Autostat Report scripts are fully deterministic:
the same analysis always produces the same report. Scripts ship with their
JASP module (e.g. `jaspTTests`) and are fired from the **Autostat Report** button
in the analysis UI.

---

## How it fits together

```mermaid
graph TD
    BTN[Autostat Report button] --> MGR[AutostatReportManager C++ singleton]
    MGR --> RUN["run_script(path, analysisId, rpcHost, rpcPort)"]
    RUN --> MAIN["autostatreport_main(analysisId)  [defined in the script]"]
    MAIN --> RPC["ar_* helpers -> HTTP JSON-RPC -> JASP"]
    RPC --> COMPOSE["ar_compose_results()"]
    COMPOSE --> OUT[Read-only report analysis in the workspace]
```

1. The user clicks **Autostat Report** on an analysis.
2. The C++ `AutostatReportManager` resolves the script for that
   `module::analysis`, ensures the RPC server + a shared R engine are ready,
   and fires typed R code that calls `jaspAutostatReport::run_script(...)`.
3. `run_script()` sources the script into a fresh environment (whose parent
   is this package's namespace, so `ar_*` helpers resolve without a `::`
   prefix) and calls the script's `autostatreport_main(analysisId)`.
4. The script reads the source analysis, creates and runs a "sibling"
   analysis with the report's options, extracts results, builds prose, and
   composes the report into that sibling over RPC. The sibling becomes a
   read-only analysis; the source analysis is left untouched.

---

## Installation

The package is installed into its own R library during the JASP build and
appended to `.libPaths()` inside the RCmdEngine when launching a report.
Script authors do not install it manually.

For local development you can load it directly:

```r
devtools::load_all("Engine/jaspAutostatReport")
```

Runtime dependencies (declared in `DESCRIPTION`): `curl`, `jsonlite`, `glue`.

---

## The script contract

Every Autostat Report script **must** define:

```r
autostatreport_main <- function(analysisId) {
  # 1. Read the source analysis options
  opts <- ar_get_options(analysisId)

  # 2. Create + run a sibling analysis with the report's options
  sib <- ar_create_and_run("jaspTTests", "TTestIndependentSamples", opts)

  # 3. Extract clean results
  res <- ar_results(sib)

  # 4. Build prose + reference result elements, then compose them into the
  #    sibling, which becomes the read-only report
  ar_compose_results(sib, elements = list(
    el_md("## Abstract\n\n..."),
    el_ref("ttestDescriptives"),
    el_md("## Conclusion\n\n...")
  ))
}
```

The report is a **read-only analysis**: `ar_compose_results()` asks JASP to
freeze the sibling's form and never run it again (`readOnly = TRUE`, the
default), so the report cannot be wiped by a changed option or a refresh. Its
title is the source analysis's title followed by ` (Autostat Report)`
(pass `title` to `ar_create_and_run()` for another one). JASP's own `(AI)`
suffix for analyses created over RPC is left off (`aiLabel = FALSE`, the
default), because the report is not AI-generated.

Both need a JASP whose RPC methods know the `aiLabel`/`title` parameters of
`analysis_create` and the `readOnly` parameter of `analysis_composeResults`.
An older JASP ignores them: the report then still appears, but editable and
titled `... (AI)`.

The sibling is created on the **same dataset and filter as the source
analysis**. With several datasets open, JASP would otherwise bind a new
analysis to whichever dataset the GUI shows, and the report would describe
the wrong data. `run_script()` remembers the source `analysisId`;
`ar_analysis_create()` (and so `ar_create_and_run()`) then reads the source's
binding with `ar_analysis_binding()` (one extra RPC call) and passes its
`filterId` (or, if JASP reports no filter, its `dataSetId`) to
`analysis_create`. A JASP without multiple datasets reports neither, and the
`analysis_create` request is then exactly as before. To choose the binding
yourself, pass `dataSetId` and/or `filterId` to `ar_create_and_run()` or
`ar_analysis_create()`.

`run_script()` errors out if `autostatreport_main` is missing or is not a
function. Errors raised inside the script (via `stop()`) are surfaced to the
user by the C++ manager as a warning dialog.

See `Docs/development/autostatreport/SCRIPT_GUIDE.md` in the `jasp-desktop` repo
for the full authoring guide (element-naming rules, validation playbook, worked
examples).

---

## Where scripts live — resolution order & the dev override

When you click **Autostat Report**, the C++ `AutostatReportManager` resolves the script
for the analysis's `module::analysis` by checking these locations **in order**
(first match wins):

| Priority | Location | Purpose |
|---|---|---|
| 1 | `<appData>/autostatreport/<module>/<AnalysisName>.R` | **User / dev override** |
| 2 | `<module>/inst/scripts/autostatreport/<AnalysisName>.R` | Ships with the module |
| 3 | `Resources/autostatreport/<module>/<AnalysisName>.R` | App-bundled **demo** fallback |

`<appData>` is JASP's roaming app-data directory
(`QStandardPaths::AppDataLocation`):

| OS | `<appData>` |
|---|---|
| Linux   | `~/.local/share/JASP/JASP` |
| macOS   | `~/Library/Application Support/JASP/JASP` |
| Windows | `C:\Users\<USER>\AppData\Roaming\JASP\JASP` |

So on Linux the override for the independent-samples t-test is:

```
~/.local/share/JASP/JASP/autostatreport/jaspTTests/TTestIndependentSamples.R
```

### Why this is great for development

You can **shadow a module's shipped script without reinstalling the module**
(or rebuilding JASP). Drop a script into the app-data `autostatreport/<module>/`
folder and the very next Autostat Report click picks it up — priority 1 beats the
copy in `inst/scripts/autostatreport/`. Iterate on prose/logic, click the button,
repeat. No module rebuild, no reinstall.

It is also a handy **diagnostic**: drop a script whose `autostatreport_main()` just
calls `stop("[marker]")`. If the error dialog appears, the override (priority 1)
is winning; if the normal report appears, a shipped copy (priority 2 or 3) is in
effect. This is how the resolution order itself was verified.

> **Note:** `Resources/autostatreport/` (priority 3) is an app-bundled fallback
> meant for **demos**: it lets a demo ship an Autostat Report script even when the
> target module ships none. Because it has the *lowest* priority, it never
> overrides the module's own script or your app-data override.

> ⚠️ **Remove your override when done**, or it keeps shadowing the real script
> for that analysis:
>
> ```bash
> rm -rf <appData>/autostatreport/<module>
> ```

---

## API overview

### Entry point

| Function | Purpose |
|---|---|
| `run_script()` | C++ entry point; sources a script and runs `autostatreport_main()`. |

### RPC transport

| Function | Purpose |
|---|---|
| `ar_call()` | Low-level JSON-RPC 2.0 POST to the JASP server. |

### Analysis lifecycle

| Function | Purpose |
|---|---|
| `ar_analysis_create()` | Create a new analysis by `module` + `analysis`, on the source analysis's dataset/filter (or given `dataSetId`/`filterId`). |
| `ar_analysis_binding()` | Read the `dataSetId`/`filterId` an analysis runs on (empty on JASP without multiple datasets). |
| `ar_analysis_run()` | Set options and run, optionally blocking for results. |
| `ar_analysis_results()` | Poll for results of a running analysis. |
| `ar_get_analyses_state()` | Snapshot options/results for one or more analyses. |
| `ar_analysis_context()` | Retrieve help markdown for a `module::analysis`. |

### Pipeline helpers

| Function | Purpose |
|---|---|
| `ar_get_options()` | Read the current options of one analysis. |
| `ar_create_and_run()` | Create + run a sibling analysis on the source's dataset/filter (title ends in ` (Autostat Report)`, no `(AI)`); returns its ID. |
| `ar_results()` | Read and normalize the RDS results into clean data.frames. |
| `ar_select()` | Select existing columns from a data.frame (drops missing). |
| `ar_get()` | Safe `[[` that returns `NULL` for absent elements. |

### Discovery

| Function | Purpose |
|---|---|
| `ar_modules_list()` | List installed modules and their analyses. |
| `ar_analyses_list()` | List analyses in the workspace. |
| `ar_data_info()` | Describe the loaded dataset. |

### Result composition

| Function | Purpose |
|---|---|
| `ar_compose_results()` | Compose elements into an existing analysis and make it read-only (primary output path). |
| `ar_create_annotation()` | Duplicate an analysis and compose into the read-only copy. |
| `ar_write_report()` | Create/update a top-level Report aggregating multiple analyses. |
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

## The RDS adapter (`ar_results`)

`ar_results()` is the **only** code that knows about jaspBase's RDS format.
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
