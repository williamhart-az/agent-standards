# agent-standards

A catalog of reusable project standards — conventions, tools, prompts, and structures
that any project can adopt. Each standard declares *what it is* and *how to apply itself*.

A "standard" is any decision you don't want to re-make per project. It could be:

| Shape | Example |
|-------|---------|
| A folder structure with scripts | Documentation pipeline |
| A single config file | `.editorconfig` |
| A system prompt | Code review instructions for AI agents |
| A compiled binary | A custom linter |
| Pure instructions | Commit message conventions |

Each standard has one required file — `standard.yml` — that declares its identity,
type, and natural-language instructions for humans and AI agents.

## Quick Start

```bash
# See what's available
cat CATALOG.md

# Apply a standard to your project
./apply <standard-name> <project-path>

# Examples
./apply workflows ~/MyProject
./apply runbook-template ~/MyProject
./apply docs-runbook-manual ~/MyProject
```

## Available Standards

| Standard | Type | Description |
|----------|------|-------------|
| agent-behavior | meta | Behavioral rules for AI agents |
| docs-runbook-manual | scaffold | Markdown → PDF documentation pipeline |
| memory-palace | meta | Self-improvement and dead-end avoidance |
| runbook-template | scaffold | Operational runbook with gotchas section |
| workflows | scaffold | Planning, implementing, debugging, reviewing workflows |

## Adding a New Standard

```bash
cp -r standards/_example standards/my-new-standard
# Edit standards/my-new-standard/standard.yml — the comments explain every field
# Update CATALOG.md
```

The `_example` template is the full reference. Every field is documented with
inline comments. Five types are supported:

| Type | What it does |
|------|-------------|
| `scaffold` | Copies a folder structure into the project |
| `file` | Drops one or a few files into a specific location |
| `reference` | Not installed — the agent reads it from the registry on-demand |
| `binary` | Downloads an executable tool |
| `meta` | Pure instructions, no files at all |

## How Updates Work

Standards declare a **lifecycle** for each file:

- **`sync`** — always overwritten from upstream (build scripts, shared tooling)
- **`seed`** — copied once, then project-owned forever (your content, your config)

Re-running `./apply` on an already-adopted standard updates the sync files
without touching anything the project owns.

## For AI Agents

See [AGENTS.md](AGENTS.md). Any AI agent that can read YAML and follow English
instructions can consume this registry. The `agent:` field in each `standard.yml`
is the primary integration point — no plugins, no APIs, just natural language.

## Project Integration

After applying a standard, a `.standards.yml` file is created in your project root:

```yaml
adopted:
  - name: workflows
    version: 1.0.0
    applied: 2026-04-21
```

Point your project's `AGENTS.md` (or equivalent agent instructions file) at
this file so agents know which standards to follow.
