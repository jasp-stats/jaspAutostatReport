#'
#' Entry point for Autostat Report scripts.
#'
#' Called by the C++ `AutostatReportManager` via `engine->runScriptOnProcess()`.
#' The C++ side generates typed R code like:
#'
#' ```r
#' jaspAutostatReport::run_script(
#'     path       = "/opt/.../TTestIndependent.R",
#'     analysisId = 123L,
#'     rpcHost    = "127.0.0.1",
#'     rpcPort    = 48164L
#' )
#' ```
#'
#' No environment variables are used - all context is passed as typed
#' function arguments.

# ============================================================================
# run_script - the C++ entry point
# ============================================================================

# Format a captured call stack (from sys.calls()) into a readable, numbered
# traceback, dropping the tryCatch/withCallingHandlers machinery frames so the
# output shows only the script's own call chain (e.g. which builder failed).
.ar_format_traceback <- function(calls) {
  if (is.null(calls) || length(calls) == 0)
    return("  (no traceback available)")
  deparsed <- vapply(calls, function(cl)
    paste(deparse(cl, width.cutoff = 500L), collapse = " "), character(1))
  machinery <- grepl(
    "^(tryCatch|doTryCatch|withCallingHandlers)|^local\\(|^h\\(simpleError|sys\\.calls\\(\\)|traceback_calls",
    deparsed)
  deparsed <- deparsed[!machinery]
  if (length(deparsed) == 0)
    return("  (no traceback available)")
  paste(sprintf("%3d: %s", seq_along(deparsed), deparsed), collapse = "\n")
}

#' Run an Autostat Report script.
#'
#' Sources the script file into a fresh environment (whose parent is the
#' jaspAutostatReport namespace, so `ar_*` helpers resolve without a `::`
#' prefix), then calls the `autostatreport_main(analysisId)` function that
#' every script must define.
#'
#' Endpoint configuration (`rpcHost`/`rpcPort`) is stored in a
#' package-level environment; script code never touches it directly. So is
#' `analysisId` for the duration of the run: `ar_analysis_create()` and
#' `ar_create_and_run()` use it to create sibling analyses on the source
#' analysis's dataset and filter.
#'
#' @param path Filesystem path to the Autostat Report script.
#' @param analysisId The integer ID of the source analysis to report on.
#' @param rpcHost Hostname/IP of the JASP RPC server.
#' @param rpcPort Port of the JASP RPC server.
#' @param timeoutMs RPC request timeout in milliseconds (default 60000).
#' @return The return value of `autostatreport_main()`, invisibly.
#' @export
run_script <- function(path, analysisId, rpcHost, rpcPort,
                       timeoutMs = 60000L) {

  if (!file.exists(path))
    stop("Autostat Report script not found: ", path, call. = FALSE)

  # Store endpoint config for ar_call() - script code never sees these.
  .ar_set_endpoint(host = rpcHost, port = rpcPort, timeoutMs = timeoutMs)

  # Remember the source analysis for this run, so ar_analysis_create() /
  # ar_create_and_run() bind the sibling to the source's dataset and filter.
  previousSourceId <- .ar_config$sourceAnalysisId
  .ar_config$sourceAnalysisId <- as.integer(analysisId)
  on.exit(.ar_config$sourceAnalysisId <- previousSourceId, add = TRUE)

  # Source into a fresh env whose parent is this package's namespace.
  # This lets script code call ar_results(), ar_analysis_run(), etc.
  # without a jaspAutostatReport:: prefix, while keeping the script's own
  # definitions out of the global env.
  script_env <- new.env(parent = asNamespace("jaspAutostatReport"))

  tryCatch(
    source(path, local = script_env),
    error = function(e) {
      stop("Failed to source Autostat Report script: ", conditionMessage(e),
           call. = FALSE)
    }
  )

  # The script contract: every script defines autostatreport_main(analysisId).
  if (!exists("autostatreport_main", envir = script_env, inherits = FALSE)) {
    stop(
      "Autostat Report script must define: ",
      "autostatreport_main <- function(analysisId) { ... }\n",
      "Missing in: ", path,
      call. = FALSE
    )
  }

  main_fn <- get("autostatreport_main", envir = script_env)
  if (!is.function(main_fn)) {
    stop("'autostatreport_main' must be a function, got: ",
         class(main_fn), call. = FALSE)
  }

  # Fire it. analysisId is the one typed parameter every script gets.
  # Wrap the call so that on error the R call stack is captured and appended
  # to the error message. The JASP engine surfaces everything after "Error: "
  # in the Autostat Report error popup, so the popup then includes a traceback that
  # pinpoints the failing builder (e.g. build_abstract) instead of a bare
  # "argument is of length zero".
  traceback_calls <- NULL
  result <- tryCatch(
    withCallingHandlers(
      main_fn(analysisId = analysisId),
      error = function(e) { traceback_calls <<- sys.calls() }
    ),
    error = function(e) e
  )

  if (inherits(result, "error")) {
    stop(sprintf(
      "%s\n\n--- Traceback (most recent call last) ---\n%s",
      conditionMessage(result),
      .ar_format_traceback(traceback_calls)
    ), call. = FALSE)
  }

  invisible(result)
}
