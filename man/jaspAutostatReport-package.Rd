\name{jaspAutostatReport-package}
\alias{jaspAutostatReport-package}
\alias{jaspAutostatReport}
\docType{package}
\title{JASP Autostat Report}
\description{
Deterministic R scripting layer for generating annotated statistical reports
via the JASP JSON-RPC toolset. Provides ergonomic wrappers around the JASP
RPC methods (\code{analysis_run}, \code{analysis_results},
\code{analysis_createAnnotation}, \code{write_report}, etc.) and a small
element-builder API (\code{\link{el_md}}, \code{\link{el_ref}}) for composing
prose and result references into reports.

Autostat Report scripts are fired from the \emph{Autostat Report} button in the JASP
analysis UI. The C++ \code{AutostatReportManager} calls
\code{\link{run_script}}, which sources the script and invokes its
\code{autostatreport_main(analysisId)} function.
}
\section{Main entry points}{
\itemize{
  \item \code{\link{run_script}} -- C++ entry point that runs a script.
  \item \code{\link{ar_call}} -- low-level JSON-RPC transport.
  \item \code{\link{ar_results}} -- read and normalize analysis results.
  \item \code{\link{ar_create_annotation}}, \code{\link{ar_compose_results}},
        \code{\link{ar_write_report}} -- write composed output back to JASP.
  \item \code{\link{el_ref}}, \code{\link{el_md}} -- element constructors.
}
}
\seealso{
\code{\link{run_script}}, \code{\link{ar_call}}, \code{\link{ar_results}}
}
\author{
JASP Team
}
\keyword{package}
