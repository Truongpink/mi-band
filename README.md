

## ECC Shin — repository-wide development rules

This repository uses **ECC Shin Universal** as its mandatory development rule set. The original distribution archive is retained at `ECC-SHIN-UNIVERSAL-COMPLETE.zip`.

- Repository-wide entry point for AI agents and contributors: [AGENTS.md](AGENTS.md).
- GitHub Copilot instructions: [.github/copilot-instructions.md](.github/copilot-instructions.md).
- The authoritative ECC Shin documents are installed under `ECC-SHIN/` by the manual workflow below.
- Run [Install ECC Shin Rules](.github/workflows/install-ecc-shin.yml) from **Actions → Install ECC Shin Rules → Run workflow**. This validates the ZIP, extracts the original Markdown/text documents without rewriting them, and commits the `ECC-SHIN/` directory to `main`.
- The workflow is manual-only. It does not build the app or run the IPA workflow.
- After installation, AI agents and contributors must read `AGENTS.md` and the master ECC Shin instructions before changing project files.
