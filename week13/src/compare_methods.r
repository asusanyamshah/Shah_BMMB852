#!/usr/bin/env Rscript
#
# Compare the calls that edgeR and DESeq2 made on the same simulation.
#
# Usage:
#   Rscript src/compare_methods.r <outdir>
#
# Reads <outdir>/edgeR_calls.csv, <outdir>/DESeq2_calls.csv, and the two
# *_metrics.csv files written by evaluate.r. Writes:
#   <outdir>/method_agreement.csv    2x2 table of significant calls
#   <outdir>/method_metrics.csv      both methods' scores side by side
#   <outdir>/summary.md              markdown tables to paste into README.md

args   <- commandArgs(trailingOnly = TRUE)
outdir <- if (length(args) >= 1) args[1] else "results"

e <- read.csv(file.path(outdir, "edgeR_calls.csv"),  stringsAsFactors = FALSE)
d <- read.csv(file.path(outdir, "DESeq2_calls.csv"), stringsAsFactors = FALSE)

m <- merge(e, d, by = "name", suffixes = c(".edgeR", ".DESeq2"))
sig_e <- m$call.edgeR  %in% c("TP", "FP")
sig_d <- m$call.DESeq2 %in% c("TP", "FP")

agree <- data.frame(
  category = c("significant in both", "edgeR only", "DESeq2 only",
               "significant in neither", "identical call (TP/FP/TN/FN)"),
  genes    = c(sum(sig_e & sig_d), sum(sig_e & !sig_d), sum(!sig_e & sig_d),
               sum(!sig_e & !sig_d), sum(m$call.edgeR == m$call.DESeq2)))
write.csv(agree, file.path(outdir, "method_agreement.csv"), row.names = FALSE)

# Genes where the two methods disagree, useful for the "same results?" question.
disagree <- m[m$call.edgeR != m$call.DESeq2, ]
write.csv(disagree, file.path(outdir, "method_disagreements.csv"), row.names = FALSE)

met <- rbind(read.csv(file.path(outdir, "edgeR_metrics.csv")),
             read.csv(file.path(outdir, "DESeq2_metrics.csv")))
write.csv(met, file.path(outdir, "method_metrics.csv"), row.names = FALSE)

# ---- markdown summary ----
md_table <- function(df) {
  df[] <- lapply(df, function(x) if (is.numeric(x)) format(x, digits = 3) else x)
  c(paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |")))
}

lines <- c("### Confusion counts and scores", "",
           md_table(met), "",
           "### edgeR vs DESeq2 agreement", "",
           md_table(agree), "",
           sprintf("Genes with a different call between methods: %d", nrow(disagree)))
writeLines(lines, file.path(outdir, "summary.md"))

cat(paste(lines, collapse = "\n"), "\n")
