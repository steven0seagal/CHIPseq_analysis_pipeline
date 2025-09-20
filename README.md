# ChIP-seq Analysis Pipeline

[![Build Status](https://github.com/username/CHIPseq_analysis_pipeline/workflows/CI/badge.svg)](https://github.com/username/CHIPseq_analysis_pipeline/actions)
[![Documentation](https://img.shields.io/badge/docs-latest-brightgreen.svg)](https://chipseq-pipeline.readthedocs.io/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Conda](https://img.shields.io/conda/dn/bioconda/chipseq-pipeline.svg)](https://anaconda.org/bioconda/chipseq-pipeline)

A comprehensive, production-grade pipeline for ChIP-seq data analysis featuring both Bash and Snakemake implementations.

## 🚀 Features

- **Dual Implementation**: Choose between a transparent Bash script or scalable Snakemake workflow
- **Production Ready**: Robust error handling, logging, and dependency management
- **Reproducible**: Conda environments ensure identical results across systems
- **Scalable**: From laptop to HPC cluster with automatic parallelization
- **Comprehensive**: Complete workflow from raw reads to biological interpretation
- **Well Documented**: Extensive documentation and tutorials

## 📋 Pipeline Overview

The pipeline performs a complete ChIP-seq analysis workflow:

1. **Quality Control** - FastQC analysis of raw reads
2. **Trimming** - Adapter and quality trimming with Trimmomatic
3. **Alignment** - Mapping to reference genome with Bowtie2
4. **Processing** - BAM filtering and indexing with SAMtools
5. **Peak Calling** - Enriched region identification with MACS3
6. **Visualization** - BigWig track generation with deepTools
7. **Annotation** - Peak annotation and motif discovery with HOMER
8. **Downstream** - Differential binding and enrichment analysis

## 🛠 Installation

### Prerequisites

- [Conda](https://docs.conda.io/en/latest/miniconda.html) or [Mamba](https://mamba.readthedocs.io/)
- Git

### Quick Install

```bash
# Clone the repository
git clone https://github.com/username/CHIPseq_analysis_pipeline.git
cd CHIPseq_analysis_pipeline

# Create and activate the environment
conda env create -f environment.yml
conda activate chipseq-pipeline

# Make scripts executable
chmod +x scripts/*.sh
```

### Alternative: Conda Package

```bash
conda install -c bioconda chipseq-pipeline
```

### Alternative: Docker

```bash
docker pull username/chipseq-pipeline:latest
```

## 🚀 Quick Start

### Option 1: Bash Script (Simple and Direct)

Perfect for smaller projects or learning the analysis steps:

```bash
./scripts/chipseq_pipeline.sh \
  -t data/CTCF_chip.fastq.gz \
  -c data/CTCF_input.fastq.gz \
  -i /path/to/genome/hg38 \
  -a resources/adapters/TruSeq3-SE.fa \
  -o results/CTCF_analysis \
  -n 8
```

### Option 2: Snakemake Workflow (Scalable and Reproducible)

Ideal for production analysis and larger datasets:

```bash
# Configure your analysis
cp config/config.yaml my_config.yaml
cp config/samples.tsv my_samples.tsv

# Edit configuration files with your parameters and sample information

# Run the workflow
snakemake --use-conda --cores 8

# Or submit to cluster
snakemake --use-conda --cluster "sbatch -p core -n {threads}" --jobs 100
```

## 📁 Repository Structure

```
CHIPseq_analysis_pipeline/
├── README.md                   # This file
├── LICENSE                     # MIT license
├── environment.yml             # Main conda environment
├── workflow/                   # Snakemake workflow
│   ├── Snakefile              # Main workflow definition
│   ├── rules/                 # Modular rule files
│   └── envs/                  # Conda environments per tool
├── scripts/                   # Bash scripts
│   ├── chipseq_pipeline.sh    # Main pipeline script
│   ├── run_pipeline.sh        # Master launcher
│   └── utils/                 # Utility scripts
├── config/                    # Configuration files
│   ├── config.yaml            # Workflow parameters
│   └── samples.tsv            # Sample metadata
├── docs/                      # Documentation
│   ├── installation.md        # Installation guide
│   ├── usage.md              # Usage instructions
│   └── tutorials/            # Step-by-step tutorials
├── tests/                     # Testing framework
├── examples/                  # Example analyses
├── resources/                 # Static resources
├── downstream/               # R scripts for advanced analysis
└── containers/              # Docker/Singularity files
```

## 📖 Documentation

- [Installation Guide](docs/installation.md) - Detailed setup instructions
- [Usage Guide](docs/usage.md) - Comprehensive usage examples
- [Tutorials](docs/tutorials/) - Step-by-step walkthroughs
- [API Reference](https://chipseq-pipeline.readthedocs.io/) - Full documentation

## 🔧 Configuration

### Bash Script Parameters

| Parameter | Description | Required |
|-----------|-------------|----------|
| `-t` | ChIP sample FASTQ file | ✅ |
| `-c` | Control/Input FASTQ file | ✅ |
| `-i` | Bowtie2 genome index | ✅ |
| `-a` | Adapter sequences file | ✅ |
| `-o` | Output directory | ✅ |
| `-p` | Peak type (narrow/broad) | ❌ |
| `-g` | Genome size (hs/mm/ce/dm) | ❌ |
| `-n` | Number of threads | ❌ |

### Snakemake Configuration

Edit `config/config.yaml` to set:
- Resource paths (genome, adapters)
- Analysis parameters (threads, quality cutoffs)
- Tool-specific settings

Edit `config/samples.tsv` to define:
- Sample information
- Experimental conditions
- File paths

## 🧪 Testing

Run the test suite to verify installation:

```bash
# Quick test with small dataset
./scripts/run_tests.sh

# Full integration test
snakemake --use-conda --cores 2 -s tests/integration/test_workflow.smk
```

## 🏗 Architecture Comparison

| Feature | Bash Script | Snakemake Workflow |
|---------|-------------|-------------------|
| **Reproducibility** | Manual dependency management | Automated Conda environments |
| **Scalability** | Limited parallelization | Automatic cluster scaling |
| **Complexity** | Simple, linear execution | Declarative, graph-based |
| **Best For** | Learning, small projects | Production, large datasets |
| **Setup** | Minimal | Moderate |
| **Debugging** | Linear log inspection | Granular rule targeting |

## 🔬 Downstream Analysis

The pipeline includes R scripts for advanced analysis:

- **Differential Binding**: Compare binding between conditions with DiffBind
- **Functional Enrichment**: GO/KEGG pathway analysis with clusterProfiler
- **Visualization**: Publication-ready plots and figures

```bash
# Run differential analysis
Rscript downstream/run_diffbind.R

# Perform enrichment analysis
Rscript downstream/run_enrichment.R
```

## 🚢 Container Support

### Docker

```bash
# Build container
docker build -t chipseq-pipeline .

# Run analysis
docker run -v $(pwd):/data chipseq-pipeline \
  ./scripts/chipseq_pipeline.sh -t /data/chip.fastq.gz ...
```

### Singularity

```bash
# Build container
singularity build chipseq-pipeline.sif containers/Singularity.def

# Run analysis
singularity exec chipseq-pipeline.sif \
  ./scripts/chipseq_pipeline.sh -t chip.fastq.gz ...
```

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guide](CONTRIBUTING.md) for details.

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 Citation

If you use this pipeline in your research, please cite:

```bibtex
@software{chipseq_pipeline,
  title = {ChIP-seq Analysis Pipeline: A Comprehensive Framework for Chromatin Immunoprecipitation Sequencing Data},
  author = {Pipeline Authors},
  year = {2025},
  url = {https://github.com/username/CHIPseq_analysis_pipeline},
  version = {1.0.0}
}
```

## 📞 Support

- 📖 [Documentation](https://chipseq-pipeline.readthedocs.io/)
- 🐛 [Issue Tracker](https://github.com/username/CHIPseq_analysis_pipeline/issues)
- 💬 [Discussions](https://github.com/username/CHIPseq_analysis_pipeline/discussions)

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- MACS3 for peak calling
- Snakemake for workflow management
- Bioconda for package distribution
- The broader bioinformatics community

---

**Made with ❤️ for the genomics community**