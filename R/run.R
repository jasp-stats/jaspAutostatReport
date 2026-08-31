#'
#' Entry point for RoboReport scripts.
#'
#' Called by the C++ `RoboReportManager` via `engine->runScriptOnProcess()`.
#' The C++ side generates typed R code like:
#'
#' ```r
#' jaspRoboReport::run_script(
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
.rr_format_traceback <- function(calls) {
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

#' Run a RoboReport script.
#'
#' Sources the script file into a fresh environment (whose parent is the
#' jaspRoboReport namespace, so `rr_*` helpers resolve without a `::`
#' prefix), then calls the `roboreport_main(analysisId)` function that
#' every script must define.
#'
#' Endpoint configuration (`rpcHost`/`rpcPort`) is stored in a
#' package-level environment; script code never touches it directly.
#'
#' @param path Filesystem path to the RoboReport script.
#' @param analysisId The integer ID of the source analysis to report on.
#' @param rpcHost Hostname/IP of the JASP RPC server.
#' @param rpcPort Port of the JASP RPC server.
#' @param timeoutMs RPC request timeout in milliseconds (default 60000).
#' @return The return value of `roboreport_main()`, invisibly.
#' @export
run_script <- function(path, analysisId, rpcHost, rpcPort,
                       timeoutMs = 60000L) {

  if (!file.exists(path))
    stop("RoboReport script not found: ", path, call. = FALSE)

  # Store endpoint config for rr_call() - script code never sees these.
  .rr_set_endpoint(host = rpcHost, port = rpcPort, timeoutMs = timeoutMs)

  # Source into a fresh env whose parent is this package's namespace.
  # This lets script code call rr_results(), rr_analysis_run(), etc.
  # without a jaspRoboReport:: prefix, while keeping the script's own
  # definitions out of the global env.
  script_env <- new.env(parent = asNamespace("jaspRoboReport"))

  tryCatch(
    source(path, local = script_env),
    error = function(e) {
      stop("Failed to source RoboReport script: ", conditionMessage(e),
           call. = FALSE)
    }
  )

  # The script contract: every script defines roboreport_main(analysisId).
  if (!exists("roboreport_main", envir = script_env, inherits = FALSE)) {
    stop(
      "RoboReport script must define: ",
      "roboreport_main <- function(analysisId) { ... }\n",
      "Missing in: ", path,
      call. = FALSE
    )
  }

  main_fn <- get("roboreport_main", envir = script_env)
  if (!is.function(main_fn)) {
    stop("'roboreport_main' must be a function, got: ",
         class(main_fn), call. = FALSE)
  }

  # Fire it. analysisId is the one typed parameter every script gets.
  # Wrap the call so that on error the R call stack is captured and appended
  # to the error message. The JASP engine surfaces everything after "Error: "
  # in the RoboReport error popup, so the popup then includes a traceback that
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
      .rr_format_traceback(traceback_calls)
    ), call. = FALSE)
  }

  invisible(result)
}
