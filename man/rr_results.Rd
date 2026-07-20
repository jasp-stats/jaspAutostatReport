\name{rr_results}
\alias{rr_results}
\title{Read and normalize the RDS results for a finished analysis}
\description{
Calls \code{analysis_results} to obtain the \code{jaspResultsRds} path, reads
the RDS, strips all jaspBase wrapper junk, and returns a clean named list of
data.frames (tables) and lists with \code{$plotObject} (plots).

The returned list elements are named by jaspBase's localized TITLES, not the
stable programmatic keys. Per-analysis getters use positional indexing
internally so scripts never have to deal with this.
}
\usage{
rr_results(analysisId)
}
\arguments{
\item{analysisId}{Integer analysis identifier (must be finished).}
}
\value{
A named list of data.frames and/or plot lists. Each plot list contains
\code{$plotObject} (the ggplot/lattice object, or NULL if the RDS was
stripped) and optionally \code{$export} (machine-readable plot data tagged
by the analysis author).
}
\details{
This is the ONLY file that knows about jaspBase's RDS format. Everything
above it (getters, scripts) sees clean data.frames and plot objects.

Known jaspBase warts handled here:
\itemize{
  \item \code{jaspObjectEnvironment} attr: XPtr bloat (729K -> 715 bytes).
  \item Elements named by localized TITLE, not stable KEY.
  \item Placeholder strings (".", "") for uncomputed values.
  \item \code{.isNewGroup} internal column leaks into the data.frame.
}
}
\seealso{
\code{\link{rr_analysis_results}} for the underlying RPC call.
}
