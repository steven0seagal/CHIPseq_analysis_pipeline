#!/usr/bin/env bash

# #############################################################################
#
# A Comprehensive Bash Pipeline for ChIP-seq Data Analysis
#
# Author: ChIP-seq Pipeline Team
# Version: 1.0.0
#
# Description:
# This script performs a complete ChIP-seq analysis workflow, from raw
# FASTQ files to peak annotation and motif discovery. It is designed to be
# robust, with strict error handling, dependency checking, and detailed logging.
#
# #############################################################################

# ---
# Strict Mode and Error Handling
# ---
# set -e: Exit immediately if a command exits with a non-zero status.
# set -u: Treat unset variables as an error when substituting.
# set -o pipefail: The return value of a pipeline is the status of the last
#                  command to exit with a non-zero status, or zero if no
#                  command exited with a non-zero status.
set -eou pipefail

# ---
# Global Variables and Default Parameters
# ---
SCRIPT_NAME=$(basename "$0")
SCRIPT_VERSION="1.0.0"
THREADS=4
PEAK_TYPE="narrow" # Default peak type: 'narrow' or 'broad'
GENOME_SIZE="hs"   # Default effective genome size for MACS3 (hs for human)
MAPQ_CUTOFF=30     # Mapping quality cutoff for filtering

# ---
# Helper Functions
# ---

# Logging function with timestamp
log() {
    echo >&2 -e "[$(date +'%Y-%m-%d %H:%M:%S')] $1"
}

# Usage function to display help
usage() {
    cat <<EOF
Usage: ${SCRIPT_NAME} -t <chip.fastq.gz> -c <control.fastq.gz> -i <genome_index> -a <adapter.fa> -o <output_dir>

A comprehensive Bash script for ChIP-seq analysis.

Required Arguments:
  -t  <file>    Path to the ChIP sample FASTQ file (gzipped).
  -c  <file>    Path to the Control/Input sample FASTQ file (gzipped).
  -i  <string>  Basename of the Bowtie2 genome index.
  -a  <file>    Path to the adapter sequences FASTA file for Trimmomatic.
  -o  <dir>     Path to the output directory.

Optional Arguments:
  -p  <string>  Peak type to call with MACS3. Options: 'narrow' or 'broad'. (Default: ${PEAK_TYPE})
  -g  <string>  Effective genome size for MACS3 (e.g., hs, mm, ce, dm). (Default: ${GENOME_SIZE})
  -n  <int>     Number of threads to use for multi-threaded tools. (Default: ${THREADS})
  -h            Display this help message and exit.
  -v            Display script version and exit.

Examples:
  # Narrow peak analysis (transcription factors)
  ${SCRIPT_NAME} -t CTCF_chip.fastq.gz -c CTCF_input.fastq.gz -i /path/to/hg38/hg38 -a adapters.fa -o results/CTCF -p narrow -n 8

  # Broad peak analysis (histone modifications)
  ${SCRIPT_NAME} -t H3K27ac_chip.fastq.gz -c H3K27ac_input.fastq.gz -i /path/to/hg38/hg38 -a adapters.fa -o results/H3K27ac -p broad -n 8

EOF
    exit 1
}

# Version function
version() {
    echo "${SCRIPT_NAME} version ${SCRIPT_VERSION}"
    exit 0
}

# Dependency checking function
check_dependencies() {
    log "Checking for required software dependencies..."
    local dependencies=("fastqc" "trimmomatic" "bowtie2" "samtools" "macs3" "bamCoverage" "annotatePeaks.pl" "findMotifsGenome.pl")
    local missing_deps=0
    for cmd in "${dependencies[@]}"; do
        if ! command -v "${cmd}" &> /dev/null; then
            log "ERROR: Required command '${cmd}' not found in PATH."
            missing_deps=$((missing_deps + 1))
        else
            log "✓ Found ${cmd}"
        fi
    done

    if [ "${missing_deps}" -gt 0 ]; then
        log "ERROR: Please install the missing dependencies and ensure they are in your system's PATH."
        log "You can install them using conda: conda install -c bioconda fastqc trimmomatic bowtie2 samtools macs3 deeptools homer"
        exit 1
    fi
    log "All dependencies found."
}

# ---
# Main Analysis Functions
# ---

# Step 1: Raw Read Quality Control with FastQC
run_fastqc() {
    local fastq_files=("$@")
    local qc_dir="${OUTPUT_DIR}/01_fastqc_raw"
    mkdir -p "${qc_dir}"
    log "STEP 1: Running FastQC on raw FASTQ files..."
    fastqc -o "${qc_dir}" -t "${THREADS}" "${fastq_files[@]}"
    log "FastQC analysis complete. Reports are in ${qc_dir}"
}

# Step 2: Adapter and Quality Trimming with Trimmomatic
run_trimming() {
    local input_fastq="$1"
    local sample_id="$2"
    local trimmed_dir="${OUTPUT_DIR}/02_trimmed_reads"
    local output_fastq="${trimmed_dir}/${sample_id}.trimmed.fastq.gz"
    mkdir -p "${trimmed_dir}"
    log "STEP 2: Trimming ${sample_id} with Trimmomatic..."
    trimmomatic SE -threads "${THREADS}" -phred33 \
        "${input_fastq}" \
        "${output_fastq}" \
        ILLUMINACLIP:"${ADAPTER_FILE}":2:30:10 \
        LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36
    log "Trimming for ${sample_id} complete. Output: ${output_fastq}"
    echo "${output_fastq}"
}

# Step 3: Alignment with Bowtie2
run_alignment() {
    local trimmed_fastq="$1"
    local sample_id="$2"
    local alignment_dir="${OUTPUT_DIR}/03_alignment"
    local output_sam="${alignment_dir}/${sample_id}.sam"
    mkdir -p "${alignment_dir}"
    log "STEP 3: Aligning ${sample_id} with Bowtie2..."
    bowtie2 -p "${THREADS}" -x "${GENOME_INDEX}" -U "${trimmed_fastq}" -S "${output_sam}"
    log "Alignment for ${sample_id} complete. Output: ${output_sam}"
    echo "${output_sam}"
}

# Step 4: Post-Alignment Processing with SAMtools
process_bam() {
    local input_sam="$1"
    local sample_id="$2"
    local processing_dir="${OUTPUT_DIR}/04_processed_bam"
    local sorted_bam="${processing_dir}/${sample_id}.sorted.bam"
    local filtered_bam="${processing_dir}/${sample_id}.filtered.bam"
    mkdir -p "${processing_dir}"
    log "STEP 4: Processing alignment for ${sample_id} with SAMtools..."

    # Convert SAM to BAM, sort, and index
    log "  - Converting SAM to BAM and sorting..."
    samtools view -bS "${input_sam}" | samtools sort -@ "${THREADS}" -o "${sorted_bam}" -
    log "  - Indexing sorted BAM..."
    samtools index "${sorted_bam}"

    # Filter for uniquely mapped, high-quality reads
    # -F 1804: Exclude unmapped, mate unmapped, not primary alignment, read fails platform/vendor quality checks, read is PCR or optical duplicate
    log "  - Filtering for high-quality, unique alignments (MAPQ >= ${MAPQ_CUTOFF})..."
    samtools view -b -F 1804 -q "${MAPQ_CUTOFF}" "${sorted_bam}" > "${filtered_bam}"
    log "  - Indexing filtered BAM..."
    samtools index "${filtered_bam}"

    # Clean up intermediate SAM file
    rm "${input_sam}"
    log "Post-alignment processing for ${sample_id} complete. Final BAM: ${filtered_bam}"
    echo "${filtered_bam}"
}

# Step 5: Peak Calling with MACS3
run_peak_calling() {
    local chip_bam="$1"
    local control_bam="$2"
    local peak_dir="${OUTPUT_DIR}/05_peak_calling"
    local sample_name
    sample_name=$(basename "${chip_bam}" .filtered.bam)
    mkdir -p "${peak_dir}"
    log "STEP 5: Calling peaks for ${sample_name} with MACS3 (mode: ${PEAK_TYPE})..."

    if [[ "${PEAK_TYPE}" == "broad" ]]; then
        macs3 callpeak -t "${chip_bam}" -c "${control_bam}" \
            -g "${GENOME_SIZE}" -n "${sample_name}" -f BAMPE \
            --outdir "${peak_dir}" --broad --broad-cutoff 0.1
    else # Default to narrow
        macs3 callpeak -t "${chip_bam}" -c "${control_bam}" \
            -g "${GENOME_SIZE}" -n "${sample_name}" -f BAMPE \
            --outdir "${peak_dir}" -q 0.01
    fi
    log "Peak calling for ${sample_name} complete. Results are in ${peak_dir}"
    # Return path to the primary peaks file
    if [[ "${PEAK_TYPE}" == "broad" ]]; then
        echo "${peak_dir}/${sample_name}_peaks.broadPeak"
    else
        echo "${peak_dir}/${sample_name}_peaks.narrowPeak"
    fi
}

# Step 6: Generate BigWig Visualization Tracks with deepTools
generate_bigwig() {
    local filtered_bam="$1"
    local sample_id="$2"
    local bw_dir="${OUTPUT_DIR}/06_bigwig_tracks"
    local output_bw="${bw_dir}/${sample_id}.bw"
    mkdir -p "${bw_dir}"
    log "STEP 6: Generating BigWig track for ${sample_id} with deepTools..."
    bamCoverage -b "${filtered_bam}" -o "${output_bw}" \
        --normalizeUsing BPM --binSize 10 -p "${THREADS}"
    log "BigWig track generation for ${sample_id} complete. Output: ${output_bw}"
}

# Step 7: Peak Annotation and Motif Discovery with HOMER
run_downstream_analysis() {
    local peaks_file="$1"
    local sample_name
    sample_name=$(basename "${peaks_file}" "_peaks.${PEAK_TYPE}Peak")
    local downstream_dir="${OUTPUT_DIR}/07_downstream_analysis/${sample_name}"
    local annotation_file="${downstream_dir}/${sample_name}.peak_annotation.txt"
    local motif_dir="${downstream_dir}/motifs"
    mkdir -p "${downstream_dir}"
    log "STEP 7: Running downstream analysis for ${sample_name} with HOMER..."

    # Peak Annotation
    log "  - Annotating peaks..."
    # Note: Ensure the correct HOMER genome version is installed (e.g., hg38, mm10)
    annotatePeaks.pl "${peaks_file}" "${GENOME_SIZE}" > "${annotation_file}"
    log "  - Peak annotation complete. Output: ${annotation_file}"

    # Motif Discovery (only for narrow peaks)
    if [[ "${PEAK_TYPE}" == "narrow" ]]; then
        log "  - Performing de novo motif discovery..."
        findMotifsGenome.pl "${peaks_file}" "${GENOME_SIZE}" "${motif_dir}" -size 200
        log "  - Motif discovery complete. Results are in ${motif_dir}"
    else
        log "  - Skipping motif discovery for broad peaks."
    fi
}

# ---
# Main Script Logic
# ---

# Parse command-line options
while getopts "t:c:i:a:o:p:g:n:hv" opt; do
    case ${opt} in
        t) CHIP_FASTQ="${OPTARG}" ;;
        c) CONTROL_FASTQ="${OPTARG}" ;;
        i) GENOME_INDEX="${OPTARG}" ;;
        a) ADAPTER_FILE="${OPTARG}" ;;
        o) OUTPUT_DIR="${OPTARG}" ;;
        p) PEAK_TYPE="${OPTARG}" ;;
        g) GENOME_SIZE="${OPTARG}" ;;
        n) THREADS="${OPTARG}" ;;
        h) usage ;;
        v) version ;;
        \?) log "Invalid option: -${OPTARG}" >&2; usage ;;
        :) log "Option -${OPTARG} requires an argument." >&2; usage ;;
    esac
done

# Check for mandatory arguments
if [[ -z "${CHIP_FASTQ:-}" ]] || [[ -z "${CONTROL_FASTQ:-}" ]] || [[ -z "${GENOME_INDEX:-}" ]] || [[ -z "${ADAPTER_FILE:-}" ]] || [[ -z "${OUTPUT_DIR:-}" ]]; then
    log "ERROR: Missing one or more required arguments."
    usage
fi

# Validate peak type
if [[ "${PEAK_TYPE}" != "narrow" ]] && [[ "${PEAK_TYPE}" != "broad" ]]; then
    log "ERROR: Peak type must be 'narrow' or 'broad'."
    exit 1
fi

# Validate input files exist
for file in "${CHIP_FASTQ}" "${CONTROL_FASTQ}" "${ADAPTER_FILE}"; do
    if [[ ! -f "${file}" ]]; then
        log "ERROR: File not found: ${file}"
        exit 1
    fi
done

# Validate genome index files exist
if [[ ! -f "${GENOME_INDEX}.1.bt2" ]]; then
    log "ERROR: Bowtie2 index not found: ${GENOME_INDEX}"
    log "Please ensure the index files exist (${GENOME_INDEX}.*.bt2)"
    exit 1
fi

# Create output directory and start logging
mkdir -p "${OUTPUT_DIR}"
LOG_FILE="${OUTPUT_DIR}/pipeline_$(date +"%Y%m%d_%H%M%S").log"
exec &> >(tee -a "${LOG_FILE}")

# ---
# Pipeline Execution
# ---
main() {
    log "=== Starting ChIP-seq Analysis Pipeline ==="
    log "Version: ${SCRIPT_VERSION}"
    log "ChIP FASTQ: ${CHIP_FASTQ}"
    log "Control FASTQ: ${CONTROL_FASTQ}"
    log "Genome Index: ${GENOME_INDEX}"
    log "Adapter File: ${ADAPTER_FILE}"
    log "Output Directory: ${OUTPUT_DIR}"
    log "Threads: ${THREADS}"
    log "Peak Type: ${PEAK_TYPE}"
    log "Genome Size: ${GENOME_SIZE}"
    log "MAPQ Cutoff: ${MAPQ_CUTOFF}"
    log "============================================"

    # Check dependencies
    check_dependencies

    # Get sample IDs
    CHIP_ID=$(basename "${CHIP_FASTQ}" .fastq.gz)
    CONTROL_ID=$(basename "${CONTROL_FASTQ}" .fastq.gz)

    # Step 1: FastQC
    run_fastqc "${CHIP_FASTQ}" "${CONTROL_FASTQ}"

    # Step 2: Trimming
    trimmed_chip_fastq=$(run_trimming "${CHIP_FASTQ}" "${CHIP_ID}")
    trimmed_control_fastq=$(run_trimming "${CONTROL_FASTQ}" "${CONTROL_ID}")

    # Step 3: Alignment
    chip_sam=$(run_alignment "${trimmed_chip_fastq}" "${CHIP_ID}")
    control_sam=$(run_alignment "${trimmed_control_fastq}" "${CONTROL_ID}")

    # Step 4: BAM Processing
    chip_filtered_bam=$(process_bam "${chip_sam}" "${CHIP_ID}")
    control_filtered_bam=$(process_bam "${control_sam}" "${CONTROL_ID}")

    # Step 5: Peak Calling
    final_peaks_file=$(run_peak_calling "${chip_filtered_bam}" "${control_filtered_bam}")

    # Step 6: BigWig Generation
    generate_bigwig "${chip_filtered_bam}" "${CHIP_ID}"
    generate_bigwig "${control_filtered_bam}" "${CONTROL_ID}"

    # Step 7: Downstream Analysis
    run_downstream_analysis "${final_peaks_file}"

    log "=== ChIP-seq Analysis Pipeline Finished Successfully ==="
    log "Results are available in: ${OUTPUT_DIR}"
    log "Main log file: ${LOG_FILE}"
    log "Peak file: ${final_peaks_file}"
}

# Run the main function
main