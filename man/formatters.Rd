\name{formatters}
\alias{fmt_p}
\alias{fmt_ci}
\alias{fmt_effect_size}
\alias{fmt_stat}
\alias{fmt_mean_sd}
\alias{fmt_bf}
\alias{bf_evidence_category}
\title{APA-style formatting helpers}
\description{
Generic formatting functions for common statistical reporting needs. These
produce strings suitable for embedding in markdown text via
\code{\link{el_md}}.
}
\usage{
fmt_p(p)

fmt_ci(lower, upper, digits = 2)

fmt_effect_size(d, name = "Cohen's d", digits = 2)

fmt_stat(stat, df, stat_name = "t", digits = 2)

fmt_mean_sd(mean, sd, digits = 2)

fmt_bf(bf, digits = 2)

bf_evidence_category(bf)
}
\arguments{
\item{p}{Numeric p-value.}
\item{lower}{Numeric lower bound.}
\item{upper}{Numeric upper bound.}
\item{digits}{Number of decimal places (default 2).}
\item{d}{Numeric effect size (Cohen's d).}
\item{name}{Name prefix (default \code{"Cohen's d"} for
\code{fmt_effect_size}).}
\item{stat}{The statistic value (t, F, chi-square, etc.).}
\item{df}{Degrees of freedom (numeric).}
\item{stat_name}{Name prefix for the statistic (default \code{"t"}).}
\item{mean}{Numeric mean.}
\item{sd}{Numeric standard deviation.}
\item{bf}{Numeric Bayes factor (BF10 by convention).}
}
\value{
\code{fmt_p()}, \code{fmt_ci()}, \code{fmt_effect_size()}, \code{fmt_stat()},
\code{fmt_mean_sd()}, and \code{fmt_bf()} return a character string.

\code{bf_evidence_category()} returns a list with \code{direction}
(\code{"H0"}/\code{"H1"}/\code{"NA"}), \code{bf} (numeric), \code{bf_label}
(string), and \code{category} (string).
}
\details{
Examples of the produced strings:
\itemize{
  \item \code{fmt_p(0.023)} gives \code{"p = .023"} (or \code{"p < .001"}
        for small values; no leading zero, 3 decimals).
  \item \code{fmt_ci(0.12, 0.45)} gives \code{"95\% CI [0.12, 0.45]"}.
  \item \code{fmt_effect_size(0.45)} gives \code{"Cohen's d = 0.45 (small)"}.
  \item \code{fmt_stat(2.34, 98)} gives \code{"t(98) = 2.34"}.
  \item \code{fmt_mean_sd(5.23, 1.45)} gives \code{"M = 5.23, SD = 1.45"}.
  \item \code{fmt_bf(4.5)} gives \code{"BF10 = 4.50 (moderate evidence for H1)"}.
}

\code{fmt_effect_size()} uses Cohen's conventions for d: \eqn{< 0.2}
negligible, \eqn{< 0.5} small, \eqn{< 0.8} medium, \eqn{\ge 0.8} large.

\code{bf_evidence_category()} classifies a Bayes factor into Jeffreys' (1961)
evidence categories. For BF < 1 (evidence for H0), the reciprocal is reported
as BF01. Categories (on \eqn{|BF10|}): \eqn{< 1} evidence for H0; 1--3
anecdotal; 3--10 moderate; 10--30 strong; 30--100 very strong; \eqn{> 100}
extreme.
}
\seealso{
\code{\link{el_md}} for embedding the formatted strings in a report.
}
