\name{ar_analysis_lifecycle}
\alias{ar_analysis_create}
\alias{ar_analysis_binding}
\alias{ar_analysis_run}
\alias{ar_analysis_results}
\alias{ar_get_analyses_state}
\alias{ar_analysis_context}
\title{Analysis lifecycle RPC wrappers}
\description{
Thin 1:1 wrappers around the JASP analysis-lifecycle RPC methods. These
create, run, and inspect analyses in the workspace.
}
\usage{
ar_analysis_create(module, analysis, title = NULL, aiLabel = FALSE,
                   dataSetId = NULL, filterId = NULL, lockForm = FALSE)

ar_analysis_binding(analysisId)

ar_analysis_run(analysisId, options, wait = TRUE,
                timeoutMs = 120000L, optionMetaDelta = TRUE)

ar_analysis_results(analysisId, wait = TRUE, timeoutMs = 120000L)

ar_get_analyses_state(analysisIds, include_options = TRUE,
                      options_meta_diff = TRUE,
                      include_results = FALSE,
                      include_descriptions = FALSE)

ar_analysis_context(module, analysis)
}
\arguments{
\item{module}{JASP module name (e.g. \code{"jaspTTests"}).}
\item{analysis}{Analysis name within the module (e.g. \code{"TTestIndependent"}).}
\item{title}{Optional title for the new analysis. \code{NULL} (default) keeps
the analysis's own default title.}
\item{aiLabel}{If \code{TRUE}, JASP appends \code{" (AI)"} to the title of the
new analysis. Default \code{FALSE}.}
\item{dataSetId}{Optional id of the dataset to create the analysis on (bound
to that dataset's default filter). \code{NULL} (default): see Details.}
\item{filterId}{Optional id of the filter to create the analysis on; it
determines the dataset too. If both are given they must agree. \code{NULL}
(default): see Details.}
\item{lockForm}{If \code{TRUE}, JASP disables the options form of the new
analysis for the user from the start; \code{ar_analysis_run()} can still set
options. Used for report siblings, so the user cannot change options while
the report is being built. Default \code{FALSE}; an older JASP ignores it.}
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
\code{ar_analysis_create()} returns a list with \code{status},
\code{analysisId}, \code{module}, \code{analysis}, \code{options},
\code{optionMeta} (newer JASP also \code{dataSetId}, \code{filterId}).

\code{ar_analysis_binding()} returns a named list with \code{dataSetId}
and/or \code{filterId} (integers), holding only the ids JASP reported; an
empty list if it reported none. It errors if the analysis does not exist.

\code{ar_analysis_run()} returns a list with \code{status}
(\code{"success"}/\code{"running"}/\code{"error"}), \code{analysisId},
\code{results} (if finished), and \code{optionMetaDelta} or \code{optionMeta}.

\code{ar_analysis_results()} returns a list with \code{status} and
\code{results} (if finished).

\code{ar_get_analyses_state()} returns a list with \code{status},
\code{analyses} (list of per-analysis state), and \code{missing} (vector of
unknown IDs).

\code{ar_analysis_context()} returns a list with \code{status}, \code{module},
\code{analysis}, and \code{help} (markdown string, may be empty).
}
\details{
JASP marks analyses created over RPC with an \code{" (AI)"} title suffix,
because the RPC toolset is mostly driven by AI agents. Autostat Report output
is deterministic, not AI-generated, so \code{ar_analysis_create()} asks JASP
to leave the suffix off (\code{aiLabel = FALSE}).

With several datasets open, JASP binds a new analysis to the dataset shown
in the GUI unless told otherwise. Inside \code{\link{run_script}()},
\code{ar_analysis_create()} therefore binds the new analysis to the data of
the source analysis the report is about: it looks up the source's binding
with \code{ar_analysis_binding()} (one extra RPC call) and sends its
\code{filterId}, or its \code{dataSetId} if JASP reports no filter. A JASP
without multiple datasets reports neither; nothing is sent then and the
request is the same as without these parameters. Pass \code{dataSetId}
and/or \code{filterId} to choose the binding yourself (no lookup then).

\code{ar_analysis_binding()} asks JASP for the analysis's identity
(\code{analysis_results} with \code{wait = FALSE}: returns at once, never
runs anything).

\code{ar_analysis_run()} combines setOptions + run + (optionally)
wait-for-results in one call. If \code{wait} is \code{TRUE} and the analysis
finishes within the timeout, the response includes \code{results}. If the
timeout fires, \code{status} is \code{"running"} -- poll with
\code{ar_analysis_results()}.

Only call \code{ar_analysis_results()} after \code{ar_analysis_run()} returned
\code{status = "running"}.
}
\seealso{
\code{\link{ar_create_and_run}} for the combined create+run pipeline helper,
\code{\link{ar_get_options}} for reading a single analysis's options.
}
