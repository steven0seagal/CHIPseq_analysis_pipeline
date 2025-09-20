# Test Data

This directory contains small test datasets for validating the ChIP-seq analysis pipeline.

## Test Datasets

### Small Test Data (for CI/CD)
- `test_chip.fastq.gz` - Small ChIP sample (1000 reads)
- `test_input.fastq.gz` - Small Input control sample (1000 reads)
- `test_genome/` - Minimal test genome index

### Expected Outputs
- `expected_outputs/` - Expected results for validation

## Usage

These test files are used by the automated testing framework to ensure the pipeline works correctly across different environments.

The test data is derived from real ChIP-seq data but heavily downsampled for speed and storage efficiency.

## Generating Test Data

To generate new test data from your own datasets:

```bash
# Subsample FASTQ files
seqtk sample -s100 your_chip.fastq.gz 1000 | gzip > test_chip.fastq.gz
seqtk sample -s100 your_input.fastq.gz 1000 | gzip > test_input.fastq.gz

# Create minimal genome index
# Use a small chromosome or subset of the genome
```