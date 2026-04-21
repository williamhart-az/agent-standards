#!/bin/bash
# =============================================================================
# build-singles.sh
# Renders each .qmd file in binder/chapters/ as a standalone PDF.
# Copies files to /tmp first to avoid Quarto picking up _quarto.yml.
# Output goes to output/singles/
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
CHAPTERS_DIR="$PROJECT_DIR/binder/chapters"
FILTER_SRC="$PROJECT_DIR/binder/filters/index-terms.lua"
SINGLES_DIR="$PROJECT_DIR/output/singles"
STAGING_DIR=$(mktemp -d)

echo ""
echo "============================================="
echo " Runbook Singles Build"
echo "============================================="
echo ""

# --- Preflight ---------------------------------------------------------------
if ! command -v quarto &> /dev/null; then
  echo "ERROR: quarto is not installed or not on PATH."
  exit 1
fi

QMD_FILES=$(ls "$CHAPTERS_DIR"/*.qmd 2>/dev/null)
if [ -z "$QMD_FILES" ]; then
  echo "ERROR: No .qmd files found in $CHAPTERS_DIR"
  exit 1
fi

mkdir -p "$SINGLES_DIR"

# Copy the Lua filter to staging so Quarto can find it
if [ -f "$FILTER_SRC" ]; then
  mkdir -p "$STAGING_DIR/filters"
  cp "$FILTER_SRC" "$STAGING_DIR/filters/"
  FILTER_ARG="--lua-filter filters/index-terms.lua"
else
  FILTER_ARG=""
  echo "WARN: index-terms.lua not found, skipping index."
fi

# --- Render each file --------------------------------------------------------
TOTAL=0
FAILED=0

for filepath in $QMD_FILES; do
  filename=$(basename "$filepath")
  slug="${filename%.qmd}"
  echo "==> Rendering: $filename"

  # Copy the .qmd to staging to isolate from book project
  cp "$filepath" "$STAGING_DIR/"

  (
    cd "$STAGING_DIR"
    quarto render "$filename" --to pdf $FILTER_ARG 2>&1
  )

  PDF_FILE="$STAGING_DIR/${slug}.pdf"
  if [ -f "$PDF_FILE" ]; then
    mv "$PDF_FILE" "$SINGLES_DIR/"
    echo "    -> output/singles/${slug}.pdf"
    TOTAL=$((TOTAL + 1))
  else
    echo "    FAILED: No PDF generated for $filename"
    FAILED=$((FAILED + 1))
  fi

  # Clean up staging .qmd (keep filter)
  rm -f "$STAGING_DIR/$filename"
  rm -f "$STAGING_DIR/${slug}.tex"
done

# --- Cleanup -----------------------------------------------------------------
rm -rf "$STAGING_DIR"

echo ""
echo "============================================="
if [ "$FAILED" -eq 0 ]; then
  echo " BUILD SUCCESSFUL"
else
  echo " BUILD COMPLETED WITH ERRORS"
fi
echo "============================================="
echo " Rendered: $TOTAL PDFs"
echo " Failed:   $FAILED"
echo " Output:   $SINGLES_DIR/"
echo "============================================="
echo ""
