#!/usr/bin/env bash
# wall-e-valuation installer — macOS and Linux
# Usage: bash install.sh
set -e

SKILL_SRC="skill.md"
SKILL_NAME="annotate.md"
REPO_URL="https://github.com/yaphet17/wall-e-valuation"

# ── Colours ────────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
ok()   { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}⚠${NC}  $*"; }
err()  { echo -e "${RED}✗${NC}  $*"; }

echo ""
echo "  wall-e-valuation installer"
echo "  ──────────────────────────"
echo ""

# ── Locate skill.md ────────────────────────────────────────────────────────────
if [ ! -f "$SKILL_SRC" ]; then
  err "skill.md not found in the current directory."
  echo "   Make sure you are running this script from inside the"
  echo "   wall-e-valuation folder you downloaded and unzipped."
  exit 1
fi

# ── Detect OS ──────────────────────────────────────────────────────────────────
OS="$(uname -s)"

# ── Build list of candidate skill directories ──────────────────────────────────
SKILL_DIRS=()

# Claude Code — global skills
CLAUDE_CODE_DIR="$HOME/.claude/skills"
SKILL_DIRS+=("$CLAUDE_CODE_DIR")

# Claude Desktop — macOS
if [ "$OS" = "Darwin" ]; then
  CLAUDE_DESKTOP_MAC="$HOME/Library/Application Support/Claude/skills"
  if [ -d "$HOME/Library/Application Support/Claude" ]; then
    SKILL_DIRS+=("$CLAUDE_DESKTOP_MAC")
  fi
fi

# Claude Desktop — Linux (XDG)
if [ "$OS" = "Linux" ]; then
  XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
  if [ -d "$XDG_DATA/Claude" ]; then
    SKILL_DIRS+=("$XDG_DATA/Claude/skills")
  fi
fi

# ── Install to every detected location ────────────────────────────────────────
INSTALLED=0
for dir in "${SKILL_DIRS[@]}"; do
  mkdir -p "$dir"
  cp "$SKILL_SRC" "$dir/$SKILL_NAME"
  ok "Skill installed → $dir/$SKILL_NAME"
  INSTALLED=$((INSTALLED + 1))
done

if [ "$INSTALLED" -eq 0 ]; then
  warn "No Claude skills directory found. Installing to Claude Code default location."
  mkdir -p "$CLAUDE_CODE_DIR"
  cp "$SKILL_SRC" "$CLAUDE_CODE_DIR/$SKILL_NAME"
  ok "Skill installed → $CLAUDE_CODE_DIR/$SKILL_NAME"
fi

# ── Python dependencies ────────────────────────────────────────────────────────
echo ""
echo "  Checking Python dependencies…"

if ! command -v python3 &>/dev/null; then
  warn "Python 3 not found."
  echo "   Install Python 3.10+ from https://python.org, then run:"
  echo "   pip install -r requirements.txt"
else
  PY_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
  PY_MAJOR=$(echo "$PY_VERSION" | cut -d. -f1)
  PY_MINOR=$(echo "$PY_VERSION" | cut -d. -f2)

  if [ "$PY_MAJOR" -lt 3 ] || { [ "$PY_MAJOR" -eq 3 ] && [ "$PY_MINOR" -lt 10 ]; }; then
    warn "Python $PY_VERSION found, but 3.10+ is required."
    echo "   Please upgrade Python, then run: pip install -r requirements.txt"
  else
    if python3 -c "import anthropic, openai, pandas, openpyxl, dotenv" 2>/dev/null; then
      ok "Python dependencies already installed (Python $PY_VERSION)"
    else
      echo "   Installing with pip…"
      python3 -m pip install -r requirements.txt --quiet && \
        ok "Python dependencies installed (Python $PY_VERSION)" || \
        warn "pip install had issues. Run manually: pip install -r requirements.txt"
    fi
  fi
fi

# ── Done ───────────────────────────────────────────────────────────────────────
echo ""
echo "  ┌─────────────────────────────────────────────────────────┐"
echo "  │  wall-e-valuation is installed!                         │"
echo "  │                                                         │"
echo "  │  Next steps:                                            │"
echo "  │    1. Restart Claude Code or Claude Desktop             │"
echo "  │    2. Open any conversation and type: /annotate         │"
echo "  │                                                         │"
echo "  │  Docs: $REPO_URL"
echo "  └─────────────────────────────────────────────────────────┘"
echo ""
