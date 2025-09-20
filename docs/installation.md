# Installation Guide

This guide provides detailed instructions for installing the ChIP-seq Analysis Pipeline on different systems.

## Prerequisites

Before installing the pipeline, ensure you have the following prerequisites:

### System Requirements

- **Operating System**: Linux (Ubuntu 18.04+, CentOS 7+) or macOS (10.14+)
- **Memory**: Minimum 8 GB RAM (16 GB recommended for large datasets)
- **Storage**: At least 50 GB free space for analysis results
- **CPU**: Multi-core processor recommended (4+ cores)

### Required Software

1. **Conda or Miniconda** (version 4.8+)
   - Download from: https://docs.conda.io/en/latest/miniconda.html
   - Or use Mamba for faster package resolution: https://mamba.readthedocs.io/

2. **Git** (for cloning the repository)
   ```bash
   # On Ubuntu/Debian
   sudo apt-get install git

   # On CentOS/RHEL
   sudo yum install git

   # On macOS (with Homebrew)
   brew install git
   ```

## Installation Methods

### Method 1: Quick Installation (Recommended)

This is the fastest way to get started with the pipeline.

1. **Clone the repository**
   ```bash
   git clone https://github.com/username/CHIPseq_analysis_pipeline.git
   cd CHIPseq_analysis_pipeline
   ```

2. **Create and activate the conda environment**
   ```bash
   # Using conda
   conda env create -f environment.yml
   conda activate chipseq-pipeline

   # Or using mamba (faster)
   mamba env create -f environment.yml
   conda activate chipseq-pipeline
   ```

3. **Make scripts executable**
   ```bash
   chmod +x scripts/*.sh
   chmod +x downstream/*.R
   ```

4. **Test the installation**
   ```bash
   # Test Bash script syntax
   bash -n scripts/chipseq_pipeline.sh

   # Test Snakemake workflow
   snakemake --lint workflow/Snakefile

   # Run a quick test
   bash tests/integration/test_installation.sh
   ```

### Method 2: Manual Installation

If you prefer to install components manually or need custom configurations:

1. **Install base dependencies**
   ```bash
   # Create a new conda environment
   conda create -n chipseq-pipeline python=3.10
   conda activate chipseq-pipeline

   # Install Snakemake
   conda install -c conda-forge -c bioconda snakemake

   # Install core tools
   conda install -c bioconda fastqc trimmomatic bowtie2 samtools macs3 deeptools homer

   # Install R and Bioconductor packages
   conda install -c conda-forge -c bioconda r-base bioconductor-diffbind bioconductor-clusterprofiler
   ```

2. **Clone and configure the repository**
   ```bash
   git clone https://github.com/username/CHIPseq_analysis_pipeline.git
   cd CHIPseq_analysis_pipeline
   chmod +x scripts/*.sh downstream/*.R
   ```

### Method 3: Container Installation

#### Using Docker

1. **Install Docker**
   - Follow instructions at: https://docs.docker.com/get-docker/

2. **Pull the pre-built image**
   ```bash
   docker pull username/chipseq-pipeline:latest
   ```

3. **Or build the image locally**
   ```bash
   git clone https://github.com/username/CHIPseq_analysis_pipeline.git
   cd CHIPseq_analysis_pipeline
   docker build -t chipseq-pipeline .
   ```

4. **Run the container**
   ```bash
   docker run -it -v $(pwd):/data chipseq-pipeline bash
   ```

#### Using Singularity

1. **Install Singularity**
   - Follow instructions at: https://sylabs.io/guides/3.0/user-guide/installation.html

2. **Build the container**
   ```bash
   git clone https://github.com/username/CHIPseq_analysis_pipeline.git
   cd CHIPseq_analysis_pipeline
   singularity build chipseq-pipeline.sif containers/Singularity.def
   ```

3. **Run the container**
   ```bash
   singularity exec chipseq-pipeline.sif bash
   ```

### Method 4: Conda Package Installation

Once the package is published to Bioconda:

```bash
conda install -c bioconda chipseq-pipeline
```

## Setting Up Reference Data

The pipeline requires reference genome data. Here's how to set it up:

### 1. Download Reference Genome

```bash
# Create a directory for reference data
mkdir -p /path/to/reference/data
cd /path/to/reference/data

# Download human genome (hg38) - example
wget http://hgdownload.cse.ucsc.edu/goldenPath/hg38/bigZips/hg38.fa.gz
gunzip hg38.fa.gz
```

### 2. Build Bowtie2 Index

```bash
# Build Bowtie2 index
bowtie2-build hg38.fa hg38
```

### 3. Install HOMER Genome Packages

```bash
# Activate the pipeline environment
conda activate chipseq-pipeline

# Install human genome for HOMER
perl /path/to/homer/configureHomer.pl -install hg38

# Or for mouse
perl /path/to/homer/configureHomer.pl -install mm10
```

### 4. Update Configuration

Edit `config/config.yaml` to point to your reference data:

```yaml
resources:
  genome_index: "/path/to/reference/data/hg38"
  genome_fasta: "/path/to/reference/data/hg38.fa"
  adapter_file: "resources/adapters/TruSeq3-SE.fa"
```

## Verification

### Test Installation

1. **Check tool versions**
   ```bash
   conda activate chipseq-pipeline

   # Check core tools
   fastqc --version
   trimmomatic -version
   bowtie2 --version
   samtools --version
   macs3 --version

   # Check Snakemake
   snakemake --version

   # Check R packages
   Rscript -e "library(DiffBind); sessionInfo()"
   ```

2. **Run test pipeline**
   ```bash
   # Run integration test
   cd tests/integration
   bash test_full_pipeline.sh
   ```

3. **Check Snakemake workflow**
   ```bash
   # Dry run with test data
   snakemake --use-conda --dry-run --cores 1
   ```

## Troubleshooting

### Common Issues

#### 1. Conda Environment Issues

**Problem**: Environment creation fails
```bash
# Solution: Update conda and try again
conda update conda
conda clean --all
mamba env create -f environment.yml  # Use mamba if available
```

#### 2. Permission Errors

**Problem**: Scripts not executable
```bash
# Solution: Fix permissions
chmod +x scripts/*.sh
chmod +x downstream/*.R
```

#### 3. Missing Dependencies

**Problem**: Tool not found in PATH
```bash
# Solution: Ensure conda environment is activated
conda activate chipseq-pipeline
which fastqc  # Should show path in conda environment
```

#### 4. R Package Issues

**Problem**: Bioconductor packages fail to install
```bash
# Solution: Install R packages manually
Rscript -e "
if (!requireNamespace('BiocManager', quietly = TRUE))
    install.packages('BiocManager')
BiocManager::install(c('DiffBind', 'clusterProfiler', 'ChIPseeker'))
"
```

#### 5. Memory Issues

**Problem**: Analysis fails with memory errors
- **Solution**: Increase available memory or reduce dataset size for testing
- Use `--resources mem_mb=16000` with Snakemake to limit memory usage

#### 6. File Path Issues

**Problem**: Input files not found
- **Solution**: Use absolute paths in configuration files
- Ensure all input files exist and are readable

### Getting Help

If you encounter issues not covered here:

1. **Check the logs**: Most errors are logged in detail
2. **Search GitHub Issues**: https://github.com/username/CHIPseq_analysis_pipeline/issues
3. **Create a new issue**: Include error messages, system info, and steps to reproduce

### System-Specific Notes

#### HPC Clusters

When installing on HPC systems:

1. **Use user-local conda installation**
   ```bash
   # Install Miniconda in your home directory
   wget https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh
   bash Miniconda3-latest-Linux-x86_64.sh -b -p $HOME/miniconda3
   ```

2. **Configure cluster execution**
   - Edit cluster configuration in `config/config.yaml`
   - Use appropriate job scheduler commands (SLURM, PBS, etc.)

#### macOS Specific

1. **Install Xcode command line tools**
   ```bash
   xcode-select --install
   ```

2. **Use Homebrew for additional dependencies**
   ```bash
   brew install wget curl
   ```

## Next Steps

After successful installation:

1. Read the [Usage Guide](usage.md)
2. Try the [Quick Start Tutorial](tutorials/quickstart.md)
3. Configure your analysis parameters in `config/config.yaml`
4. Prepare your sample metadata in `config/samples.tsv`

## Performance Optimization

### Resource Configuration

Adjust these settings in `config/config.yaml` based on your system:

```yaml
params:
  threads: 8          # Number of CPU cores
  memory: "16G"       # Memory per job

cluster:
  partition: "general"  # HPC partition
  walltime: "24:00:00" # Maximum job time
```

### Storage Considerations

- **Temporary files**: Set `TMPDIR` to fast storage (SSD)
- **Output location**: Use high-capacity storage for results
- **Input data**: Keep raw data on fast, accessible storage

This completes the installation guide. The pipeline should now be ready for use!