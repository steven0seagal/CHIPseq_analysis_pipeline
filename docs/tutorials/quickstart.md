# Quick Start Tutorial

This tutorial will guide you through your first ChIP-seq analysis using the pipeline. We'll analyze a small test dataset to demonstrate the complete workflow.

## Prerequisites

Before starting, ensure you have:

1. **Pipeline installed** - Follow the [Installation Guide](../installation.md)
2. **Test data** - Small FASTQ files for testing
3. **Reference genome** - Pre-built Bowtie2 index
4. **Basic understanding** - Familiarity with command line and ChIP-seq concepts

## Tutorial Overview

We'll perform a complete ChIP-seq analysis:

1. **Setup** - Prepare environment and data
2. **Quality Control** - Assess raw read quality
3. **Alignment** - Map reads to reference genome
4. **Peak Calling** - Identify enriched regions
5. **Visualization** - Create genome browser tracks
6. **Annotation** - Annotate peaks and find motifs
7. **Results Interpretation** - Understand your findings

## Step 1: Environment Setup

### Activate the Pipeline Environment

```bash
# Navigate to pipeline directory
cd /path/to/CHIPseq_analysis_pipeline

# Activate conda environment
conda activate chipseq-pipeline

# Verify installation
which fastqc
which bowtie2
which samtools
```

### Prepare Test Data

For this tutorial, we'll use simulated ChIP-seq data. If you don't have test data:

```bash
# Create test data directory
mkdir -p test_data

# Download sample FASTQ files (replace with your actual data)
# wget https://example.com/test_chip.fastq.gz -O test_data/CTCF_chip.fastq.gz
# wget https://example.com/test_input.fastq.gz -O test_data/CTCF_input.fastq.gz
```

## Step 2: Configure Analysis Parameters

### Option A: Bash Script Configuration

For the Bash script approach, we'll use command-line arguments:

```bash
# Define your parameters
CHIP_FASTQ="test_data/CTCF_chip.fastq.gz"
INPUT_FASTQ="test_data/CTCF_input.fastq.gz"
GENOME_INDEX="/path/to/genomes/hg38/hg38"
ADAPTER_FILE="resources/adapters/TruSeq3-SE.fa"
OUTPUT_DIR="results/tutorial_analysis"
THREADS=4
```

### Option B: Snakemake Configuration

For the Snakemake workflow, edit the configuration files:

```bash
# Copy configuration templates
cp config/config.yaml tutorial_config.yaml
cp config/samples.tsv tutorial_samples.tsv
```

Edit `tutorial_config.yaml`:

```yaml
resources:
  genome_index: "/path/to/genomes/hg38/hg38"
  adapter_file: "resources/adapters/TruSeq3-SE.fa"
  genome_fasta: "/path/to/genomes/hg38/hg38.fa"

params:
  threads: 4
  genome_size: "hs"
  mapq_cutoff: 30

macs3:
  q_value_narrow: 0.01
```

Edit `tutorial_samples.tsv`:

```tsv
sample	condition	replicate	fastq_path	control_sample	peak_type
CTCF_test	Tutorial	1	test_data/CTCF_chip.fastq.gz	CTCF_input_test	narrow
CTCF_input_test	Tutorial	1	test_data/CTCF_input.fastq.gz		narrow
```

## Step 3: Run Quality Control

### Check Raw Read Quality

```bash
# Run FastQC on raw reads
fastqc test_data/CTCF_chip.fastq.gz test_data/CTCF_input.fastq.gz -o qc_raw/

# View FastQC reports
firefox qc_raw/CTCF_chip_fastqc.html
```

**What to look for:**
- Per-base sequence quality (should be >30 for most bases)
- Adapter contamination (should be minimal)
- Sequence length distribution
- GC content distribution

## Step 4: Run the Analysis

### Method 1: Bash Script (Simple)

```bash
# Run the complete pipeline
./scripts/chipseq_pipeline.sh \
  -t $CHIP_FASTQ \
  -c $INPUT_FASTQ \
  -i $GENOME_INDEX \
  -a $ADAPTER_FILE \
  -o $OUTPUT_DIR \
  -n $THREADS
```

### Method 2: Snakemake Workflow (Scalable)

```bash
# Dry run first (check for issues)
snakemake --use-conda --dry-run --configfile tutorial_config.yaml

# Run the analysis
snakemake --use-conda --cores $THREADS --configfile tutorial_config.yaml
```

## Step 5: Monitor Progress

### Bash Script Monitoring

```bash
# Check log file
tail -f results/tutorial_analysis/pipeline_*.log

# Monitor disk usage
du -sh results/tutorial_analysis/
```

### Snakemake Monitoring

```bash
# Check workflow status
snakemake --use-conda --status

# View job progress
watch snakemake --use-conda --dry-run --quiet
```

## Step 6: Examine Results

### Output Structure

After completion, your results directory should contain:

```
results/tutorial_analysis/
├── 01_fastqc_raw/              # Raw read QC reports
├── 02_trimmed_reads/           # Quality-trimmed reads
├── 03_alignment/               # Alignment files (SAM)
├── 04_processed_bam/           # Filtered BAM files
├── 05_peak_calling/            # Peak calling results
├── 06_bigwig_tracks/           # Genome browser tracks
├── 07_downstream_analysis/     # Peak annotation and motifs
└── pipeline_*.log              # Analysis log
```

### Key Result Files

1. **Alignment Statistics**
   ```bash
   # Check alignment rate
   samtools flagstat results/tutorial_analysis/04_processed_bam/CTCF_test.filtered.bam
   ```

2. **Peak Calling Results**
   ```bash
   # Count peaks
   wc -l results/tutorial_analysis/05_peak_calling/CTCF_test/CTCF_test_peaks.narrowPeak

   # View top peaks
   head -10 results/tutorial_analysis/05_peak_calling/CTCF_test/CTCF_test_peaks.narrowPeak
   ```

3. **Quality Metrics**
   ```bash
   # Check MultiQC report (if using Snakemake)
   firefox results/tutorial_analysis/multiqc_report.html
   ```

## Step 7: Visualize Results

### Genome Browser Tracks

Upload the BigWig files to a genome browser:

1. **UCSC Genome Browser**: Go to https://genome.ucsc.edu/
2. **IGV**: Use Integrative Genomics Viewer
3. **JBrowse**: Web-based genome browser

```bash
# BigWig files location
ls results/tutorial_analysis/06_bigwig_tracks/
```

### Peak Annotation

```bash
# View annotated peaks
head -20 results/tutorial_analysis/07_downstream_analysis/CTCF_test/CTCF_test.annotated.txt

# Check motif discovery results
ls results/tutorial_analysis/07_downstream_analysis/CTCF_test/homer_motifs/
```

## Step 8: Quality Assessment

### Expected Results for Good Data

- **Alignment Rate**: >80% for ChIP-seq
- **Peak Count**: 10,000-100,000 for transcription factors
- **FRiP Score**: >1% (fraction of reads in peaks)
- **Peak Width**: ~200-500bp for narrow peaks
- **Motif Enrichment**: Strong enrichment for expected motifs

### Troubleshooting Common Issues

1. **Low Alignment Rate**
   - Check genome index path
   - Verify FASTQ format
   - Consider different genome build

2. **Few Peaks Called**
   - Check input control quality
   - Adjust MACS3 parameters
   - Verify sample is ChIP-enriched

3. **Memory Issues**
   - Reduce thread count
   - Process samples individually
   - Use smaller bin sizes for BigWig

## Step 9: Downstream Analysis

### Differential Binding (if multiple conditions)

```bash
# Prepare sample sheet for DiffBind
cp downstream/diffbind_samplesheet_template.csv tutorial_diffbind.csv
# Edit the CSV file with your sample information

# Run differential analysis
Rscript downstream/run_diffbind.R tutorial_diffbind.csv diffbind_results/
```

### Functional Enrichment

```bash
# Extract genes near peaks
# (This requires additional processing based on your annotation)

# Run enrichment analysis
Rscript downstream/run_enrichment.R target_genes.txt human enrichment_results/
```

## Step 10: Clean Up

```bash
# Archive results
tar -czf tutorial_results.tar.gz results/tutorial_analysis/

# Clean intermediate files (optional)
# rm -rf results/tutorial_analysis/03_alignment/
# rm -rf results/tutorial_analysis/02_trimmed_reads/
```

## Next Steps

Congratulations! You've completed your first ChIP-seq analysis. Here are some next steps:

1. **Scale Up**: Analyze your real experimental data
2. **Customize**: Modify parameters for your specific needs
3. **Automate**: Set up batch processing for multiple samples
4. **Integrate**: Combine with other omics data
5. **Publish**: Use results in your research publications

## Additional Resources

- [Full Usage Guide](../usage.md)
- [Installation Guide](../installation.md)
- [Configuration Reference](../../config/config.yaml)
- [GitHub Issues](https://github.com/username/CHIPseq_analysis_pipeline/issues)
- [ChIP-seq Best Practices](https://www.encodeproject.org/chip-seq/)

## Getting Help

If you encounter issues:

1. Check the [Troubleshooting Guide](../usage.md#troubleshooting)
2. Search [GitHub Issues](https://github.com/username/CHIPseq_analysis_pipeline/issues)
3. Create a new issue with your error logs and system information
4. Ask questions in [GitHub Discussions](https://github.com/username/CHIPseq_analysis_pipeline/discussions)

Happy analyzing!