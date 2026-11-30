#!/usr/bin/env Rscript
#
# Collect the metrics from several independent simulations so we can see how
# much the results change when the simulation is rerun.
#
# Usage:
#   Rscript src/summarize_runs.r <runs_dir> <outfile>
#
# Expects <runs_dir>/run*/results/method_metrics.csv (written by compare_methods.r).

args     <- commandArgs(trailingOnly = TRUE)
runs_dir <- if (length(args) >= 1) args[1] else "runs"
outfile  <- if (length(args) >= 2) args[2] else "results/rerun_summary.csv"

files <- Sys.glob(file.path(runs_dir, "run*", "results", "method_metrics.csv"))
if (length(files) == 0) stop("no method_metrics.csv files found under ", runs_dir)

all <- do.call(rbind, lapply(files, function(f) {
  x <- read.csv(f, stringsAsFactors = FALSE)
  x$run <- basename(dirname(dirname(f)))
  x
}))
all <- all[all$subset == "all_genes", ]

dir.create(dirname(outfile), showWarnings = FALSE, recursive = TRUE)
write.csv(all, sub("\\.csv$", "_per_run.csv", outfile), row.names = FALSE)

cols <- c("TP", "FP", "TN", "FN", "precision", "sensitivity", "F1", "MCC")
summ <- do.call(rbind, lapply(split(all, all$method), function(x) {
  data.frame(method = x$method[1], runs = nrow(x),
             t(sapply(cols, function(c)
               sprintf("%.3g ± %.2g", mean(x[[c]]), sd(x[[c]])))),
             check.names = FALSE)
}))
write.csv(summ, outfile, row.names = FALSE)

cat("\n=== per run ===\n");          print(all[, c("run", "method", cols)], row.names = FALSE)
cat("\n=== mean ± sd across runs ===\n"); print(summ, row.names = FALSE)
