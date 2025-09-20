# Usage Guide

This guide provides comprehensive instructions for using the ChIP-seq Analysis Pipeline with both the Bash script and Snakemake workflow implementations.

## Quick Start

### Bash Script (Simple Approach)

For a quick analysis of a single ChIP-seq sample:

```bash
# Activate the environment
conda activate chipseq-pipeline

# Run the pipeline
./scripts/chipseq_pipeline.sh \
  -t data/CTCF_chip.fastq.gz \
  -c data/CTCF_input.fastq.gz \
  -i /path/to/genome/hg38 \
  -a resources/adapters/TruSeq3-SE.fa \
  -o results/CTCF_analysis \
  -n 8
```

### Snakemake Workflow (Production Approach)

For scalable, reproducible analysis:

```bash
# Configure your analysis
cp config/config.yaml my_config.yaml
cp config/samples.tsv my_samples.tsv

# Edit configuration files (see Configuration section below)

# Run the workflow
snakemake --use-conda --cores 8
```

## Detailed Usage Instructions

### Option 1: Bash Script Implementation

The Bash script provides a straightforward, step-by-step approach to ChIP-seq analysis.

#### Command-Line Arguments

```bash
./scripts/chipseq_pipeline.sh [OPTIONS]

Required Arguments:
  -t <file>    ChIP sample FASTQ file (gzipped)
  -c <file>    Control/Input sample FASTQ file (gzipped)
  -i <string>  Bowtie2 genome index basename
  -a <file>    Adapter sequences FASTA file
  -o <dir>     Output directory

Optional Arguments:
  -p <string>  Peak type: 'narrow' or 'broad' (default: narrow)
  -g <string>  Genome size for MACS3: hs, mm, ce, dm (default: hs)
  -n <int>     Number of threads (default: 4)
  -h           Show help message
  -v           Show version
```

#### Examples

**Transcription Factor ChIP-seq (narrow peaks):**
```bash
./scripts/chipseq_pipeline.sh \
  -t data/CTCF_chip.fastq.gz \
  -c data/CTCF_input.fastq.gz \
  -i /path/to/genomes/hg38/hg38 \
  -a resources/adapters/TruSeq3-SE.fa \
  -o results/CTCF \
  -p narrow \
  -g hs \
  -n 8
```

**Histone Modification ChIP-seq (broad peaks):**
```bash
./scripts/chipseq_pipeline.sh \
  -t data/H3K27ac_chip.fastq.gz \
  -c data/H3K27ac_input.fastq.gz \
  -i /path/to/genomes/hg38/hg38 \
  -a resources/adapters/TruSeq3-SE.fa \
  -o results/H3K27ac \
  -p broad \
  -g hs \
  -n 8
```

#### Output Structure (Bash Script)

```
results/
├── 01_fastqc_raw/              # Raw read QC reports
├── 02_trimmed_reads/           # Trimmed FASTQ files
├── 03_alignment/               # SAM alignment files
├── 04_processed_bam/           # Filtered BAM files
├── 05_peak_calling/            # MACS3 peak files
├── 06_bigwig_tracks/           # Visualization tracks
├── 07_downstream_analysis/     # Peak annotation and motifs
└── pipeline_YYYYMMDD_HHMMSS.log # Main log file
```

### Option 2: Snakemake Workflow Implementation

The Snakemake workflow provides automated dependency management, parallelization, and reproducibility.

#### Configuration

Before running the workflow, you need to configure two main files:

##### 1. config/config.yaml

This file contains all analysis parameters:

```yaml
# Example configuration
resources:
  genome_index: "/path/to/genomes/hg38/hg38"
  adapter_file: "resources/adapters/TruSeq3-SE.fa"
  genome_fasta: "/path/to/genomes/hg38/hg38.fa"

params:
  threads: 8
  genome_size: "hs"
  mapq_cutoff: 30

macs3:
  q_value_narrow: 0.01
  broad_cutoff: 0.1

deeptools:
  bin_size: 10
  normalization: "BPM"
```

##### 2. config/samples.tsv

This file defines your samples and their metadata:

```tsv
sample	condition	replicate	fastq_path	control_sample	peak_type
CTCF_Treated_Rep1	Treated	1	data/CTCF_Treated_Rep1.fastq.gz	Input_Treated_Rep1	narrow
CTCF_Treated_Rep2	Treated	2	data/CTCF_Treated_Rep2.fastq.gz	Input_Treated_Rep2	narrow
Input_Treated_Rep1	Treated	1	data/Input_Treated_Rep1.fastq.gz		narrow
Input_Treated_Rep2	Treated	2	data/Input_Treated_Rep2.fastq.gz		narrow
H3K27ac_KO_Rep1	KO	1	data/H3K27ac_KO_Rep1.fastq.gz	Input_KO_Rep1	broad
Input_KO_Rep1	KO	1	data/Input_KO_Rep1.fastq.gz		broad
```

#### Running the Workflow

##### Basic Execution

```bash
# Dry run (check workflow without execution)
snakemake --use-conda --dry-run

# Run on local machine with 8 cores
snakemake --use-conda --cores 8

# Run specific rules only
snakemake --use-conda --cores 4 results/05_peak_calling/CTCF_Treated_Rep1/CTCF_Treated_Rep1_peaks.narrowPeak
```

##### Advanced Execution Options

```bash
# Keep going if some jobs fail
snakemake --use-conda --cores 8 --keep-going

# Rerun if input files are newer
snakemake --use-conda --cores 8 --forcerun

# Generate execution report
snakemake --use-conda --cores 8 --report results/workflow_report.html

# Run with custom config
snakemake --use-conda --cores 8 --configfile my_config.yaml
```

##### Cluster Execution

For HPC clusters, you can submit jobs automatically:

```bash
# SLURM cluster
snakemake --use-conda \
  --cluster "sbatch -p general -n {threads} --mem={resources.mem_mb}" \
  --jobs 50

# PBS/Torque cluster
snakemake --use-conda \
  --cluster "qsub -l nodes=1:ppn={threads},mem={resources.mem_mb}mb" \
  --jobs 50

# With cluster config file
snakemake --use-conda \
  --cluster-config config/cluster.yaml \
  --cluster "sbatch -p {cluster.partition} -n {cluster.threads}" \
  --jobs 100
```

#### Output Structure (Snakemake)

```
results/
├── 01_fastqc_raw/              # Raw read QC
├── 01_fastqc_trimmed/          # Trimmed read QC
├── 02_trimmed_reads/           # Trimmed FASTQ files
├── 03_alignment/               # SAM files
├── 04_processed_bam/           # Filtered BAM files
├── 05_peak_calling/            # Peak calling results
│   └── {sample}/
│       ├── {sample}_peaks.narrowPeak
│       ├── {sample}_peaks.broadPeak
│       └── {sample}_summits.bed
├── 06_bigwig_tracks/           # BigWig files
├── 07_downstream_analysis/     # Annotation results
├── multiqc_report.html         # Aggregate QC report
└── logs/                       # Individual job logs
```

## Downstream Analysis

### Differential Binding Analysis

After running the main pipeline, you can perform differential binding analysis:

```bash
# Prepare DiffBind sample sheet
cp downstream/diffbind_samplesheet_template.csv my_diffbind_samples.csv
# Edit the file to match your sample paths

# Run differential analysis
Rscript downstream/run_diffbind.R my_diffbind_samples.csv diffbind_results/
```

### Functional Enrichment Analysis

Perform GO and KEGG pathway enrichment:

```bash
# Extract gene lists from annotation files
# (This step depends on your specific annotation format)

# Run enrichment analysis
Rscript downstream/run_enrichment.R target_genes.txt human enrichment_results/
```

## Quality Control and Interpretation

### Key Quality Metrics

1. **FastQC Reports**: Check for adapter contamination, quality scores
2. **Alignment Rate**: Should be >80% for good samples
3. **Peak Number**: Typical ranges:
   - TF ChIP-seq: 10,000-100,000 peaks
   - Histone marks: 20,000-200,000 peaks
4. **FRiP Score**: Fraction of Reads in Peaks (>1% good, >5% excellent)

### MultiQC Report

The Snakemake workflow generates a comprehensive MultiQC report:

```bash
# Open the report
firefox results/multiqc_report.html
```

### Manual Quality Checks

```bash
# Check alignment statistics
samtools flagstat results/04_processed_bam/sample.filtered.bam

# Count peaks
wc -l results/05_peak_calling/sample/sample_peaks.narrowPeak

# Check peak summit distribution
cut -f5 results/05_peak_calling/sample/sample_summits.bed | sort -n | uniq -c
```

## Advanced Usage

### Customizing Parameters

#### Tool-Specific Parameters

You can modify tool parameters in `config/config.yaml`:

```yaml
trimmomatic:
  leading_quality: 5      # More stringent quality trimming
  trailing_quality: 5
  min_len: 50            # Longer minimum read length

macs3:
  q_value_narrow: 0.001  # More stringent peak calling
  extra_params: "--call-summits --broad-cutoff 0.05"

deeptools:
  bin_size: 5            # Higher resolution BigWig files
  normalization: "RPGC"  # Different normalization method
```

#### Adding Custom Rules

You can extend the Snakemake workflow with custom rules:

```python
# Add to workflow/rules/custom.smk
rule custom_analysis:
    input:
        "results/05_peak_calling/{sample}/{sample}_peaks.narrowPeak"
    output:
        "results/custom_analysis/{sample}_custom.txt"
    shell:
        "custom_script.py {input} > {output}"
```

### Working with Different Organisms

#### Mouse (mm10)

```yaml
# config/config.yaml
resources:
  genome_index: "/path/to/genomes/mm10/mm10"

params:
  genome_size: "mm"
```

```R
# For downstream analysis
Rscript downstream/run_enrichment.R genes.txt mouse enrichment_results/
```

#### Other Organisms

The pipeline supports any organism with:
1. Bowtie2 genome index
2. HOMER genome package
3. Appropriate annotation databases for enrichment analysis

### Paired-End Data

To adapt for paired-end data, modify the workflow:

1. Update sample sheet to include both R1 and R2 files
2. Modify Trimmomatic and Bowtie2 rules
3. Adjust MACS3 parameters for paired-end mode

### Spike-in Normalization

For spike-in controls:

```yaml
# config/config.yaml
experimental:
  spike_in: true
  spike_in_genome: "dm6"

deeptools:
  normalization: "None"  # Use raw counts for spike-in normalization
```

## Troubleshooting

### Common Issues

#### 1. Workflow Fails to Start

```bash
# Check Snakemake syntax
snakemake --lint

# Validate configuration
snakemake --use-conda --dry-run
```

#### 2. Job Failures

```bash
# Check specific job logs
less logs/macs3/sample.log

# Rerun failed jobs
snakemake --use-conda --cores 8 --rerun-incomplete
```

#### 3. Memory Issues

```bash
# Limit memory usage
snakemake --use-conda --cores 4 --resources mem_mb=8000

# Or modify config/config.yaml
params:
  threads: 4  # Use fewer threads
```

#### 4. File Path Issues

- Use absolute paths for input files
- Check file permissions and existence
- Ensure proper file formats (gzipped FASTQ, etc.)

### Performance Optimization

#### For Large Datasets

1. **Use more threads**: Increase `threads` in config
2. **Parallelize samples**: Use `--jobs` parameter
3. **Use fast storage**: Set `TMPDIR` to SSD storage
4. **Optimize memory**: Adjust memory parameters per tool

#### For Small Datasets

1. **Reduce thread count**: Prevent over-threading
2. **Use single jobs**: `--cores 1` for very small data
3. **Skip expensive steps**: Comment out motif discovery for testing

This completes the usage guide. The pipeline is now ready for production analysis!