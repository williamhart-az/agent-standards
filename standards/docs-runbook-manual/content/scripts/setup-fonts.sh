#!/bin/bash
# =============================================================================
# setup-fonts.sh
# Downloads fonts from Google Fonts for use in the runbook manual.
# Uses the Google Fonts CSS API to get direct TTF download URLs.
#
# Usage:
#   bash scripts/setup-fonts.sh              # install default font
#   bash scripts/setup-fonts.sh "Roboto"     # install a specific font
#
# Browse fonts at: https://fonts.google.com
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
FONTS_DIR="$PROJECT_DIR/binder/fonts"
FONTS_YML="$FONTS_DIR/fonts.yml"

echo ""
echo "============================================="
echo " Font Setup"
echo "============================================="
echo ""

# --- Determine which font to install ----------------------------------------

if [ -n "$1" ]; then
  FONT_FAMILY="$1"
  echo "==> Requested font: $FONT_FAMILY"
else
  # Read default from fonts.yml
  if [ -f "$FONTS_YML" ]; then
    DEFAULT_KEY=$(grep "^default:" "$FONTS_YML" \
      | awk '{print $2}')
    FONT_FAMILY=$(awk \
      "/^  ${DEFAULT_KEY}:/,/^  [a-z]/" "$FONTS_YML" \
      | grep "google_family:" \
      | head -1 \
      | sed 's/.*google_family:[[:space:]]*"\(.*\)"/\1/')
    if [ -z "$FONT_FAMILY" ]; then
      FONT_FAMILY=$(awk \
        "/^  ${DEFAULT_KEY}:/,/^  [a-z]/" "$FONTS_YML" \
        | grep "name:" \
        | head -1 \
        | sed 's/.*name:[[:space:]]*"\(.*\)"/\1/')
    fi
  fi

  if [ -z "$FONT_FAMILY" ]; then
    FONT_FAMILY="Inter"
    echo "==> No default found, using Inter"
  else
    echo "==> Default font from fonts.yml: $FONT_FAMILY"
  fi
fi

# --- Derive paths ---

FONT_SLUG=$(echo "$FONT_FAMILY" \
  | tr '[:upper:]' '[:lower:]' | tr ' ' '-')
FONT_DIR="$FONTS_DIR/$FONT_SLUG"

# --- Check if already installed ---

if [ -d "$FONT_DIR" ] \
  && ls "$FONT_DIR"/*.ttf &>/dev/null; then
  COUNT=$(ls "$FONT_DIR"/*.ttf 2>/dev/null | wc -l)
  echo "==> Font already installed:"
  echo "    $FONT_DIR ($COUNT .ttf files)"
  echo "    To reinstall, delete the dir and re-run."
  echo ""
  exit 0
fi

mkdir -p "$FONT_DIR"

# --- Download via Google Fonts CSS API ---

# URL-encode: spaces -> +
FONT_URL=$(echo "$FONT_FAMILY" | tr ' ' '+')

# Request upright (regular + bold) and italic weights
# Using a non-woff2 user-agent to get .ttf URLs
CSS_API="https://fonts.googleapis.com/css2"
CSS_URL="${CSS_API}?family=${FONT_URL}"
CSS_URL="${CSS_URL}:ital,wght@0,400;0,700;1,400;1,700"

echo "==> Querying Google Fonts CSS API..."
echo "    Family: $FONT_FAMILY"

CSS_RESPONSE=$(curl -sL "$CSS_URL" \
  -H "User-Agent: Mozilla/5.0")

# Extract TTF URLs
TTF_URLS=$(echo "$CSS_RESPONSE" \
  | grep -oE 'https://[^)]+\.ttf')

if [ -z "$TTF_URLS" ]; then
  echo "ERROR: No TTF URLs found."
  echo "  '$FONT_FAMILY' may not exist on Google Fonts."
  echo "  Browse https://fonts.google.com"
  rmdir "$FONT_DIR" 2>/dev/null
  exit 1
fi

# --- Download each TTF file ---

echo "==> Downloading font files..."
FILE_NUM=0
while IFS= read -r url; do
  FILE_NUM=$((FILE_NUM + 1))

  # Determine filename from CSS context
  # Extract the font-style and font-weight from the
  # CSS block preceding this URL
  STYLE=$(echo "$CSS_RESPONSE" \
    | grep -B5 "$url" \
    | grep "font-style" \
    | tail -1 \
    | grep -oE "(normal|italic)")
  WEIGHT=$(echo "$CSS_RESPONSE" \
    | grep -B5 "$url" \
    | grep "font-weight" \
    | tail -1 \
    | grep -oE "[0-9]+")

  # Map weight+style to a human-readable suffix
  case "${WEIGHT}-${STYLE}" in
    400-normal) SUFFIX="Regular" ;;
    700-normal) SUFFIX="Bold" ;;
    400-italic) SUFFIX="Italic" ;;
    700-italic) SUFFIX="BoldItalic" ;;
    *)          SUFFIX="W${WEIGHT}-${STYLE}" ;;
  esac

  FILENAME="${FONT_FAMILY// /}-${SUFFIX}.ttf"
  echo "    [$FILE_NUM] $FILENAME"
  curl -sL -o "$FONT_DIR/$FILENAME" "$url"
done <<< "$TTF_URLS"

# --- Verify ---

INSTALLED=$(ls "$FONT_DIR"/*.ttf 2>/dev/null | wc -l)

if [ "$INSTALLED" -eq 0 ]; then
  echo "ERROR: No font files were saved."
  rmdir "$FONT_DIR" 2>/dev/null
  exit 1
fi

echo ""
echo "============================================="
echo " FONT INSTALLED SUCCESSFULLY"
echo "============================================="
echo " Family:   $FONT_FAMILY"
echo " Location: $FONT_DIR/"
echo " Files:    $INSTALLED"
echo ""
echo " Installed:"
ls -1 "$FONT_DIR"/*.ttf | xargs -I{} basename {} \
  | sed 's/^/   /'
echo ""
echo "============================================="
echo ""
echo " To use this font, tell the LLM:"
echo "   \"Use $FONT_FAMILY for the manual\""
echo ""
