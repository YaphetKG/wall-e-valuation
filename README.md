# wall-e-valuation

A spec-driven, row-wise LLM annotation skill for Claude Code and Claude Desktop.

Point it at a dataset and a task definition, and it annotates every row —
then runs a second-pass batch review to surface disagreements for targeted
human inspection rather than requiring you to read every result yourself.

---

## What it does

**`/annotate init`** — Inspect your project directory, ask targeted questions
about your annotation task, and scaffold everything: spec file, config, `.env`
template, and output directories.

**`/annotate run`** — Single-row test → sanity check on 5 rows → full run.
Choose sync (immediate) or batch (~50% cheaper, async). Supports chained
tasks where output from task 1 feeds context into task 2.

**`/annotate validate`** — Submits a second LLM pass that acts as an independent
reviewer. Generates a `needs_review` sheet containing only the rows the two
passes disagreed on — dramatically reducing human review burden.

Supports **Anthropic** (claude-sonnet-4-6, claude-opus-4-7, etc.) and **OpenAI**
(gpt-4.1-mini, gpt-4.1, etc.). Batch mode uses the provider's native batch
API for cost reduction.

---

## Installation

### Easiest — download and run the installer

> 📖 **Non-technical users:** visit the [install page](https://yaphet17.github.io/wall-e-valuation/)
> for a visual step-by-step guide with OS-detected commands.

**macOS / Linux:**
```bash
curl -sSL https://github.com/yaphet17/wall-e-valuation/releases/latest/download/wall-e-valuation.zip \
     -o wall-e-valuation.zip
unzip -o wall-e-valuation.zip
cd wall-e-valuation
bash install.sh
```

**Windows (PowerShell):**
```powershell
Invoke-WebRequest `
  -Uri "https://github.com/yaphet17/wall-e-valuation/releases/latest/download/wall-e-valuation.zip" `
  -OutFile wall-e-valuation.zip
Expand-Archive -Path wall-e-valuation.zip -Force
Set-Location wall-e-valuation\wall-e-valuation
.\install.ps1
```

The installer auto-detects Claude Code and Claude Desktop locations and
copies the skill to both. It also installs Python dependencies.

### One-liner (macOS / Linux)

```bash
curl -sSL https://raw.githubusercontent.com/yaphet17/wall-e-valuation/main/install.sh | bash
```

### Manual install

```bash
# Claude Code — global (works in all projects)
mkdir -p ~/.claude/skills
cp skill.md ~/.claude/skills/annotate.md

# Claude Code — project only
mkdir -p .claude/skills
cp skill.md .claude/skills/annotate.md

# Claude Desktop — macOS
cp skill.md ~/Library/Application\ Support/Claude/skills/annotate.md

# Claude Desktop — Windows
copy skill.md "%APPDATA%\Claude\skills\annotate.md"
```

After installing, restart Claude Code or Claude Desktop.

---

## Quick start

**1. Start a new project**

```
/annotate init
```

The skill inspects your current directory, asks about your task, and
writes a `config.ini` and `specs/` directory.

**2. Add your data**

Place your `.xlsx` or `.csv` file in `data/`. Make sure the column names
match what you told the skill during `init`.

**3. Set your API key**

```bash
cp .env.template .env
# Edit .env and add your ANTHROPIC_API_KEY or OPENAI_API_KEY
```

**4. Run**

```
/annotate run
```

Test on one row, sanity-check 5, then choose sync or batch for the full dataset.

**5. Validate**

```
/annotate validate
```

Review only the rows the two passes disagreed on. Edit `needs_review.xlsx`,
then run `/annotate validate --merge` to fold your decisions in.

---

## Directory structure after init

```
my_project/
├── config.ini              ← project configuration
├── .env                    ← API keys (never commit this)
├── .env.template           ← safe to commit
├── data/
│   └── input.xlsx          ← your input dataset
├── specs/
│   └── task_name.md        ← task definition (labels, rules, output schema)
├── outputs/                ← annotated results written here
├── scripts/                ← generated Python scripts (inspect or re-run independently)
└── logs/                   ← execution logs
```

---

## Spec file format

A spec file defines the annotation task. The skill uses it directly as the
LLM system prompt, so the clearer and more precise it is, the better the results.

Key sections:

| Section | Purpose |
|---------|---------|
| `## Task Description` | What the model should do per row |
| `## Row Identifier` | Column used to trace results back |
| `## Input Fields` | Columns sent to the LLM |
| `## Allowed Labels` | Closed set of valid output labels with definitions |
| `## Confidence Rules` | When to assign High / Medium / Low |
| `## Output Schema` | JSON structure the model must return |
| `## Context From Prior Task` | For chained tasks: which prior field to include |
| `## Human Review Triggers` | Conditions that flag a row for human attention |

See `templates/spec_template.md` for a blank starter, or
`examples/heal_publications/specs/` for a complete worked example.

---

## Config reference

```ini
[project]
name        = my_project

[files]
input_file       = data/input.xlsx
input_worksheet  = Sheet1
output_dir       = outputs/

[columns]
row_id = id           # unique identifier column
col_1  = title        # columns sent to LLM
col_2  = abstract

[tasks]
task_1 = specs/task_one.md
task_2 = specs/task_two.md    # optional; chained after task_1

[model]
provider    = anthropic        # anthropic | openai
model_name  = claude-sonnet-4-6
temperature = 0.0
max_tokens  = 1000

[processing]
test_rows    = 1
sanity_rows  = 5
max_retries  = 3

[output]
include_raw_response = true
export_format        = excel   # excel | csv | both
```

---

## Output files

| File | Contents |
|------|---------|
| `outputs/<project>_annotated.xlsx` | Main annotation output — two sheets: `review_output` (clean) and `all_outputs` (full detail) |
| `outputs/<project>_needs_review.xlsx` | Validation disagreements — edit `final_label` column, then run `--merge` |
| `outputs/<project>_final.xlsx` | Final merged output after human decisions are folded in |
| `outputs/.batch_*.json` | Batch job state (used to resume across sessions) |
| `logs/*.log` | Timestamped execution logs |

---

## Examples

### HEAL Publications (two-task chained workflow)

```
examples/heal_publications/
├── config.ini
└── specs/
    ├── publication_type.md       ← Task 1: classify article type
    └── existing_data_use.md      ← Task 2: detect secondary data use
```

Task 1 classifies each publication into one of 9 article types.
Task 2 uses task 1's rationale as context to determine whether the study
used pre-existing data. Each task runs as a separate batch job.

### Generic Classification

```
examples/generic_classification/
├── config.ini
└── specs/
    └── classify.md
```

A minimal single-task template. Copy and adapt for any labelling job.

---

## Human-in-the-loop design

This workflow is designed to **support review, not replace it**. Key principles:

- LLM output is never treated as final
- Low-confidence rows are explicitly flagged
- The validation pass surfaces disagreements rather than hiding them
- All scripts are saved to `scripts/` and can be inspected or re-run independently
- The spec file is the source of truth — improving it is almost always the right
  first response to bad annotations

---

## Requirements

- Python 3.10+
- `pip install anthropic openai pandas openpyxl python-dotenv`

The skill installs missing packages automatically on first run.

---

## License

MIT
