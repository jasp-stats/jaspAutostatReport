\name{el_ref}
\alias{el_ref}
\alias{el_md}
\title{Element constructors for result composition}
\description{
Build entries for the \code{elements[]} array passed to
\code{\link{rr_compose_results}}, \code{\link{rr_create_annotation}}, or
\code{\link{rr_write_report}}.
}
\usage{
el_ref(name, sourceAnalysisId = NULL)

el_md(text)
}
\arguments{
\item{name}{The result element name (e.g. \code{"ttest"},
\code{"descriptives"}).}
\item{sourceAnalysisId}{Analysis ID that owns the element. If \code{NULL}, the
server uses the default source (the analysis being annotated or reported on).}
\item{text}{Markdown string. Supports headings, bold, italic, lists, inline
code, etc.}
}
\value{
\code{el_ref()} returns a list of the form
\code{list(name = ..., sourceAnalysisId = ...)} (the \code{sourceAnalysisId}
field is omitted when \code{NULL}).

\code{el_md()} returns a list of the form \code{list(md_text = ...)}.
}
\details{
\code{el_ref()} references an existing named result element (table, plot,
container). Pass the exact \code{.meta} name -- for nested elements this is
the full underscore path (e.g. \code{"ttestDescriptives_table"}).

\code{el_md()} inserts a block of markdown (rendered as HTML by JASP) into the
output. Use for prose: abstracts, interpretations, conclusions.
}
\seealso{
\code{\link{rr_compose_results}}, \code{\link{rr_create_annotation}},
\code{\link{rr_write_report}}.
}
