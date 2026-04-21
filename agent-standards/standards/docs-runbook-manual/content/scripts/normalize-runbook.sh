#!/bin/bash
# Usage: ./normalize-runbook.sh runbooks/2026-03/restart-service-x.md
#
# This script is a reminder — the actual normalization is done by the LLM.
# Paste the contents of the file below into your LLM session along with
# .llm-instructions/SYSTEM_PROMPT.md and ask it to run MODE 1.

FILE=$1
if [ -z "$FILE" ]; then
  echo "Usage: $0 <path-to-runbook.md>"
  exit 1
fi

echo "==> File to normalize: $FILE"
echo "==> Paste the following into your LLM session:"
echo ""
echo "---SYSTEM PROMPT---"
cat "$(dirname "$0")/../.llm-instructions/SYSTEM_PROMPT.md"
echo ""
echo "---RUNBOOK CONTENT---"
cat "$FILE"