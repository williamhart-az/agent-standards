#!/bin/bash
# =============================================================================
# build-binder.sh
# Scans binder/chapters/ for .qmd files, groups them by category into Parts,
# generates _quarto.yml and index.qmd, then renders the final PDF manual.
# =============================================================================

set -e

# --- Paths -------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BINDER_DIR="$PROJECT_DIR/binder"
CHAPTERS_DIR="$BINDER_DIR/chapters"
OUTPUT_DIR="$PROJECT_DIR/output"
DATE=$(date +%Y-%m-%d)

echo ""
echo "============================================="
echo " Runbook Manual Binder Build"
echo " Date: $DATE"
echo "============================================="
echo ""

# --- Preflight checks --------------------------------------------------------
if ! command -v quarto &> /dev/null; then
  echo "ERROR: quarto is not installed or not on PATH."
  echo "Install with:"
  echo "  wget https://github.com/quarto-dev/quarto-cli/releases/download/v1.9.36/quarto-1.9.36-linux-amd64.deb"
  echo "  sudo dpkg -i quarto-1.9.36-linux-amd64.deb"
  echo "  quarto install tinytex"
  exit 1
fi

if [ ! -d "$CHAPTERS_DIR" ]; then
  echo "ERROR: chapters directory not found at $CHAPTERS_DIR"
  exit 1
fi

QMD_FILES=$(ls "$CHAPTERS_DIR"/*.qmd 2>/dev/null | sort)
if [ -z "$QMD_FILES" ]; then
  echo "ERROR: No .qmd files found in $CHAPTERS_DIR"
  echo "Run MODE 1 normalization on your runbooks first."
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

# --- Extract frontmatter fields from .qmd files ------------------------------
echo "==> Scanning chapters..."

declare -A CATEGORY_FILES   # category -> space-separated list of relative paths
declare -A FILE_TITLES      # filepath -> title
TOTAL_FILES=0

for filepath in $QMD_FILES; do
  filename=$(basename "$filepath")

  # Extract title (first occurrence after ---)
  title=$(awk '/^---/{f=!f; next} f && /^title:/{gsub(/^title:[[:space:]]*"|"[[:space:]]*$/, ""); print; exit}' "$filepath")
  [ -z "$title" ] && title="${filename%.qmd}"

  # Extract category
  category=$(awk '/^---/{f=!f; next} f && /^category:/{gsub(/^category:[[:space:]]*"|"[[:space:]]*$/, ""); print; exit}' "$filepath")
  [ -z "$category" ] && category="General"

  # Normalize category, strip quotes
  category=$(echo "$category" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

  rel_path="chapters/$filename"
  FILE_TITLES["$filepath"]="$title"

  if [ -z "${CATEGORY_FILES[$category]}" ]; then
    CATEGORY_FILES["$category"]="$rel_path"
  else
    CATEGORY_FILES["$category"]="${CATEGORY_FILES[$category]} $rel_path"
  fi

  echo "    [${category}] $title"
  TOTAL_FILES=$((TOTAL_FILES + 1))
done

echo ""
echo "    Total chapters found: $TOTAL_FILES"
echo ""

# --- Map categories to Part titles -------------------------------------------

get_part_title() {
  local cat="$1"
  case "$cat" in
    Networking)  echo "Network Operations" ;;
    Database)    echo "Database Maintenance" ;;
    Storage)     echo "Storage & Backup" ;;
    Security)    echo "Security Procedures" ;;
    General)     echo "General Operations" ;;
    *)           echo "$cat" ;;
  esac
}

# --- Generate binder/index.qmd (Cover Page) ----------------------------------
echo "==> Generating cover page (index.qmd)..."

PARTS_SUMMARY=""
for category in $(echo "${!CATEGORY_FILES[@]}" | tr ' ' '\n' | sort); do
  part_title=$(get_part_title "$category")
  count=$(echo "${CATEGORY_FILES[$category]}" | wc -w)
  PARTS_SUMMARY="${PARTS_SUMMARY}- **${part_title}** — ${count} runbook(s)\n"
done

cat > "$BINDER_DIR/index.qmd" <<COVER
---
title: "Operations Runbook Manual"
subtitle: "Compiled: $DATE"
---

This manual contains operational runbooks compiled from the runbooks archive.
Procedures are organized by operational category.

Refer to the **Table of Contents** for navigation and the **Index** at the back
of this manual for term and keyword lookup.

## Contents Overview

$(printf "%b" "$PARTS_SUMMARY")
COVER

echo "    Cover page written."

# --- Generate binder/_quarto.yml ---------------------------------------------
echo "==> Generating _quarto.yml..."

# Start the YAML file
cat > "$BINDER_DIR/_quarto.yml" <<YAML_HEADER
project:
  type: book
  output-dir: ../output

book:
  title: "Operations Runbook Manual"
  date: "$DATE"
  chapters:
    - index.qmd
YAML_HEADER

# Determine if we should use parts or flat listing
NUM_CATEGORIES=${#CATEGORY_FILES[@]}

if [ "$NUM_CATEGORIES" -gt 1 ]; then
  # Multiple categories — use Parts
  for category in $(echo "${!CATEGORY_FILES[@]}" | tr ' ' '\n' | sort); do
    part_title=$(get_part_title "$category")
    echo "    - part: \"$part_title\"" >> "$BINDER_DIR/_quarto.yml"
    echo "      chapters:" >> "$BINDER_DIR/_quarto.yml"
    for chapter in ${CATEGORY_FILES[$category]}; do
      echo "        - $chapter" >> "$BINDER_DIR/_quarto.yml"
    done
  done
else
  # Single category — flat listing
  for category in "${!CATEGORY_FILES[@]}"; do
    for chapter in ${CATEGORY_FILES[$category]}; do
      echo "    - $chapter" >> "$BINDER_DIR/_quarto.yml"
    done
  done
fi

# Append PDF format block with full style spec
cat >> "$BINDER_DIR/_quarto.yml" <<YAML_FORMAT

filters:
  - filters/index-terms.lua

format:
  pdf:
    toc: true
    toc-depth: 2
    toc-title: "Table of Contents"
    number-sections: true
    colorlinks: true
    classoption: [oneside]
    papersize: letter
    fontsize: 12pt
    geometry:
      - top=20mm
      - bottom=20mm
      - left=22mm
      - right=18mm
    mainfont: "OpenSans-Regular.ttf"
    mainfontoptions:
      - "Path=fonts/open-sans/"
      - "BoldFont=OpenSans-Bold.ttf"
      - "ItalicFont=OpenSans-Italic.ttf"
      - "BoldItalicFont=OpenSans-BoldItalic.ttf"
    monofont: "DejaVu Sans Mono"
    include-in-header:
      text: |
        \\usepackage{makeidx}
        \\usepackage{fancyhdr}
        \\usepackage{setspace}
        \\usepackage{enumitem}
        \\usepackage{listings}
        \\usepackage{xcolor}
        \\makeindex
        \\singlespacing
        \\setlength{\\parskip}{4pt}
        \\setlength{\\parindent}{0pt}
        \\setlist{noitemsep, topsep=2pt}
        \\pagestyle{fancy}
        \\fancyhf{}
        \\fancyhead[L]{\\leftmark}
        \\fancyhead[R]{Operations Runbook Manual}
        \\fancyfoot[C]{\\thepage}
        \\renewcommand{\\headrulewidth}{0.4pt}
        \\lstset{
          basicstyle=\\ttfamily\\small,
          breaklines=true,
          breakatwhitespace=false,
          breakindent=2em,
          postbreak=\\mbox{\\textcolor{gray}{\$\\hookrightarrow\$}\\space},
          frame=single,
          backgroundcolor=\\color[gray]{0.95},
          columns=fullflexible,
          keepspaces=true
        }
    include-after-body:
      text: |
        \\printindex
YAML_FORMAT

echo "    _quarto.yml written."
echo ""

# --- Render ------------------------------------------------------------------
echo "==> Rendering with Quarto..."
echo ""

cd "$BINDER_DIR"
quarto render 2>&1

# --- Confirm output ----------------------------------------------------------
echo ""
PDF_FILE=$(ls "$OUTPUT_DIR"/*.pdf 2>/dev/null | head -1)
if [ -n "$PDF_FILE" ]; then
  echo "============================================="
  echo " BUILD SUCCESSFUL"
  echo "============================================="
  echo " Output:   $PDF_FILE"
  echo " Chapters: $TOTAL_FILES"
  echo " Parts:    $NUM_CATEGORIES"
  echo "============================================="
  echo ""
  echo " To open in Windows from WSL:"
  echo "   explorer.exe \"$(wslpath -w "$PDF_FILE")\""
  echo ""
else
  echo "============================================="
  echo " BUILD FAILED"
  echo "============================================="
  echo " No PDF was found in $OUTPUT_DIR"
  echo " Check the Quarto output above for errors."
  echo " Common fixes:"
  echo "   - Run: quarto install tinytex"
  echo "   - Check for invalid YAML in a .qmd file"
  echo "   - Check for unmatched (( )) index tags"
  echo "============================================="
  exit 1
fi
