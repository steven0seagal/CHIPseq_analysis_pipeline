#!/usr/bin/env Rscript

#' Differential Binding Analysis with DiffBind
#'
#' This script performs differential binding analysis between experimental conditions
#' using the DiffBind R/Bioconductor package. It identifies genomic regions where
#' protein binding significantly differs between conditions.
#'
#' Author: ChIP-seq Pipeline Team
#' Version: 1.0.0

# Load required libraries
suppressPackageStartupMessages({
  library(DiffBind)
  library(ggplot2)
  library(dplyr)
  library(readr)
  library(stringr)
})

# Parse command line arguments
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) {
  cat("Usage: Rscript run_diffbind.R <samplesheet.csv> [output_dir]\n")
  cat("\n")
  cat("Arguments:\n")
  cat("  samplesheet.csv  Path to DiffBind sample sheet\n")
  cat("  output_dir       Output directory (default: diffbind_results)\n")
  cat("\n")
  cat("Sample sheet format (CSV):\n")
  cat("SampleID,Tissue,Factor,Condition,Replicate,bamReads,ControlID,bamControl,Peaks,PeakCaller\n")
  quit(status = 1)
}

samplesheet_file <- args[1]
output_dir <- ifelse(length(args) >= 2, args[2], "diffbind_results")

# Create output directory
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Set up logging
log_file <- file.path(output_dir, "diffbind_analysis.log")
sink(log_file, append = FALSE, type = "output", split = TRUE)

cat("=== DiffBind Differential Binding Analysis ===\n")
cat("Timestamp:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat("Sample sheet:", samplesheet_file, "\n")
cat("Output directory:", output_dir, "\n")
cat("===============================================\n\n")

#' Load and validate sample sheet
#'
#' @param file Path to sample sheet CSV file
#' @return DBA object
load_samples <- function(file) {
  cat("Loading sample sheet:", file, "\n")

  # Check if file exists
  if (!file.exists(file)) {
    stop("Sample sheet file not found: ", file)
  }

  # Read sample sheet
  samples <- read.csv(file, stringsAsFactors = FALSE)

  # Validate required columns
  required_cols <- c("SampleID", "Condition", "Replicate",
                     "bamReads", "bamControl", "Peaks")
  missing_cols <- setdiff(required_cols, colnames(samples))
  if (length(missing_cols) > 0) {
    stop("Missing required columns in sample sheet: ",
         paste(missing_cols, collapse = ", "))
  }

  # Validate file paths
  all_files <- c(samples$bamReads, samples$bamControl, samples$Peaks)
  missing_files <- all_files[!file.exists(all_files)]
  if (length(missing_files) > 0) {
    cat("Warning: The following files were not found:\n")
    cat(paste(missing_files, collapse = "\n"), "\n")
  }

  cat("Sample sheet validation passed.\n")
  cat("Number of samples:", nrow(samples), "\n")
  cat("Conditions:", paste(unique(samples$Condition), collapse = ", "), "\n\n")

  return(samples)
}

#' Create DBA object and perform counting
#'
#' @param samples Sample sheet data frame
#' @return DBA object with counts
create_dba_object <- function(samples) {
  cat("Creating DBA object...\n")

  # Create DBA object
  dba_obj <- dba(sampleSheet = samples)

  cat("DBA object created successfully.\n")
  cat("Number of consensus peaks before filtering:",
      nrow(dba.peakset(dba_obj, bRetrieve = TRUE)), "\n")

  # Count reads in peaks
  cat("Counting reads in peaks...\n")
  dba_obj <- dba.count(dba_obj, bUseSummarizeOverlaps = TRUE)

  cat("Read counting completed.\n")
  cat("Number of consensus peaks after filtering:",
      nrow(dba.peakset(dba_obj, bRetrieve = TRUE)), "\n\n")

  return(dba_obj)
}

#' Set up contrasts for differential analysis
#'
#' @param dba_obj DBA object
#' @return DBA object with contrasts
setup_contrasts <- function(dba_obj) {
  cat("Setting up contrasts...\n")

  # Get available conditions
  conditions <- unique(dba_obj$samples$Condition)
  cat("Available conditions:", paste(conditions, collapse = ", "), "\n")

  if (length(conditions) < 2) {
    stop("Need at least 2 conditions for differential analysis")
  }

  # Set up all pairwise contrasts
  contrast_count <- 0
  for (i in 1:(length(conditions) - 1)) {
    for (j in (i + 1):length(conditions)) {
      cond1 <- conditions[i]
      cond2 <- conditions[j]

      cat("Adding contrast:", cond1, "vs", cond2, "\n")
      dba_obj <- dba.contrast(dba_obj,
                              categories = DBA_CONDITION,
                              name1 = cond1, name2 = cond2)
      contrast_count <- contrast_count + 1
    }
  }

  cat("Set up", contrast_count, "contrasts.\n\n")
  return(dba_obj)
}

#' Perform differential binding analysis
#'
#' @param dba_obj DBA object with contrasts
#' @return DBA object with analysis results
perform_analysis <- function(dba_obj) {
  cat("Performing differential binding analysis...\n")

  # Perform analysis using DESeq2
  dba_obj <- dba.analyze(dba_obj, method = DBA_DESEQ2)

  cat("Analysis completed successfully.\n")

  # Print summary of results
  cat("\nAnalysis Summary:\n")
  print(dba.show(dba_obj, bContrasts = TRUE))
  cat("\n")

  return(dba_obj)
}

#' Generate results and save to files
#'
#' @param dba_obj DBA object with analysis results
#' @param output_dir Output directory
save_results <- function(dba_obj, output_dir) {
  cat("Saving results...\n")

  # Get number of contrasts
  num_contrasts <- length(dba_obj$contrasts)

  for (i in 1:num_contrasts) {
    # Get contrast information
    contrast_info <- dba.show(dba_obj, bContrasts = TRUE)[i, ]
    contrast_name <- paste(contrast_info$Group1, "vs", contrast_info$Group2, sep = "_")

    cat("Processing contrast", i, ":", contrast_name, "\n")

    # Get all results (not just significant)
    all_results <- dba.report(dba_obj, contrast = i, th = 1)

    # Get significant results (FDR < 0.05)
    sig_results <- dba.report(dba_obj, contrast = i, th = 0.05)

    # Convert to data frames
    all_df <- as.data.frame(all_results)
    sig_df <- as.data.frame(sig_results)

    # Save results
    all_file <- file.path(output_dir, paste0(contrast_name, "_all_results.csv"))
    sig_file <- file.path(output_dir, paste0(contrast_name, "_significant_results.csv"))

    write.csv(all_df, all_file, row.names = FALSE)
    write.csv(sig_df, sig_file, row.names = FALSE)

    cat("  All results saved to:", all_file, "\n")
    cat("  Significant results saved to:", sig_file, "\n")
    cat("  Number of significant sites:", nrow(sig_df), "\n")
  }

  cat("\n")
}

#' Generate visualization plots
#'
#' @param dba_obj DBA object with analysis results
#' @param output_dir Output directory
generate_plots <- function(dba_obj, output_dir) {
  cat("Generating visualization plots...\n")

  # Create plots directory
  plots_dir <- file.path(output_dir, "plots")
  dir.create(plots_dir, showWarnings = FALSE)

  # Set up PDF device for plots
  pdf_file <- file.path(plots_dir, "diffbind_analysis_plots.pdf")
  pdf(pdf_file, width = 10, height = 8)

  # PCA plot
  tryCatch({
    cat("Generating PCA plot...\n")
    dba.plotPCA(dba_obj, attributes = DBA_CONDITION, label = DBA_ID)
    title(main = "PCA Plot - Sample Clustering")
  }, error = function(e) {
    cat("Warning: Could not generate PCA plot:", e$message, "\n")
  })

  # Correlation heatmap
  tryCatch({
    cat("Generating correlation heatmap...\n")
    dba.plotHeatmap(dba_obj)
    title(main = "Sample Correlation Heatmap")
  }, error = function(e) {
    cat("Warning: Could not generate correlation heatmap:", e$message, "\n")
  })

  # Generate plots for each contrast
  num_contrasts <- length(dba_obj$contrasts)

  for (i in 1:num_contrasts) {
    contrast_info <- dba.show(dba_obj, bContrasts = TRUE)[i, ]
    contrast_name <- paste(contrast_info$Group1, "vs", contrast_info$Group2, sep = "_")

    cat("Generating plots for contrast:", contrast_name, "\n")

    # MA plot
    tryCatch({
      dba.plotMA(dba_obj, contrast = i)
      title(main = paste("MA Plot -", contrast_name))
    }, error = function(e) {
      cat("Warning: Could not generate MA plot for", contrast_name, ":", e$message, "\n")
    })

    # Volcano plot
    tryCatch({
      dba.plotVolcano(dba_obj, contrast = i)
      title(main = paste("Volcano Plot -", contrast_name))
    }, error = function(e) {
      cat("Warning: Could not generate volcano plot for", contrast_name, ":", e$message, "\n")
    })

    # Box plots
    tryCatch({
      dba.plotBox(dba_obj, contrast = i)
      title(main = paste("Box Plot -", contrast_name))
    }, error = function(e) {
      cat("Warning: Could not generate box plot for", contrast_name, ":", e$message, "\n")
    })

    # Heatmap of differentially bound sites
    tryCatch({
      dba.plotHeatmap(dba_obj, contrast = i, correlations = FALSE)
      title(main = paste("Differential Sites Heatmap -", contrast_name))
    }, error = function(e) {
      cat("Warning: Could not generate differential sites heatmap for", contrast_name, ":", e$message, "\n")
    })
  }

  dev.off()
  cat("Plots saved to:", pdf_file, "\n\n")
}

#' Main analysis function
main <- function() {
  tryCatch({
    # Load sample sheet
    samples <- load_samples(samplesheet_file)

    # Create DBA object and count reads
    dba_obj <- create_dba_object(samples)

    # Set up contrasts
    dba_obj <- setup_contrasts(dba_obj)

    # Perform differential analysis
    dba_obj <- perform_analysis(dba_obj)

    # Save results
    save_results(dba_obj, output_dir)

    # Generate plots
    generate_plots(dba_obj, output_dir)

    # Save DBA object
    rda_file <- file.path(output_dir, "diffbind_object.RData")
    save(dba_obj, file = rda_file)
    cat("DBA object saved to:", rda_file, "\n")

    cat("\n=== Analysis completed successfully! ===\n")

  }, error = function(e) {
    cat("ERROR:", e$message, "\n")
    quit(status = 1)
  })
}

# Run main analysis
main()

# Close log file
sink()