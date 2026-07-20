\name{rr_analysis_lifecycle}
\alias{rr_analysis_create}
\alias{rr_analysis_run}
\alias{rr_analysis_results}
\alias{rr_get_analyses_state}
\alias{rr_analysis_context}
\title{Analysis lifecycle RPC wrappers}
\description{
Thin 1:1 wrappers around the JASP analysis-lifecycle RPC methods. These
create, run, and inspect analyses in the workspace.
}
\usage{
rr_analysis_create(module, analysis)

rr_analysis_run(analysisId, options, wait = TRUE,
                timeoutMs = 120000L, optionMetaDelta = TRUE)

rr_analysis_results(analysisId, wait = TRUE, timeoutMs = 120000L)

rr_get_analyses_state(analysisIds, include_options = TRUE,
                      options_meta_diff = TRUE,
                      include_results = FALSE,
                      include_descriptions = FALSE)

rr_analysis_context(module, analysis)
}
\arguments{
\item{module}{JASP module name (e.g. \code{"jaspTTests"}).}
\item{analysis}{Analysis name within the module (e.g. \code{"TTestIndependent"}).}
\item{analysisId}{Integer analysis identifier.}
\item{options}{Named list of option name/value pairs to set.}
\item{wait}{If \code{TRUE} (default), block until finished or timeout.}
\item{timeoutMs}{Max milliseconds to wait (default 120000).}
\item{optionMetaDelta}{If \code{TRUE} (default), return only changed option
metadata. Set \code{FALSE} for the full \code{optionMeta}.}
\item{analysisIds}{Integer vector of analysis IDs.}
\item{include_options}{If \code{TRUE} (default), include options + optionMeta.}
\item{options_meta_diff}{If \code{TRUE} (default), return only changed
optionMeta keys.}
\item{include_results}{If \code{TRUE}, include full results JSON (default
\code{FALSE} -- results can be large).}
\item{include_descriptions}{If \code{TRUE}, include human-readable option
descriptions (default \code{FALSE}).}
}
\value{
\code{rr_analysis_create()} returns a list with \code{status},
\code{analysisId}, \code{module}, \code{analysis}, \code{options},
\code{optionMeta}.

\code{rr_analysis_run()} returns a list with \code{status}
(\code{"success"}/\code{"running"}/\code{"error"}), \code{analysisId},
\code{results} (if finished), and \code{optionMetaDelta} or \code{optionMeta}.

\code{rr_analysis_results()} returns a list with \code{status} and
\code{results} (if finished).

\code{rr_get_analyses_state()} returns a list with \code{status},
\code{analyses} (list of per-analysis state), and \code{missing} (vector of
unknown IDs).

\code{rr_analysis_context()} returns a list with \code{status}, \code{module},
\code{analysis}, and \code{help} (markdown string, may be empty).
}
\details{
\code{rr_analysis_run()} combines setOptions + run + (optionally)
wait-for-results in one call. If \code{wait} is \code{TRUE} and the analysis
finishes within the timeout, the response includes \code{results}. If the
timeout fires, \code{status} is \code{"running"} -- poll with
\code{rr_analysis_results()}.

Only call \code{rr_analysis_results()} after \code{rr_analysis_run()} returned
\code{status = "running"}.
}
\seealso{
\code{\link{rr_create_and_run}} for the combined create+run pipeline helper,
\code{\link{rr_get_options}} for reading a single analysis's options.
}
