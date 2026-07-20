\name{run_script}
\alias{run_script}
\title{Run a RoboReport script}
\description{
Sources the script file into a fresh environment (whose parent is the
jaspRoboReport namespace, so \code{rr_*} helpers resolve without a \code{::}
prefix), then calls the \code{roboreport_main(analysisId)} function that
every script must define.

Endpoint configuration (\code{rpcHost}/\code{rpcPort}) is stored in a
package-level environment; script code never touches it directly.
}
\usage{
run_script(path, analysisId, rpcHost, rpcPort, timeoutMs = 60000L)
}
\arguments{
\item{path}{Filesystem path to the RoboReport script.}
\item{analysisId}{The integer ID of the source analysis to report on.}
\item{rpcHost}{Hostname/IP of the JASP RPC server.}
\item{rpcPort}{Port of the JASP RPC server.}
\item{timeoutMs}{RPC request timeout in milliseconds (default 60000).}
}
\value{
The return value of \code{roboreport_main()}, invisibly.
}
\details{
This is the C++ entry point. The C++ \code{RoboReportManager} generates typed
R code like:

\preformatted{
jaspRoboReport::run_script(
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
\code{\link{rr_call}} for the underlying RPC transport.
}
