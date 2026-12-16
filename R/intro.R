#'
#' General-introduction text for Autostat Report reports.
#'
#' A fixed, shared preamble that every report opens with. It explains that
#' the report is generated automatically from the analysis results (not by
#' AI), that the blueprint is human-curated and the text output fully
#' reproducible, and that the generated text must never replace human
#' judgment and critical thinking.
#
#' The wording is deliberately centralised here so that all reports carry
#' exactly the same disclaimer: scripts emit it unchanged as the first
#' element of their annotation, e.g. `el_md(ar_general_intro())`.

# ============================================================================
# general preamble
# ============================================================================

#' Render the general report preamble.
#
#' Returns the standing disclaimer shown at the top of every Autostat Report
#' report, as markdown suitable for `el_md()`. Two paragraphs: (1) the
#' report is automatically generated from the present analysis, is not
#' AI-generated, and its text output is fully reproducible; (2) the
#' generated text is not based on human insight and must never replace
#' human judgment and critical thinking.
#
#' @return A character string (markdown), intended to be passed to `el_md()`
#'   as the first element of a report.
#' @export
ar_general_intro <- function() {
  paste0(
    "This report is automatically generated based on the results of the present analysis. ",
    "It is **not** AI-generated: the blueprint for this report has been carefully curated, ",
    "and all text output is fully reproducible.\n\n",
    "However, the generated text is not based on human insight. ",
    "It must therefore never replace human judgment and critical thinking!")
}
