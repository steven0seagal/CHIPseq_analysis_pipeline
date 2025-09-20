#!/usr/bin/env Rscript

#' Functional Enrichment Analysis for ChIP-seq Results
#'
#' This script performs Gene Ontology (GO) and KEGG pathway enrichment analysis
#' on gene lists derived from ChIP-seq peak annotation results using clusterProfiler.
#'
#' Author: ChIP-seq Pipeline Team
#' Version: 1.0.0

# Load required libraries
suppressPackageStartupMessages({
  library(clusterProfiler)
  library(org.Hs.eg.db)  # Human annotation database
  library(ggplot2)
  library(dplyr)
  library(readr)
  library(stringr)
  library(DOSE)
  library(enrichplot)
})

# Parse command line arguments
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) {
  cat("Usage: Rscript run_enrichment.R <gene_list.txt> [organism] [output_dir]\n")
  cat("\n")
  cat("Arguments:\n")
  cat("  gene_list.txt    Path to file containing gene symbols (one per line)\n")
  cat("  organism         Target organism (default: human)\n")
  cat("                   Options: human, mouse, fly, worm, yeast\n")
  cat("  output_dir       Output directory (default: enrichment_results)\n")
  cat("\n")
  cat("Example:\n")
  cat("  Rscript run_enrichment.R target_genes.txt human enrichment_output\n")
  quit(status = 1)
}

gene_file <- args[1]
organism <- ifelse(length(args) >= 2, args[2], "human")
output_dir <- ifelse(length(args) >= 3, args[3], "enrichment_results")

# Create output directory
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Set up logging
log_file <- file.path(output_dir, "enrichment_analysis.log")
sink(log_file, append = FALSE, type = "output", split = TRUE)

cat("=== Functional Enrichment Analysis ===\n")
cat("Timestamp:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat("Gene list file:", gene_file, "\n")
cat("Organism:", organism, "\n")
cat("Output directory:", output_dir, "\n")
cat("=====================================\n\n")

#' Set up organism-specific databases
#'
#' @param organism Organism name
#' @return List with OrgDb and KEGG organism code
setup_organism <- function(organism) {
  organism <- tolower(organism)

  org_info <- switch(organism,
    "human" = list(
      OrgDb = org.Hs.eg.db,
      kegg_org = "hsa",
      name = "Homo sapiens"
    ),
    "mouse" = list(
      OrgDb = org.Mm.eg.db,
      kegg_org = "mmu",
      name = "Mus musculus"
    ),
    "fly" = list(
      OrgDb = org.Dm.eg.db,
      kegg_org = "dme",
      name = "Drosophila melanogaster"
    ),
    "worm" = list(
      OrgDb = org.Ce.eg.db,
      kegg_org = "cel",
      name = "Caenorhabditis elegans"
    ),
    "yeast" = list(
      OrgDb = org.Sc.sgd.db,
      kegg_org = "sce",
      name = "Saccharomyces cerevisiae"
    ),
    # Default to human
    list(
      OrgDb = org.Hs.eg.db,
      kegg_org = "hsa",
      name = "Homo sapiens"
    )
  )

  cat("Using organism:", org_info$name, "\n")
  cat("KEGG organism code:", org_info$kegg_org, "\n\n")

  return(org_info)
}

#' Load and validate gene list
#'
#' @param file Path to gene list file
#' @return Character vector of gene symbols
load_gene_list <- function(file) {
  cat("Loading gene list from:", file, "\n")

  if (!file.exists(file)) {
    stop("Gene list file not found: ", file)
  }

  # Try to read the file
  tryCatch({
    # Try reading as simple text file (one gene per line)
    genes <- readLines(file)
    genes <- genes[genes != ""]  # Remove empty lines
    genes <- trimws(genes)       # Trim whitespace
  }, error = function(e) {
    # Try reading as CSV/TSV
    tryCatch({
      gene_data <- read.table(file, header = TRUE, sep = "\t", stringsAsFactors = FALSE)
      if (ncol(gene_data) >= 1) {
        genes <- gene_data[, 1]  # Take first column
      } else {
        stop("No valid gene column found")
      }
    }, error = function(e2) {
      stop("Could not read gene list file. Please ensure it contains one gene symbol per line.")
    })
  })

  # Remove duplicates and NAs
  genes <- unique(genes[!is.na(genes)])

  cat("Loaded", length(genes), "unique gene symbols\n")
  cat("First 10 genes:", paste(head(genes, 10), collapse = ", "), "\n\n")

  return(genes)
}

#' Convert gene symbols to Entrez IDs
#'
#' @param genes Character vector of gene symbols
#' @param org_db Organism database
#' @return Data frame with gene conversions
convert_gene_ids <- function(genes, org_db) {
  cat("Converting gene symbols to Entrez IDs...\n")

  # Convert symbols to Entrez IDs
  gene_mapping <- bitr(genes,
                       fromType = "SYMBOL",
                       toType = "ENTREZID",
                       OrgDb = org_db,
                       drop = TRUE)

  cat("Successfully mapped", nrow(gene_mapping), "genes to Entrez IDs\n")

  # Report unmapped genes
  unmapped <- setdiff(genes, gene_mapping$SYMBOL)
  if (length(unmapped) > 0) {
    cat("Warning:", length(unmapped), "genes could not be mapped:\n")
    cat(paste(head(unmapped, 20), collapse = ", "), "\n")
    if (length(unmapped) > 20) {
      cat("... and", length(unmapped) - 20, "more\n")
    }

    # Save unmapped genes
    unmapped_file <- file.path(output_dir, "unmapped_genes.txt")
    writeLines(unmapped, unmapped_file)
    cat("Unmapped genes saved to:", unmapped_file, "\n")
  }

  cat("\n")
  return(gene_mapping)
}

#' Perform Gene Ontology enrichment analysis
#'
#' @param entrez_ids Character vector of Entrez IDs
#' @param org_db Organism database
#' @param output_dir Output directory
#' @return GO enrichment results
perform_go_enrichment <- function(entrez_ids, org_db, output_dir) {
  cat("Performing Gene Ontology enrichment analysis...\n")

  go_results <- list()

  # Perform enrichment for all three GO categories
  go_categories <- c("BP", "MF", "CC")
  go_names <- c("Biological Process", "Molecular Function", "Cellular Component")

  for (i in 1:length(go_categories)) {
    cat <- go_categories[i]
    name <- go_names[i]

    cat("  Analyzing", name, "...\n")

    result <- enrichGO(gene = entrez_ids,
                       OrgDb = org_db,
                       ont = cat,
                       pAdjustMethod = "BH",
                       pvalueCutoff = 0.01,
                       qvalueCutoff = 0.05,
                       readable = TRUE)

    if (!is.null(result) && nrow(result) > 0) {
      go_results[[cat]] <- result

      # Save results
      result_file <- file.path(output_dir, paste0("GO_", cat, "_enrichment.csv"))
      write.csv(as.data.frame(result), result_file, row.names = FALSE)
      cat("    Results saved to:", result_file, "\n")
      cat("    Found", nrow(result), "enriched terms\n")
    } else {
      cat("    No significant enrichment found\n")
    }
  }

  cat("\n")
  return(go_results)
}

#' Perform KEGG pathway enrichment analysis
#'
#' @param entrez_ids Character vector of Entrez IDs
#' @param kegg_org KEGG organism code
#' @param output_dir Output directory
#' @return KEGG enrichment results
perform_kegg_enrichment <- function(entrez_ids, kegg_org, output_dir) {
  cat("Performing KEGG pathway enrichment analysis...\n")

  kegg_result <- enrichKEGG(gene = entrez_ids,
                            organism = kegg_org,
                            pAdjustMethod = "BH",
                            pvalueCutoff = 0.05,
                            qvalueCutoff = 0.1)

  if (!is.null(kegg_result) && nrow(kegg_result) > 0) {
    # Convert gene IDs to symbols for readability
    kegg_result <- setReadable(kegg_result,
                               OrgDb = get(paste0("org.", stringr::str_to_title(kegg_org), ".eg.db")),
                               keyType = "ENTREZID")

    # Save results
    result_file <- file.path(output_dir, "KEGG_pathway_enrichment.csv")
    write.csv(as.data.frame(kegg_result), result_file, row.names = FALSE)

    cat("KEGG results saved to:", result_file, "\n")
    cat("Found", nrow(kegg_result), "enriched pathways\n\n")

    return(kegg_result)
  } else {
    cat("No significant KEGG pathways found\n\n")
    return(NULL)
  }
}

#' Generate visualization plots
#'
#' @param go_results GO enrichment results
#' @param kegg_result KEGG enrichment results
#' @param output_dir Output directory
generate_plots <- function(go_results, kegg_result, output_dir) {
  cat("Generating visualization plots...\n")

  # Create plots directory
  plots_dir <- file.path(output_dir, "plots")
  dir.create(plots_dir, showWarnings = FALSE)

  # GO enrichment plots
  for (ont in names(go_results)) {
    result <- go_results[[ont]]

    if (nrow(result) > 0) {
      cat("  Generating plots for GO", ont, "...\n")

      # Dot plot
      p1 <- dotplot(result, showCategory = 20) +
        ggtitle(paste("GO", ont, "Enrichment - Dot Plot"))

      # Bar plot
      p2 <- barplot(result, showCategory = 20) +
        ggtitle(paste("GO", ont, "Enrichment - Bar Plot"))

      # Gene-Concept Network (if not too many terms)
      if (nrow(result) <= 10) {
        p3 <- cnetplot(result, categorySize = "pvalue", foldChange = NULL) +
          ggtitle(paste("GO", ont, "- Gene-Concept Network"))
      }

      # Save plots
      ggsave(file.path(plots_dir, paste0("GO_", ont, "_dotplot.pdf")), p1,
             width = 12, height = 8)
      ggsave(file.path(plots_dir, paste0("GO_", ont, "_barplot.pdf")), p2,
             width = 12, height = 8)

      if (exists("p3")) {
        ggsave(file.path(plots_dir, paste0("GO_", ont, "_network.pdf")), p3,
               width = 14, height = 10)
        rm(p3)
      }
    }
  }

  # KEGG enrichment plots
  if (!is.null(kegg_result) && nrow(kegg_result) > 0) {
    cat("  Generating KEGG plots...\n")

    # Dot plot
    p1 <- dotplot(kegg_result, showCategory = 20) +
      ggtitle("KEGG Pathway Enrichment - Dot Plot")

    # Bar plot
    p2 <- barplot(kegg_result, showCategory = 20) +
      ggtitle("KEGG Pathway Enrichment - Bar Plot")

    # Gene-Concept Network
    if (nrow(kegg_result) <= 10) {
      p3 <- cnetplot(kegg_result, categorySize = "pvalue") +
        ggtitle("KEGG Pathways - Gene-Concept Network")
    }

    # Enrichment map
    if (nrow(kegg_result) >= 2) {
      kegg_result_sim <- pairwise_termsim(kegg_result)
      p4 <- emapplot(kegg_result_sim) +
        ggtitle("KEGG Pathways - Enrichment Map")
    }

    # Save plots
    ggsave(file.path(plots_dir, "KEGG_dotplot.pdf"), p1,
           width = 12, height = 8)
    ggsave(file.path(plots_dir, "KEGG_barplot.pdf"), p2,
           width = 12, height = 8)

    if (exists("p3")) {
      ggsave(file.path(plots_dir, "KEGG_network.pdf"), p3,
             width = 14, height = 10)
    }

    if (exists("p4")) {
      ggsave(file.path(plots_dir, "KEGG_enrichment_map.pdf"), p4,
             width = 12, height = 10)
    }
  }

  cat("Plots saved to:", plots_dir, "\n\n")
}

#' Create summary report
#'
#' @param go_results GO enrichment results
#' @param kegg_result KEGG enrichment results
#' @param gene_mapping Gene ID mapping
#' @param output_dir Output directory
create_summary <- function(go_results, kegg_result, gene_mapping, output_dir) {
  cat("Creating summary report...\n")

  summary_file <- file.path(output_dir, "enrichment_summary.txt")

  sink(summary_file)

  cat("=== Functional Enrichment Analysis Summary ===\n\n")
  cat("Analysis Date:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
  cat("Total input genes:", nrow(gene_mapping), "\n\n")

  # GO results summary
  cat("Gene Ontology (GO) Enrichment Results:\n")
  cat("-------------------------------------\n")
  for (ont in c("BP", "MF", "CC")) {
    ont_name <- switch(ont,
                       "BP" = "Biological Process",
                       "MF" = "Molecular Function",
                       "CC" = "Cellular Component")

    if (ont %in% names(go_results)) {
      result <- go_results[[ont]]
      cat(sprintf("%-20s: %d enriched terms\n", ont_name, nrow(result)))

      if (nrow(result) > 0) {
        cat("  Top 5 terms:\n")
        top_terms <- head(result@result, 5)
        for (i in 1:nrow(top_terms)) {
          cat(sprintf("    %s (p=%.3e)\n",
                      top_terms$Description[i],
                      top_terms$pvalue[i]))
        }
      }
    } else {
      cat(sprintf("%-20s: No significant enrichment\n", ont_name))
    }
    cat("\n")
  }

  # KEGG results summary
  cat("KEGG Pathway Enrichment Results:\n")
  cat("-------------------------------\n")
  if (!is.null(kegg_result) && nrow(kegg_result) > 0) {
    cat("Enriched pathways:", nrow(kegg_result), "\n")
    cat("Top 10 pathways:\n")
    top_pathways <- head(kegg_result@result, 10)
    for (i in 1:nrow(top_pathways)) {
      cat(sprintf("  %s (p=%.3e)\n",
                  top_pathways$Description[i],
                  top_pathways$pvalue[i]))
    }
  } else {
    cat("No significant KEGG pathways found\n")
  }

  sink()

  cat("Summary report saved to:", summary_file, "\n\n")
}

#' Main analysis function
main <- function() {
  tryCatch({
    # Set up organism-specific databases
    org_info <- setup_organism(organism)

    # Load gene list
    genes <- load_gene_list(gene_file)

    # Convert gene symbols to Entrez IDs
    gene_mapping <- convert_gene_ids(genes, org_info$OrgDb)

    if (nrow(gene_mapping) == 0) {
      stop("No genes could be mapped to Entrez IDs")
    }

    entrez_ids <- gene_mapping$ENTREZID

    # Perform GO enrichment
    go_results <- perform_go_enrichment(entrez_ids, org_info$OrgDb, output_dir)

    # Perform KEGG enrichment
    kegg_result <- perform_kegg_enrichment(entrez_ids, org_info$kegg_org, output_dir)

    # Generate plots
    generate_plots(go_results, kegg_result, output_dir)

    # Create summary
    create_summary(go_results, kegg_result, gene_mapping, output_dir)

    # Save R objects
    save(go_results, kegg_result, gene_mapping,
         file = file.path(output_dir, "enrichment_results.RData"))

    cat("=== Enrichment analysis completed successfully! ===\n")

  }, error = function(e) {
    cat("ERROR:", e$message, "\n")
    traceback()
    quit(status = 1)
  })
}

# Run main analysis
main()

# Close log file
sink()