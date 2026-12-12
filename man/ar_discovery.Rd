\name{ar_discovery}
\alias{ar_modules_list}
\alias{ar_analyses_list}
\alias{ar_data_info}
\title{Discovery RPC wrappers}
\description{
Inspect the JASP workspace: installed modules, current analyses, and the
loaded dataset.
}
\usage{
ar_modules_list()

ar_analyses_list()

ar_data_info()
}
\value{
\code{ar_modules_list()} returns a list with \code{modules} -- an array of
\code{{name, title, analyses}}.

\code{ar_analyses_list()} returns a list with \code{analyses} (array of
\code{{id, module, analysis, title}}) and \code{activeAnalysisId}.

\code{ar_data_info()} returns a list with \code{status}, \code{path},
\code{rowCount}, \code{columnCount}, and \code{columns} (array of
\code{{name, type, distinctCount}}).
}
\seealso{
\code{\link{ar_analysis_context}} for per-analysis help text.
}
