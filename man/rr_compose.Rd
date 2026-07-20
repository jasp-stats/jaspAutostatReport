\name{rr_compose}
\alias{rr_compose_results}
\alias{rr_create_annotation}
\alias{rr_write_report}
\title{Compose results into JASP output}
\description{
Build the \code{elements[]} array that the dispatcher renders into JASP
output. Each element is either a result reference (\code{\link{el_ref}}) or a
markdown block (\code{\link{el_md}}); elements are rendered in order, so prose
and results interleave.
}
\usage{
rr_compose_results(analysisId, elements, status = NULL)

rr_create_annotation(analysisId, elements, status = NULL)

rr_write_report(elements, title = NULL, reportId = NULL, status = NULL)
}
\arguments{
\item{analysisId}{Target analysis to write into (for
\code{rr_compose_results}), or the source analysis to duplicate and annotate
(for \code{rr_create_annotation}).}
\item{elements}{List of element objects (see \code{\link{el_ref}},
\code{\link{el_md}}).}
\item{status}{Optional: \code{"fatalError"} to mark the output as failed.}
\item{title}{Optional title for the report.}
\item{reportId}{Optional: update an existing report by ID.}
}
\value{
\code{rr_compose_results()} returns a list with \code{status},
\code{analysisId}, \code{module}, \code{analysis}.

\code{rr_create_annotation()} returns a list with \code{status},
\code{analysisId} (the new annotation's ID), \code{module}, \code{analysis}.

\code{rr_write_report()} returns a list with \code{status}, \code{reportId},
\code{title}.
}
\details{
\code{rr_create_annotation()} is the primary output path for RoboReport
scripts: the source analysis stays pristine, and the annotation appears
alongside it.

\code{rr_write_report()} creates or updates a top-level Report analysis.
Reports can aggregate elements from multiple analyses (each element specifies
\code{sourceAnalysisId}). Use for cross-analysis summaries.
}
\seealso{
\code{\link{el_ref}}, \code{\link{el_md}} for building \code{elements}.
}
