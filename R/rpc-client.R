#'
#' RPC transport and tool wrappers for JASP Autostat Report.
#'
#' The low-level layer: one HTTP call function (`ar_call`) and thin 1:1
#' wrappers for every method in the JASP OpenRPC spec
#' (`Resources/JASP_RPC.json`).
#'
#' Endpoint configuration is stored in a package-level environment
#' (`.ar_config`) set by `run_script()` when the C++ launcher fires it.
#' Scripts never touch host/port directly.

# ============================================================================
# Package-level config environment
# ============================================================================

.ar_config <- new.env(parent = emptyenv())
.ar_config$host      <- "127.0.0.1"
.ar_config$port      <- 48164L
.ar_config$timeoutMs <- 300000L  # 5 minutes
# The analysis the running report is about; set by run_script() for the
# duration of one script run. NULL outside run_script().
.ar_config$sourceAnalysisId <- NULL

#' Set the RPC endpoint. Called by `run_script()` on entry.
#'
#' @param host Hostname or IP (default `"127.0.0.1"`).
#' @param port Port number (default `48164L`).
#' @param timeoutMs Request timeout in milliseconds (default `60000L`).
#' @keywords internal
.ar_set_endpoint <- function(host = "127.0.0.1",
                             port = 48164L,
                             timeoutMs = 300000L) {
  .ar_config$host      <- host
  .ar_config$port      <- as.integer(port)
  .ar_config$timeoutMs <- as.integer(timeoutMs)
}

.ar_endpoint <- function() {
  sprintf("http://%s:%d/rpc", .ar_config$host, .ar_config$port)
}

# ============================================================================
# Core transport
# ============================================================================

#' Call a JASP JSON-RPC method over HTTP.
#'
#' Sends a JSON-RPC 2.0 POST to the JASP RPC server and returns the parsed
#' `result` object on success. Throws an error on HTTP failure or if the
#' response contains a JSON-RPC `error` object.
#'
#' The JASP dispatcher enforces a single in-flight call at a time
#' (`m_inFlight` guard). This blocking call naturally satisfies that
#' constraint - never issue concurrent `ar_call`s.
#'
#' @param method The JSON-RPC method name (e.g. `"analysis_run"`).
#' @param params A named list of parameters. Defaults to an empty list.
#' @return The parsed `result` field as an R list (or scalar).
#' @export
ar_call <- function(method, params = list()) {
  body <- list(
    jsonrpc = "2.0",
    id      = 1L,
    method  = method,
    params  = params
  )

  payload <- charToRaw(enc2utf8(as.character(
    jsonlite::toJSON(body, auto_unbox = TRUE, digits = 22, null = "null")
  )))

  h <- curl::new_handle()
  curl::handle_setopt(
    h,
    customrequest = "POST",
    postfields    = payload,
    postfieldsize = length(payload),
    timeout_ms    = as.integer(.ar_config$timeoutMs),
    noproxy       = "127.0.0.1,localhost,::1"
  )
  curl::handle_setheaders(
    h,
    "Content-Type" = "application/json",
    "Expect"       = ""
  )

  resp <- curl::curl_fetch_memory(.ar_endpoint(), handle = h)
  text <- rawToChar(resp$content)
  Encoding(text) <- "UTF-8"
  json <- jsonlite::fromJSON(text, simplifyVector = FALSE)

  if (!is.null(json$error)) {
    code <- json$error$code %||% -1L
    msg  <- json$error$message %||% "unknown error"
    stop(sprintf("[RPC %d] %s", code, msg), call. = FALSE)
  }

  json$result
}

# ============================================================================
# Internal helpers
# ============================================================================

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

# A dataset/filter id as JASP reports it: a single whole number >= 0, or
# NULL when JASP did not report one (older JASP) or reported the -1 "none"
# sentinel.
.ar_learned_id <- function(x) {
  if (!is.numeric(x) || length(x) != 1 || !is.finite(x) || x < 0 ||
      x != round(x) || x > .Machine$integer.max)
    return(NULL)
  as.integer(x)
}

# A dataset/filter id passed by a script: must be a usable id.
.ar_check_id <- function(x, what) {
  id <- .ar_learned_id(x)
  if (is.null(id))
    stop(sprintf("'%s' must be a single non-negative whole number, got: %s",
                 what, paste(format(x), collapse = ", ")), call. = FALSE)
  id
}

# The dataSetId/filterId params for analysis_create.
#
# Explicit ids are sent as given. Without them, inside run_script() the new
# analysis is bound to the data of the source analysis: its filterId when
# JASP reports one (a filter belongs to exactly one dataset, so it fixes
# both), else its dataSetId. Outside run_script(), or when JASP reports
# neither (JASP without multiple datasets), no params: the request is the
# same as before these params existed.
.ar_binding_params <- function(dataSetId = NULL, filterId = NULL) {
  params <- list()

  if (!is.null(dataSetId) || !is.null(filterId)) {
    if (!is.null(dataSetId)) params$dataSetId <- .ar_check_id(dataSetId, "dataSetId")
    if (!is.null(filterId))  params$filterId  <- .ar_check_id(filterId, "filterId")
    return(params)
  }

  sourceId <- .ar_config$sourceAnalysisId
  if (is.null(sourceId))
    return(params)

  binding <- ar_analysis_binding(sourceId)
  if (!is.null(binding$filterId))
    params$filterId <- binding$filterId
  else if (!is.null(binding$dataSetId))
    params$dataSetId <- binding$dataSetId

  params
}

# ============================================================================
# Tool wrappers - 1:1 with the OpenRPC spec
# ============================================================================
# Each wrapper maps an R function to the corresponding JSON-RPC method.
# Parameter names match the spec for discoverability. Optional params with
# defaults are only sent when the caller overrides them (or always sent if
# the server's default matters - we err on the side of explicit for
# booleans the dispatcher applies defaults to).

# ---- Analysis lifecycle ----------------------------------------------------

#' Create a new analysis by module and analysis name.
#'
#' JASP marks analyses created over RPC with an `" (AI)"` title suffix,
#' because the RPC toolset is mostly driven by AI agents. Autostat Report
#' output is deterministic, not AI-generated, so this wrapper asks JASP to
#' leave the suffix off (`aiLabel = FALSE`).
#'
#' With several datasets open, JASP binds a new analysis to the dataset shown
#' in the GUI unless told otherwise. Inside `run_script()` this wrapper
#' therefore binds the new analysis to the data of the source analysis the
#' report is about: it looks up the source's binding with
#' `ar_analysis_binding()` (one extra RPC call) and sends its `filterId`, or
#' its `dataSetId` if JASP reports no filter. A JASP without multiple
#' datasets reports neither; nothing is sent then and the request is the
#' same as without these parameters. Pass `dataSetId` and/or `filterId` to
#' choose the binding yourself (no lookup then).
#'
#' @param module JASP module name (e.g. `"jaspTTests"`).
#' @param analysis Analysis name within the module (e.g. `"TTestIndependent"`).
#' @param title Optional title for the new analysis. `NULL` (default) keeps
#'   the analysis's own default title.
#' @param aiLabel If `TRUE`, JASP appends `" (AI)"` to the title. Default
#'   `FALSE`.
#' @param dataSetId Optional id of the dataset to create the analysis on
#'   (bound to that dataset's default filter). `NULL` (default): see above.
#' @param filterId Optional id of the filter to create the analysis on; it
#'   determines the dataset too. If both are given they must agree. `NULL`
#'   (default): see above.
#' @param lockForm If `TRUE`, JASP disables the options form of the new
#'   analysis for the user from the start; `ar_analysis_run()` can still set
#'   options. Used for report siblings, so the user cannot change options
#'   while the report is being built. Default `FALSE`; an older JASP ignores
#'   it.
#' @return List with `status`, `analysisId`, `module`, `analysis`, `options`,
#'   `optionMeta` (newer JASP also `dataSetId`, `filterId`).
#' @export
ar_analysis_create <- function(module, analysis, title = NULL,
                               aiLabel = FALSE, dataSetId = NULL,
                               filterId = NULL, lockForm = FALSE) {
  params <- list(
    module   = module,
    analysis = analysis,
    aiLabel  = isTRUE(aiLabel)
  )
  if (isTRUE(lockForm)) params$lockForm <- TRUE
  if (!is.null(title)) params$title <- title
  params <- c(params, .ar_binding_params(dataSetId, filterId))
  ar_call("analysis_create", params)
}

#' Read which dataset and filter an analysis runs on.
#'
#' Asks JASP for the analysis's identity (`analysis_results` with
#' `wait = FALSE`: returns at once, never runs anything). A JASP with
#' multiple datasets reports the analysis's `dataSetId` and `filterId`;
#' an older JASP reports neither.
#'
#' @param analysisId Integer analysis identifier.
#' @return Named list with `dataSetId` and/or `filterId` (integers), holding
#'   only the ids JASP reported; an empty list if it reported none. Errors
#'   if the analysis does not exist.
#' @export
ar_analysis_binding <- function(analysisId) {
  resp <- ar_analysis_results(analysisId, wait = FALSE, timeoutMs = 0L)

  # JASP reports handler failures (e.g. an unknown analysisId) as a result
  # with status "error", not as a JSON-RPC error.
  if (identical(resp$status, "error"))
    stop(sprintf("Cannot read the dataset binding of analysis %s: %s",
                 analysisId, resp$message %||% "unknown error"),
         call. = FALSE)

  binding <- list()
  for (key in c("dataSetId", "filterId")) {
    id <- .ar_learned_id(resp[[key]])
    if (!is.null(id)) binding[[key]] <- id
  }
  binding
}

#' Set options on an analysis and run it, blocking up to `timeoutMs`.
#'
#' Combines setOptions + run + (optionally) wait-for-results in one call.
#' If `wait` is `TRUE` and the analysis finishes within the timeout, the
#' response includes `results`. If the timeout fires, `status` is
#' `"running"` - poll with `ar_analysis_results()`.
#'
#' @param analysisId Integer analysis identifier.
#' @param options Named list of option name/value pairs to set.
#' @param wait If `TRUE` (default), block until finished or timeout.
#' @param timeoutMs Max milliseconds to wait (default 30000).
#' @param optionMetaDelta If `TRUE` (default), return only changed option
#'   metadata. Set `FALSE` for the full `optionMeta`.
#' @return List with `status` (`"success"`/`"running"`/`"error"`),
#'   `analysisId`, `results` (if finished), `optionMetaDelta` or
#'   `optionMeta`.
#' @export
ar_analysis_run <- function(analysisId, options,
                            wait = TRUE,
                            timeoutMs = 120000L,
                            optionMetaDelta = TRUE) {
  ar_call("analysis_run", list(
    analysisId       = analysisId,
    options          = options,
    wait             = wait,
    timeoutMs        = timeoutMs,
    optionMetaDelta  = optionMetaDelta
  ))
}

#' Poll for analysis results. Only call after `ar_analysis_run()` returned
#' `status = "running"`.
#'
#' @param analysisId Integer analysis identifier.
#' @param wait If `TRUE` (default), block until finished or timeout.
#' @param timeoutMs Max milliseconds to wait (default 30000).
#' @return List with `status`, `results` (if finished).
#' @export
ar_analysis_results <- function(analysisId,
                                wait = TRUE,
                                timeoutMs = 120000L) {
  ar_call("analysis_results", list(
    analysisId = analysisId,
    wait       = wait,
    timeoutMs  = timeoutMs
  ))
}

#' Retrieve state for one or more analyses: options and optionally results.
#'
#' Use this to observe the workspace before mutating it, or to get a
#' complete snapshot including the RDS results path.
#'
#' @param analysisIds Integer vector of analysis IDs.
#' @param include_options If `TRUE` (default), include options + optionMeta.
#' @param options_meta_diff If `TRUE` (default), return only changed
#'   optionMeta keys.
#' @param include_results If `TRUE`, include full results JSON (default
#'   `FALSE` - results can be large).
#' @param include_descriptions If `TRUE`, include human-readable option
#'   descriptions (default `FALSE`).
#' @return List with `status`, `analyses` (list of per-analysis state),
#'   `missing` (vector of unknown IDs).
#' @export
ar_get_analyses_state <- function(analysisIds, include_options = TRUE,
                                options_meta_diff = TRUE,
                                include_results = FALSE,
                                include_descriptions = FALSE) {
  ar_call("get_analyses_state", list(
    analysisIds          = I(as.integer(analysisIds)),
    include_options      = include_options,
    options_meta_diff    = options_meta_diff,
    include_results      = include_results,
    include_descriptions = include_descriptions
  ))
}

#' Retrieve help/context markdown for a module::analysis.
#'
#' @param module JASP module name.
#' @param analysis Analysis name.
#' @return List with `status`, `module`, `analysis`, `help` (markdown
#'   string, may be empty).
#' @export
ar_analysis_context <- function(module, analysis) {
  ar_call("analysis_context", list(
    module   = module,
    analysis = analysis
  ))
}

# ---- Discovery -------------------------------------------------------------

#' List all installed modules and their analyses.
#'
#' @return List with `modules` - an array of `{name, title, analyses}`.
#' @export
ar_modules_list <- function() {
  ar_call("modules_list")
}

#' List all analyses currently in the workspace.
#'
#' @return List with `analyses` (array of `{id, module, analysis, title}`)
#'   and `activeAnalysisId`.
#' @export
ar_analyses_list <- function() {
  ar_call("analyses_list")
}

# ---- Data ------------------------------------------------------------------

#' Get information about the currently loaded dataset.
#'
#' @return List with `status`, `path`, `rowCount`, `columnCount`,
#'   `columns` (array of `{name, type, distinctCount}`).
#' @export
ar_data_info <- function() {
  ar_call("data_info")
}

# ---- Result composition ----------------------------------------------------
# These build the `elements[]` array that the dispatcher's
# `composeResultJSON()` renders into JASP output. Each element is either:
#   { name, sourceAnalysisId? }  - reference an existing result element
#   { md_text }                  - insert a markdown block
# Elements are rendered in order, so prose and results interleave.

#' Compose results into an existing analysis.
#'
#' This is the output path of Autostat Report scripts: the report is composed
#' into the sibling analysis the script created with `ar_create_and_run()`.
#'
#' By default the target analysis is made **read-only** (`readOnly = TRUE`):
#' JASP freezes its form and never runs it again, so the composed report
#' cannot be wiped by a changed option, a refresh or a data edit. The
#' analysis keeps its own tables and plots, so the report stays intact when
#' the workspace is saved and reopened.
#'
#' @param analysisId Target analysis to write into.
#' @param elements List of element objects (see `el_ref()`, `el_md()`).
#' @param status Optional: `"fatalError"` to mark the analysis as failed.
#' @param readOnly If `TRUE` (default), make the target analysis read-only
#'   after composing. Set `FALSE` to keep it editable (a later re-run then
#'   replaces the composed output with plain analysis results).
#' @return List with `status`, `analysisId`, `module`, `analysis`.
#' @export
ar_compose_results <- function(analysisId, elements, status = NULL,
                               readOnly = TRUE) {
  params <- list(analysisId = analysisId, elements = elements,
                 readOnly = isTRUE(readOnly))
  if (!is.null(status)) params$status <- status
  ar_call("analysis_composeResults", params)
}

#' Duplicate an analysis, mark it as an annotation, and compose results
#' into the duplicate.
#'
#' The annotation is read-only, but its plots are files of the analysis it
#' was made from: they are lost from a saved workspace once that analysis is
#' removed. Autostat Report scripts therefore compose into their own sibling
#' analysis instead (`ar_compose_results()`).
#'
#' @param analysisId The source analysis to annotate (will be duplicated).
#' @param elements List of element objects (see `el_ref()`, `el_md()`).
#' @param status Optional: `"fatalError"` to mark the annotation as failed.
#' @return List with `status`, `analysisId` (the new annotation's ID),
#'   `module`, `analysis`.
#' @export
ar_create_annotation <- function(analysisId, elements, status = NULL) {
  params <- list(analysisId = analysisId, elements = elements)
  if (!is.null(status)) params$status <- status
  ar_call("analysis_createAnnotation", params)
}

#' Create or update a top-level Report analysis.
#'
#' Reports can aggregate elements from multiple analyses (each element
#' specifies `sourceAnalysisId`). Use for cross-analysis summaries.
#'
#' @param elements List of element objects (see `el_ref()`, `el_md()`).
#' @param title Optional title for the report.
#' @param reportId Optional: update an existing report by ID.
#' @param status Optional: `"fatalError"` to mark the report as failed.
#' @return List with `status`, `reportId`, `title`.
#' @export
ar_write_report <- function(elements, title = NULL, reportId = NULL,
                            status = NULL) {
  params <- list(elements = elements)
  if (!is.null(title))    params$title    <- title
  if (!is.null(reportId)) params$reportId <- reportId
  if (!is.null(status))   params$status   <- status
  ar_call("write_report", params)
}

# ---- Element constructors (build `elements[]` entries) ---------------------

#' Create a result-reference element.
#'
#' References an existing named result element (table, plot, container)
#' from `sourceAnalysisId` (defaults to the analysis being annotated).
#'
#' @param name The result element name (e.g. `"ttest"`, `"descriptives"`).
#' @param sourceAnalysisId Analysis ID that owns the element. If `NULL`,
#'   the server uses the default source (the analysis being annotated or
#'   reported on).
#' @return A list suitable for inclusion in an `elements` array.
#' @export
el_ref <- function(name, sourceAnalysisId = NULL) {
  el <- list(name = name)
  if (!is.null(sourceAnalysisId))
    el$sourceAnalysisId <- sourceAnalysisId
  el
}

#' Create a markdown-text element.
#'
#' Inserts a block of markdown (rendered as HTML by JASP) into the output.
#' Use for prose: abstracts, interpretations, conclusions.
#'
#' @param text Markdown string. Supports headings, bold, italic, lists,
#'   inline code, etc.
#' @return A list suitable for inclusion in an `elements` array.
#' @export
el_md <- function(text) {
  list(md_text = text)
}
