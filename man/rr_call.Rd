\name{rr_call}
\alias{rr_call}
\title{Call a JASP JSON-RPC method over HTTP}
\description{
Sends a JSON-RPC 2.0 POST to the JASP RPC server and returns the parsed
\code{result} object on success. Throws an error on HTTP failure or if the
response contains a JSON-RPC \code{error} object.

The JASP dispatcher enforces a single in-flight call at a time. This blocking
call naturally satisfies that constraint -- never issue concurrent
\code{rr_call}s.
}
\usage{
rr_call(method, params = list())
}
\arguments{
\item{method}{The JSON-RPC method name (e.g. \code{"analysis_run"}).}
\item{params}{A named list of parameters. Defaults to an empty list.}
}
\value{
The parsed \code{result} field as an R list (or scalar).
}
\details{
Endpoint configuration (host, port, timeout) is stored in a package-level
environment set by \code{\link{run_script}}. Scripts never touch host/port
directly.
}
\seealso{
\code{\link{run_script}} for the entry point that configures the endpoint.
}
