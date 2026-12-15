#'
#' Utilities for Autostat Report script authors.
#'
#' These functions help script authors write getters and compose reports
#' without depending on jaspBase internals. The per-analysis getter logic
#' (which columns, which tables, what keys) lives IN THE SCRIPT, not in
#' this package -- because it is analysis-specific and changes with each
#' JASP module release.

# ============================================================================
# Column selection
# ============================================================================

#' Select columns from a data.frame, keeping only those that exist.
#'
#' Unlike `df[, cols]` (which errors on missing columns), this silently
#' drops requested columns that are absent. This lets getters list the
#' full ideal column set without breaking when the analysis omits columns
#' for disabled options.
#'
#' Columns that ARE present are returned in the requested order, so
#' callers always know the layout.
#'
#' @param df A data.frame (possibly NULL).
#' @param cols Character vector of desired column names.
#' @return A data.frame with the intersection of `cols` and `names(df)`,
#'   in the order of `cols`. NULL if `df` is NULL.
#' @export
ar_select <- function(df, cols) {
  if (is.null(df)) return(NULL)
  present <- cols[cols %in% names(df)]
  df[, present, drop = FALSE]
}

# ============================================================================
# Safe accessors for optional results
# ============================================================================

#' Get an element from a list, returning NULL if missing.
#'
#' A convenience wrapper around `[[` that does not error on absent
#' elements or NULL input. Useful for navigating optional jaspResults
#' containers.
#'
#' @param x A list (possibly NULL).
#' @param name Element name.
#' @return The element, or NULL if not found.
#' @export
ar_get <- function(x, name) {
  if (is.null(x) || !is.list(x)) return(NULL)
  if (!name %in% names(x)) return(NULL)
  x[[name]]
}

# ============================================================================
# Pipeline helpers
# ============================================================================

#' Read the current options of an analysis.
#'
#' Convenience wrapper around `get_analyses_state` that returns just the
#' options list for a single analysis. Used by `autostatreport_main` to read
#' the source analysis's initial options before mapping them.
#'
#' @param analysisId Integer analysis identifier.
#' @return Named list of option name/value pairs.
#' @export
ar_get_options <- function(analysisId) {
  state <- ar_get_analyses_state(
    analysisIds       = as.integer(analysisId),
    include_options   = TRUE,
    options_meta_diff = FALSE
  )
  if (length(state$analyses) == 0)
    stop("Analysis not found: ", analysisId, call. = FALSE)
  state$analyses[[1]]$options
}

#' Create a new analysis and run it with the given options.
#'
#' Convenience wrapper for the Autostat Report sibling pattern: scripts create
#' a new analysis (typically with enhanced options), run it, read its
#' results and compose the report into it with `ar_compose_results()`, which
#' also makes it read-only. The sibling's options form is disabled for the
#' user from the moment it is created, so nothing can be changed while the
#' report is being built. Returns the new analysis ID.
#'
#' Inside `run_script()` the sibling is created on the same dataset and
#' filter as the source analysis the report is about, not on whichever
#' dataset the GUI shows (see `ar_analysis_create()`).
#'
#' @param module JASP module name (e.g. "jaspTTests").
#' @param analysis Analysis name (e.g. "TTestIndependent").
#' @param options Named list of option name/value pairs.
#' @param wait If TRUE (default), block until finished or timeout.
#' @param timeoutMs Max milliseconds to wait (default 120000).
#' @param title Optional title for the new analysis. `NULL` (default): the
#'   title of the source analysis the report is about (outside
#'   `run_script()`: the analysis's default title), followed by
#'   `" (Autostat Report)"`. A title given here is used as it is.
#' @param aiLabel If `TRUE`, JASP appends `" (AI)"` to the title. Default
#'   `FALSE`: the report is not AI-generated.
#' @param dataSetId,filterId Optional dataset/filter to create the sibling
#'   on instead of the source analysis's (see `ar_analysis_create()`).
#' @return Integer analysis ID of the newly created and run analysis.
#' @export
ar_create_and_run <- function(module, analysis, options,
                              wait = TRUE, timeoutMs = 120000L,
                              title = NULL, aiLabel = FALSE,
                              dataSetId = NULL, filterId = NULL) {
  if (is.null(title)) title <- .ar_report_title(module, analysis)
  sib <- ar_analysis_create(module, analysis, title = title,
                            aiLabel = aiLabel, dataSetId = dataSetId,
                            filterId = filterId, lockForm = TRUE)
  # JASP reports a failed create (e.g. an unknown filterId) as a result with
  # status "error" and no analysisId.
  if (identical(sib$status, "error") || is.null(sib$analysisId))
    stop(sprintf("Could not create %s::%s: %s", module, analysis,
                 sib$message %||% "no analysisId in the response"),
         call. = FALSE)
  ar_analysis_run(sib$analysisId, options, wait = wait, timeoutMs = timeoutMs)
  sib$analysisId
}

# Title of a report sibling: the source analysis's current title (so a title the
# user edited carries over), else the analysis's default title from the module,
# followed by " (Autostat Report)". NULL when JASP gives neither: the sibling
# then keeps its default title without the suffix.
.ar_report_title <- function(module, analysis) {
  base <- NULL
  sourceId <- .ar_config$sourceAnalysisId
  if (!is.null(sourceId)) {
    listed <- tryCatch(ar_analyses_list()$analyses, error = function(e) NULL)
    for (a in listed)
      if (identical(as.integer(a$id), as.integer(sourceId))) base <- a$title
  }
  if (is.null(base)) {
    modules <- tryCatch(ar_modules_list()$modules, error = function(e) NULL)
    for (m in modules) if (identical(m$name, module))
      for (a in m$analyses)
        if (identical(a$name %||% a$analysis, analysis)) base <- a$title
  }
  if (!is.character(base) || length(base) != 1L || !nzchar(base)) return(NULL)
  paste0(base, " (Autostat Report)")
}
