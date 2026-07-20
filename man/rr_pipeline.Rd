\name{rr_pipeline}
\alias{rr_get_options}
\alias{rr_create_and_run}
\alias{rr_select}
\alias{rr_get}
\title{Pipeline helpers for RoboReport scripts}
\description{
Convenience functions that help script authors read options, create sibling
analyses, and navigate results without depending on jaspBase internals.
}
\usage{
rr_get_options(analysisId)

rr_create_and_run(module, analysis, options, wait = TRUE,
                  timeoutMs = 120000L)

rr_select(df, cols)

rr_get(x, name)
}
\arguments{
\item{analysisId}{Integer analysis identifier.}
\item{module}{JASP module name (e.g. \code{"jaspTTests"}).}
\item{analysis}{Analysis name (e.g. \code{"TTestIndependent"}).}
\item{options}{Named list of option name/value pairs.}
\item{wait}{If \code{TRUE} (default), block until finished or timeout.}
\item{timeoutMs}{Max milliseconds to wait (default 120000).}
\item{df}{A data.frame (possibly \code{NULL}).}
\item{cols}{Character vector of desired column names.}
\item{x}{A list (possibly \code{NULL}).}
\item{name}{Element name.}
}
\value{
\code{rr_get_options()} returns a named list of option name/value pairs.

\code{rr_create_and_run()} returns the integer analysis ID of the newly
created and run analysis.

\code{rr_select()} returns a data.frame with the intersection of \code{cols}
and \code{names(df)}, in the order of \code{cols}; \code{NULL} if \code{df}
is \code{NULL}.

\code{rr_get()} returns the element, or \code{NULL} if not found.
}
\details{
\code{rr_select()} differs from \code{df[, cols]} in that it silently drops
requested columns that are absent, letting getters list the full ideal column
set without breaking when the analysis omits columns for disabled options.

\code{rr_get()} is a convenience wrapper around \code{[[} that does not error
on absent elements or \code{NULL} input -- useful for navigating optional
jaspResults containers.
}
\seealso{
\code{\link{rr_results}} for reading normalized results,
\code{\link{rr_analysis_create}} and \code{\link{rr_analysis_run}} for the
underlying RPC calls.
}
