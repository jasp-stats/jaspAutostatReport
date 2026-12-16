\name{run_script}
\alias{run_script}
\title{Run an Autostat Report script}
\description{
Sources the script file into a fresh environment (whose parent is the
jaspAutostatReport namespace, so \code{ar_*} helpers resolve without a \code{::}
prefix), then calls the \code{autostatreport_main(analysisId)} function that
every script must define.

Endpoint configuration (\code{rpcHost}/\code{rpcPort}) is stored in a
package-level environment; script code never touches it directly. So is
\code{analysisId} for the duration of the run: \code{\link{ar_analysis_create}()}
and \code{\link{ar_create_and_run}()} use it to create sibling analyses on
the source analysis's dataset and filter.
}
\usage{
run_script(path, analysisId, rpcHost, rpcPort, timeoutMs = 60000L)
}
\arguments{
\item{path}{Filesystem path to the Autostat Report script.}
\item{analysisId}{The integer ID of the source analysis to report on.}
\item{rpcHost}{Hostname/IP of the JASP RPC server.}
\item{rpcPort}{Port of the JASP RPC server.}
\item{timeoutMs}{RPC request timeout in milliseconds (default 60000).}
}
\value{
The return value of \code{autostatreport_main()}, invisibly.
}
\details{
This is the C++ entry point. The C++ \code{AutostatReportManager} generates typed
R code like:

\preformatted{
jaspAutostatReport::run_script(
    path       = "/opt/.../TTestIndependent.R",
    analysisId = 123L,
    rpcHost    = "127.0.0.1",
    rpcPort    = 48164L
)
}

No environment variables are used -- all context is passed as typed function
arguments.
}
\seealso{
\code{\link{ar_call}} for the underlying RPC transport.
}
