\name{ar_pipeline}
\alias{ar_get_options}
\alias{ar_create_and_run}
\alias{ar_select}
\alias{ar_get}
\title{Pipeline helpers for Autostat Report scripts}
\description{
Convenience functions that help script authors read options, create sibling
analyses, and navigate results without depending on jaspBase internals.
}
\usage{
ar_get_options(analysisId)

ar_create_and_run(module, analysis, options, wait = TRUE,
                  timeoutMs = 120000L, title = NULL, aiLabel = FALSE,
                  dataSetId = NULL, filterId = NULL)

ar_select(df, cols)

ar_get(x, name)
}
\arguments{
\item{analysisId}{Integer analysis identifier.}
\item{module}{JASP module name (e.g. \code{"jaspTTests"}).}
\item{analysis}{Analysis name (e.g. \code{"TTestIndependent"}).}
\item{options}{Named list of option name/value pairs.}
\item{wait}{If \code{TRUE} (default), block until finished or timeout.}
\item{timeoutMs}{Max milliseconds to wait (default 120000).}
\item{title}{Optional title for the new analysis. \code{NULL} (default): the
title of the source analysis the report is about (outside
\code{run_script()}: the analysis's default title), followed by
\code{" (Autostat Report)"}. A title given here is used as it is.}
\item{aiLabel}{If \code{TRUE}, JASP appends \code{" (AI)"} to the title.
Default \code{FALSE}: the report is not AI-generated.}
\item{dataSetId, filterId}{Optional dataset/filter to create the sibling on
instead of the source analysis's (see \code{\link{ar_analysis_create}}).}
\item{df}{A data.frame (possibly \code{NULL}).}
\item{cols}{Character vector of desired column names.}
\item{x}{A list (possibly \code{NULL}).}
\item{name}{Element name.}
}
\value{
\code{ar_get_options()} returns a named list of option name/value pairs.

\code{ar_create_and_run()} returns the integer analysis ID of the newly
created and run analysis.

\code{ar_select()} returns a data.frame with the intersection of \code{cols}
and \code{names(df)}, in the order of \code{cols}; \code{NULL} if \code{df}
is \code{NULL}.

\code{ar_get()} returns the element, or \code{NULL} if not found.
}
\details{
Inside \code{\link{run_script}()}, \code{ar_create_and_run()} creates the
sibling on the same dataset and filter as the source analysis the report is
about, not on whichever dataset the GUI shows (see
\code{\link{ar_analysis_create}}). It stops with an error if JASP could not
create the analysis. The sibling's options form is disabled for the user from
the moment it is created (\code{lockForm}), so nothing can be changed while the
report is being built.

\code{ar_select()} differs from \code{df[, cols]} in that it silently drops
requested columns that are absent, letting getters list the full ideal column
set without breaking when the analysis omits columns for disabled options.

\code{ar_get()} is a convenience wrapper around \code{[[} that does not error
on absent elements or \code{NULL} input -- useful for navigating optional
jaspResults containers.
}
\seealso{
\code{\link{ar_results}} for reading normalized results,
\code{\link{ar_analysis_create}} and \code{\link{ar_analysis_run}} for the
underlying RPC calls.
}
