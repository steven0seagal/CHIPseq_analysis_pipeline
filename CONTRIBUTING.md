# Contributing to ChIP-seq Analysis Pipeline

We welcome contributions from the community! This document provides guidelines for contributing to the ChIP-seq Analysis Pipeline project.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Setup](#development-setup)
- [Contributing Guidelines](#contributing-guidelines)
- [Submitting Changes](#submitting-changes)
- [Reporting Issues](#reporting-issues)
- [Documentation](#documentation)

## Code of Conduct

This project follows a code of conduct to ensure a welcoming environment for all contributors. By participating, you agree to:

- Be respectful and inclusive
- Focus on constructive feedback
- Accept responsibility for mistakes
- Show empathy towards other contributors
- Help create a positive community

## Getting Started

### Prerequisites

Before you begin, ensure you have:

- Git
- Conda or Miniconda
- Basic knowledge of bioinformatics and ChIP-seq analysis
- Familiarity with Bash scripting and Snakemake

### Fork and Clone

1. Fork the repository on GitHub
2. Clone your fork locally:

```bash
git clone https://github.com/your-username/CHIPseq_analysis_pipeline.git
cd CHIPseq_analysis_pipeline
```

3. Set up the upstream remote:

```bash
git remote add upstream https://github.com/original-owner/CHIPseq_analysis_pipeline.git
```

## Development Setup

### Environment Setup

1. Create the development environment:

```bash
conda env create -f environment.yml
conda activate chipseq-pipeline
```

2. Install development dependencies:

```bash
conda install -c conda-forge pre-commit black flake8 pytest
```

3. Set up pre-commit hooks:

```bash
pre-commit install
```

### Testing Setup

1. Run the test suite:

```bash
pytest tests/
```

2. Run linting:

```bash
black . --check
flake8 .
```

## Contributing Guidelines

### Types of Contributions

We welcome various types of contributions:

- **Bug fixes**: Fix issues in the codebase
- **New features**: Add new functionality
- **Documentation**: Improve documentation and tutorials
- **Testing**: Add or improve tests
- **Performance**: Optimize existing code
- **Tool updates**: Update dependencies and tools

### Development Workflow

1. **Choose an issue**: Look for open issues or create a new one
2. **Create a branch**: Use descriptive branch names

```bash
git checkout -b feature/add-new-tool
git checkout -b bugfix/fix-alignment-issue
git checkout -b docs/improve-tutorial
```

3. **Make changes**: Follow the coding standards
4. **Test thoroughly**: Ensure your changes work correctly
5. **Update documentation**: If needed, update relevant docs
6. **Commit changes**: Use clear, descriptive commit messages

### Coding Standards

#### Bash Scripts

- Use `set -eou pipefail` for error handling
- Include comprehensive comments
- Use descriptive variable names
- Follow POSIX shell standards where possible
- Include usage and help functions

#### Python/Snakemake

- Follow PEP 8 style guidelines
- Use type hints where appropriate
- Include docstrings for functions and classes
- Write comprehensive unit tests

#### General

- Use consistent indentation (4 spaces for Python, tabs for Makefiles)
- Keep lines under 100 characters
- Use meaningful commit messages
- Add comments for complex logic

### Commit Message Guidelines

Use clear, descriptive commit messages following this format:

```
type(scope): description

[optional body]

[optional footer]
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes
- `refactor`: Code refactoring
- `test`: Test additions/changes
- `chore`: Maintenance tasks

Examples:
```
feat(alignment): add support for paired-end reads

fix(qc): resolve memory leak in FastQC processing

docs(usage): update installation instructions for macOS
```

## Submitting Changes

### Pull Request Process

1. **Update your branch**: Keep your branch up-to-date with upstream

```bash
git fetch upstream
git rebase upstream/main
```

2. **Run tests**: Ensure all tests pass

```bash
pytest tests/
black . --check
flake8 .
```

3. **Create a pull request**:
   - Use a descriptive title
   - Provide detailed description of changes
   - Reference related issues
   - Include screenshots if applicable

4. **Pull request template**:

```markdown
## Description
Brief description of the changes made.

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Performance improvement
- [ ] Code refactoring

## Testing
- [ ] Unit tests added/updated
- [ ] Integration tests pass
- [ ] Manual testing performed

## Checklist
- [ ] Code follows project style guidelines
- [ ] Documentation updated if needed
- [ ] Tests pass locally
- [ ] Commit messages are clear and descriptive

## Related Issues
Fixes #123
```

### Review Process

1. **Automated checks**: GitHub Actions will run tests and linting
2. **Code review**: Maintainers will review your code
3. **Feedback**: Address any requested changes
4. **Approval**: Once approved, your PR will be merged

## Reporting Issues

### Bug Reports

When reporting bugs, please include:

- **Description**: Clear description of the issue
- **Steps to reproduce**: Step-by-step instructions
- **Expected behavior**: What should happen
- **Actual behavior**: What actually happens
- **Environment**: OS, conda version, tool versions
- **Logs**: Relevant error messages or log files

### Feature Requests

For new features, please provide:

- **Description**: What feature you'd like to see
- **Use case**: Why this feature would be useful
- **Implementation ideas**: Any thoughts on how to implement it
- **Alternatives**: Other solutions you've considered

## Documentation

### Documentation Standards

- Use Markdown for all documentation
- Include code examples where appropriate
- Keep screenshots up-to-date
- Use consistent formatting and style
- Include table of contents for long documents

### Testing Documentation

- Ensure installation instructions work
- Verify code examples are correct
- Test tutorials on clean systems
- Update documentation for new features

## Recognition

Contributors will be recognized in:

- GitHub repository contributors list
- CHANGELOG.md for significant contributions
- Acknowledgments in README.md

## Getting Help

If you need help:

1. Check existing documentation
2. Search GitHub issues
3. Ask questions in GitHub discussions
4. Contact maintainers directly

Thank you for contributing to the ChIP-seq Analysis Pipeline!