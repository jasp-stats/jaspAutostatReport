\name{rr_discovery}
\alias{rr_modules_list}
\alias{rr_analyses_list}
\alias{rr_data_info}
\title{Discovery RPC wrappers}
\description{
Inspect the JASP workspace: installed modules, current analyses, and the
loaded dataset.
}
\usage{
rr_modules_list()

rr_analyses_list()

rr_data_info()
}
\value{
\code{rr_modules_list()} returns a list with \code{modules} -- an array of
\code{{name, title, analyses}}.

\code{rr_analyses_list()} returns a list with \code{analyses} (array of
\code{{id, module, analysis, title}}) and \code{activeAnalysisId}.

\code{rr_data_info()} returns a list with \code{status}, \code{path},
\code{rowCount}, \code{columnCount}, and \code{columns} (array of
\code{{name, type, distinctCount}}).
}
\seealso{
\code{\link{rr_analysis_context}} for per-analysis help text.
}
