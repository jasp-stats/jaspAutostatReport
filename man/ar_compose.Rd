\name{ar_compose}
\alias{ar_compose_results}
\alias{ar_create_annotation}
\alias{ar_write_report}
\title{Compose results into JASP output}
\description{
Build the \code{elements[]} array that the dispatcher renders into JASP
output. Each element is either a result reference (\code{\link{el_ref}}) or a
markdown block (\code{\link{el_md}}); elements are rendered in order, so prose
and results interleave.
}
\usage{
ar_compose_results(analysisId, elements, status = NULL, readOnly = TRUE)

ar_create_annotation(analysisId, elements, status = NULL)

ar_write_report(elements, title = NULL, reportId = NULL, status = NULL)
}
\arguments{
\item{analysisId}{Target analysis to write into (for
\code{ar_compose_results}), or the source analysis to duplicate and annotate
(for \code{ar_create_annotation}).}
\item{elements}{List of element objects (see \code{\link{el_ref}},
\code{\link{el_md}}).}
\item{status}{Optional: \code{"fatalError"} to mark the output as failed.}
\item{readOnly}{If \code{TRUE} (default), make the target analysis read-only
after composing. Set \code{FALSE} to keep it editable (a later re-run then
replaces the composed output with plain analysis results).}
\item{title}{Optional title for the report.}
\item{reportId}{Optional: update an existing report by ID.}
}
\value{
\code{ar_compose_results()} returns a list with \code{status},
\code{analysisId}, \code{module}, \code{analysis}.

\code{ar_create_annotation()} returns a list with \code{status},
\code{analysisId} (the new annotation's ID), \code{module}, \code{analysis}.

\code{ar_write_report()} returns a list with \code{status}, \code{reportId},
\code{title}.
}
\details{
\code{ar_compose_results()} is the output path of Autostat Report scripts:
the report is composed into the sibling analysis the script created with
\code{\link{ar_create_and_run}}. By default that analysis is then made
read-only: JASP freezes its form and never runs it again, so the composed
report cannot be wiped by a changed option, a refresh or a data edit. The
analysis keeps its own tables and plots, so the report stays intact when the
workspace is saved and reopened.

\code{ar_create_annotation()} duplicates an analysis and composes into the
copy. The annotation is read-only, but its plots are files of the analysis it
was made from: they are lost from a saved workspace once that analysis is
removed.

\code{ar_write_report()} creates or updates a top-level Report analysis.
Reports can aggregate elements from multiple analyses (each element specifies
\code{sourceAnalysisId}). Use for cross-analysis summaries.
}
\seealso{
\code{\link{el_ref}}, \code{\link{el_md}} for building \code{elements}.
}
