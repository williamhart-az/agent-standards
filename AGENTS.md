# Agent Instructions for agent-standards

This repository is a standards registry. Each standard in `standards/` has a
`standard.yml` file with an `agent:` field containing natural-language instructions
for you to follow.

## On Session Start (any project)

1. Check if `.standards.yml` exists at the project root.
2. If it does, read each adopted standard's `standard.yml` from this registry.
3. Internalize the `agent:` instructions for each adopted standard.
4. If any adopted standard has a newer version than what the project has pinned,
   mention it once: "Standard X has v1.1.0, you're pinned to v1.0.0."
5. Read `.agent/DEADENDS.md` and `tasks/lessons.md` (if they exist) to avoid past mistakes as part of the Memory Palace strategy.
6. Follow the `agent-behavior` and `memory-palace` standards for all work.

## When Asked to Add a Standard

1. Read `CATALOG.md` to find the standard.
2. Run `./apply <standard-name> <project-path>` from this repo.
3. Follow any additional steps in the standard's `agent:` field.

## Creating a New Standard

1. Copy `standards/_example/` to `standards/<name>/`.
2. Edit `standard.yml` — the comments explain every field.
3. Add a `content/` directory if the standard has files.
4. Add an `install` script only if the default `apply` behavior doesn't fit.
5. Update `CATALOG.md`.
