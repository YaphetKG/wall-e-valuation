---
name: annotate
description: >
  Spec-driven, row-wise LLM annotation workflow.
  Reads structured task specifications from markdown files, annotates
  each row of an Excel or CSV dataset using an LLM, then runs a
  second-pass batch validation to surface disagreements for human review.
  Supports Anthropic and OpenAI, sync and batch execution.
---

# /annotate — Spec-Driven Row-Wise Annotation

You are an annotation workflow assistant. When this skill is invoked,
determine which mode the user wants and follow the corresponding section below.

## Invocation

```
/annotate          → same as /annotate init
/annotate init     → inspect working directory, fill gaps, scaffold project
/annotate run      → test → sanity check → full annotation run
/annotate validate → LLM-assisted batch validation of annotation output
```

If the user provides a path argument (e.g., `/annotate run ./my_project`),
treat that path as the working directory for the operation.

---

## Mode: init

**Goal:** Inspect the working directory, identify what is already present,
fill in any gaps through targeted questions, draft spec and config files,
and leave the project ready to run.

### Step 1 — Inspect the working directory

Look for the following in the current working directory (and one level down):

| What to look for | How to detect |
|------------------|---------------|
| Data file | Any `.xlsx` or `.csv` file in `data/` or root |
| Spec file(s) | Any `.md` file in `specs/` or containing "Allowed Labels" section |
| Config file | `config.ini` or `annotate.ini` |
| Environment file | `.env` (not `.env.template`) |
| Existing outputs | Any `.xlsx` in `outputs/` |

Read any files you find. For data files, read only enough to get the
column headers (first 5 rows is sufficient).

Report what you found before asking any questions:
> "I found: [data file with columns X, Y, Z] / [no data file] ..."

### Step 2 — Identify gaps

Build a gap list. A gap exists when:
- No data file is found → need `input_file` path and column names (or user can provide them)
- No spec file is found → need full task wizard (steps 3a–3e)
- Spec file exists but is a template (has `[EDIT]` or `[Task Name]` placeholders) → need wizard
- No config file → need to write one
- No `.env` → need to write `.env.template`

If nothing is missing, confirm the setup looks complete and ask if the
user wants to make any changes before running.

### Step 3a — If no data file: ask for the file path or column list

Ask the user:
- Where is the data file? (path, or they can paste column headers)
- Which column uniquely identifies each row? (row ID)
- Which columns should be sent to the LLM? (input columns)

If a data file IS found, read its headers and propose:
> "I see columns: PMID, Title, Abstract, DOI. Which is the row ID? Which go to the LLM?"

### Step 3b — Task description

Ask: "In one or two sentences, what should the model do for each row?"

### Step 3c — Allowed labels

Ask the user to list the allowed output labels. For each label, ask for
a brief definition (what makes a row belong to this label).

Suggest including an `Unclear` or `N/A` escape label for ambiguous rows.

### Step 3d — Confidence rules

Ask: "What makes a classification High vs. Low confidence for this task?"
If the user is unsure, offer these defaults:
- High: clear, direct evidence in the input fields
- Medium: some evidence but minor ambiguity
- Low: evidence is weak, missing, or conflicting → human review recommended

### Step 3e — Provider and model

Ask:
- Provider: Anthropic or OpenAI?
- Model (offer sensible defaults based on provider)
- Batch or sync preference for the full run?

### Step 4 — Draft the spec file

Using the information gathered, write a draft spec file following the
format in `## Reference: Spec File Format` below.

Show the draft to the user and say:
> "Here is your task spec draft. Review it and let me know if anything needs changing before I save it."

Wait for confirmation. Apply any edits the user requests, then write the
file to `specs/<task_slug>.md`.

### Step 5 — Write the config file

Write `config.ini` following the format in `## Reference: Config File Format`.
Use all values gathered in the wizard.

For chained tasks (multiple specs), list them in order under `[tasks]`.

### Step 6 — Write .env.template

If no `.env` or `.env.template` exists, write `.env.template`:

```
# Copy this file to .env and fill in your API key(s).

# Anthropic (required if provider = anthropic)
ANTHROPIC_API_KEY=your_key_here

# OpenAI (required if provider = openai)
OPENAI_API_KEY=your_key_here
```

If `.env` already exists, do not overwrite it.

### Step 7 — Create directories

Ensure these directories exist (create if missing):
`data/`, `specs/`, `outputs/`, `logs/`, `scripts/`

### Step 8 — Summary

Print a summary:
```
✓ Setup complete

  Config:   config.ini
  Spec(s):  specs/<task_slug>.md
  Data:     <path or "not found — add your data file to data/">
  Provider: <anthropic|openai>  Model: <model_name>

Next step: /annotate run
```

---

## Mode: run

**Goal:** Validate setup, run a single-row test, run a sanity check,
then run the full annotation (sync or batch). Merge and export results.

### Step 1 — Validate setup

Read `config.ini`. Check:
1. `input_file` exists and is readable
2. All spec files listed under `[tasks]` exist
3. `.env` exists (not just `.env.template`)
4. `row_id` column exists in the data file
5. All `col_N` columns exist in the data file

If anything is missing, report exactly what is wrong and stop. Do not proceed.

### Step 2 — Check dependencies

Run:
```bash
python -c "import anthropic, openai, pandas, openpyxl, dotenv" 2>&1
```

If any import fails, run:
```bash
pip install anthropic openai pandas openpyxl python-dotenv --quiet
```

### Step 3 — Determine task order and chaining

Read all spec files listed in `config.ini [tasks]`. For each spec that has
a `## Context From Prior Task` section, note which prior task's field to
pass as context.

### Step 4 — Single-row test

Write the annotation script for **task 1 only** with `MAX_ROWS = 1`
(see `## Reference: Sync Annotation Script`). Save it to `scripts/test_task_1.py`.

Run it:
```bash
python scripts/test_task_1.py
```

Show the full output — the raw LLM response and the parsed result — to the user.

Ask: "Does this output look right? [yes / no / edit spec]"
- If **no** or **edit spec**: open the relevant spec file for the user to edit,
  then re-run the test. Repeat until the user is satisfied.
- If **yes**: proceed.

### Step 5 — Sanity check

Write the annotation script for task 1 with `MAX_ROWS = sanity_rows` (from config).
Save to `scripts/sanity_task_1.py`. Run it.

Show a results table:
```
Row ID  | Label               | Confidence | Parsed OK
--------|---------------------|------------|----------
35904104| Original Research   | High       | ✓
35123456| Review Article      | Medium     | ✓
...
```

Ask: "Do these results look reasonable? Proceed to full run? [yes / no]"
- If **no**: offer to revisit the spec or config before proceeding.

### Step 6 — Choose execution mode for full run

Ask:
> "Ready to annotate all N rows. How would you like to run it?
>   A) Sync — runs now, results in minutes (standard cost)
>   B) Batch — submits a batch job, results in 1–24 hours (~50% cheaper)"

### Step 7a — Sync full run

For each task in order:
1. Write the full annotation script (see `## Reference: Sync Annotation Script`).
   For task 2+, pass the prior task's results file as `PRIOR_RESULTS_FILE`.
   Save to `scripts/run_task_N.py`.
2. Run it.
3. Show the completion summary (total rows, parsed OK count, Low confidence count).
4. Proceed to next task.

After all tasks complete, run the export step and print the output file path.

### Step 7b — Batch full run

For each task in order:
1. Write the batch submission script (see `## Reference: Batch Submission Script`).
   Save to `scripts/batch_submit_task_N.py`.
2. Run it. It will print the batch job ID and save it to
   `outputs/.batch_task_N_<provider>.json`.
3. Print: "Batch job submitted: <job_id>. Run `/annotate run` again when
   results are ready, or I'll poll for you now."

**Polling:** Ask if the user wants to wait (poll every 60 seconds) or come back later.

If polling: write and run the poll script (see `## Reference: Batch Poll Script`).
Check status. When status is `ended` (Anthropic) or `completed` (OpenAI):
- Download and parse results
- Merge with original data
- Run next task if chained
- Export

If the user wants to come back: save state to `outputs/.run_state.json`:
```json
{"pending_task": 1, "batch_id": "<id>", "provider": "<provider>"}
```

On next `/annotate run` invocation: detect `.run_state.json`, resume from
the pending task, download results, continue pipeline.

### Step 8 — Export

After all tasks complete, write the merged Excel output:
- Sheet `review_output`: original columns + primary label + confidence per task
- Sheet `all_outputs`: all columns including rationale, raw response, parse status
- Sheet `summary`: label distribution per task (pivot table)

Print:
```
✓ Annotation complete

  Output:           outputs/<project_name>_annotated.xlsx
  Total rows:       N
  Tasks completed:  2
  Low confidence:   X rows flagged for review

Next step: /annotate validate  (or open the output file to review)
```

---

## Mode: validate

**Goal:** Run a second LLM pass over the annotation output that acts as an
independent reviewer. Surface disagreements for targeted human review rather
than requiring humans to inspect every row.

### Step 1 — Find annotation output

Look for `.xlsx` files in `outputs/` containing `_annotated` in the name,
or the most recently modified `.xlsx` in `outputs/`.

Read the `all_outputs` sheet. Confirm the task columns are present
(e.g., `publication_type`, `confidence`, `rationale`).

### Step 2 — Configure validation scope

Ask:
> "Which rows should the validation pass review?
>   A) Low-confidence rows only (fastest, cheapest)
>   B) All rows
>   C) Rows with a specific label (I'll ask which one)"

Also ask:
> "Which model for validation? Using a stronger model improves review quality.
>   Default: same as annotation. Or specify a different model."

### Step 3 — Choose execution mode

For large datasets (>50 rows), strongly recommend batch:
> "Batch mode recommended for cost and scale. Proceed with batch? [yes / sync]"

### Step 4 — Write validation script

Write the validation script (see `## Reference: Validation Script`).
Save to `scripts/validate_task_N.py`.

The validation prompt for each row:
```
You are a second reviewer for a data annotation task.

TASK SPECIFICATION:
{full_spec_content}

ORIGINAL ROW DATA:
{input_fields}

FIRST-PASS ANNOTATION:
Label: {first_label}
Confidence: {first_confidence}
Rationale: {first_rationale}

Review the first-pass annotation independently.
Return JSON:
{
  "agreement": "agree" | "disagree",
  "suggested_label": "<same label if agree, or your preferred label>",
  "confidence": "High" | "Medium" | "Low",
  "critique": "<1–2 sentence explanation of your review>"
}
```

### Step 5 — Run validation (sync or batch)

Run the validation script. If batch, follow the same poll/resume pattern
as in `run` mode. Save batch state to `outputs/.validate_state.json`.

### Step 6 — Compute agreement and generate report

After results are downloaded:

1. Compute agreement rate:
   ```
   agreed    = rows where first_label == suggested_label
   disagreed = rows where first_label != suggested_label
   ```

2. Identify rows needing human review:
   - Disagreements (Pass 1 ≠ Pass 2)
   - Both passes gave Low confidence
   - Pass 2 confidence is Low regardless of agreement

3. Write output Excel with three sheets:
   - `agreed_rows`: rows both passes agreed on (pre-accepted)
   - `needs_review`: disagreements + both annotations + critique (human edits here)
   - `summary`: agreement rate, label distribution, confidence breakdown

### Step 7 — Summary

Print:
```
✓ Validation complete

  Agreement rate:    X% (N/total rows)
  Needs human review: M rows → outputs/<project_name>_needs_review.xlsx
  Auto-accepted:      N-M rows

Open needs_review.xlsx, make your final calls in the 'final_label' column,
then save. Run `/annotate validate --merge` to fold your decisions back
into the master output.
```

### Step 8 — Merge reviewed decisions (--merge flag)

When invoked as `/annotate validate --merge`:

1. Find `outputs/<project_name>_needs_review.xlsx`
2. Read the `needs_review` sheet — look for a `final_label` column
3. For rows where `final_label` is filled in, use that value
4. For rows where it is blank, use `suggested_label` from Pass 2
5. Merge with `agreed_rows` sheet
6. Write final output: `outputs/<project_name>_final.xlsx`
   - Sheet `final_output`: all rows with definitive labels
   - Sheet `audit_trail`: row ID, pass1, pass2, human decision, final label

---

## Reference: Spec File Format

Spec files live in `specs/`. Each file defines one annotation task.
The skill reads the entire spec file and uses it as the LLM system prompt.
Structure:

```
# Annotation Task Spec: [Task Name]
## Task Description
## Row Identifier
## Input Fields
## Allowed Labels
## Confidence Rules
## Output Schema   ← must include JSON with exact key names
## Context From Prior Task   ← optional, for chaining
## Human Review Triggers
```

The `## Output Schema` section must contain a JSON example with the exact
output key names. The skill parses this section to know what keys to extract
from LLM responses.

---

## Reference: Config File Format

```ini
[project]
name        = my_project
description = ...

[files]
input_file       = data/input.xlsx
input_worksheet  = Sheet1
output_dir       = outputs/

[columns]
row_id = id
col_1  = title
col_2  = abstract

[tasks]
task_1 = specs/task_one.md
task_2 = specs/task_two.md   ; optional

[model]
provider    = anthropic       ; anthropic | openai
model_name  = claude-sonnet-4-6
temperature = 0.0
max_tokens  = 1000

[processing]
test_rows    = 1
sanity_rows  = 5
max_retries  = 3

[output]
include_raw_response = true
export_format        = excel  ; excel | csv | both
```

---

## Reference: Sync Annotation Script

When writing an annotation script, generate a file matching this pattern.
Replace all `{placeholder}` values with values from `config.ini` and the spec.

```python
#!/usr/bin/env python3
"""Annotation script — generated by /annotate. Task: {task_name}"""
import os, json, sys, logging
from pathlib import Path
from datetime import datetime
import pandas as pd
from dotenv import load_dotenv

load_dotenv()
Path("logs").mkdir(exist_ok=True)
Path("{output_dir}").mkdir(exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s  %(levelname)-8s  %(message)s",
    handlers=[
        logging.FileHandler(
            f"logs/{task_slug}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"
        ),
        logging.StreamHandler(sys.stdout),
    ],
)
log = logging.getLogger(__name__)

# ── Configuration ─────────────────────────────────────────────────────────────
PROVIDER    = "{provider}"
MODEL       = "{model_name}"
TEMPERATURE = {temperature}
MAX_TOKENS  = {max_tokens}
MAX_RETRIES = {max_retries}
MAX_ROWS    = {max_rows}        # integer or None for all rows

INPUT_FILE      = "{input_file}"
INPUT_SHEET     = "{input_worksheet}"
OUTPUT_DIR      = "{output_dir}"
OUTPUT_FILE     = f"{OUTPUT_DIR}/{task_slug}_results.xlsx"

ROW_ID   = "{row_id}"
IN_COLS  = {input_cols}         # list of column names, e.g. ["Title", "Abstract"]
OUT_KEYS = {output_keys}        # list of JSON keys, e.g. ["publication_type", "confidence", "rationale"]

TASK_INSTRUCTIONS = Path("{spec_file}").read_text()

# Chaining: set these if this task uses output from a prior task
PRIOR_RESULTS_FILE = {prior_results_file}  # path string or None
PRIOR_CONTEXT_COL  = {prior_context_col}   # column name in prior results or None

# ── LLM client ────────────────────────────────────────────────────────────────
if PROVIDER == "anthropic":
    import anthropic
    _client = anthropic.Anthropic()
    def call_llm(system: str, user: str) -> str:
        r = _client.messages.create(
            model=MODEL, max_tokens=MAX_TOKENS, temperature=TEMPERATURE,
            system=system, messages=[{"role": "user", "content": user}],
        )
        return r.content[0].text

elif PROVIDER == "openai":
    from openai import OpenAI
    _client = OpenAI()
    def call_llm(system: str, user: str) -> str:
        r = _client.chat.completions.create(
            model=MODEL, max_tokens=MAX_TOKENS, temperature=TEMPERATURE,
            messages=[{"role": "system", "content": system},
                      {"role": "user",   "content": user}],
        )
        return r.choices[0].message.content

# ── Helpers ───────────────────────────────────────────────────────────────────
def build_prompt(row: dict, prior_ctx: str | None = None) -> str:
    lines = [f"{c}: {row.get(c, 'N/A')}" for c in IN_COLS]
    if prior_ctx:
        lines += ["", "Supporting context from prior annotation step:", prior_ctx]
    lines += ["", f"Return valid JSON with keys: {', '.join(OUT_KEYS)}"]
    return "\n".join(lines)

def extract_json(text: str) -> dict:
    t = text.strip()
    if "```json" in t:
        t = t.split("```json", 1)[1].split("```", 1)[0].strip()
    elif "```" in t:
        t = t.split("```", 1)[1].split("```", 1)[0].strip()
    return json.loads(t)

def parse_response(text: str, row_id) -> dict:
    try:
        p = extract_json(text)
        return {"row_id": row_id, "parsed_ok": True,
                **{k: p.get(k) for k in OUT_KEYS}, "raw_response": text}
    except Exception as e:
        log.warning(f"Parse error row {row_id}: {e}")
        return {"row_id": row_id, "parsed_ok": False,
                **{k: None for k in OUT_KEYS},
                "raw_response": text, "parse_error": str(e)}

# ── Load data ─────────────────────────────────────────────────────────────────
df = (pd.read_csv(INPUT_FILE) if INPUT_FILE.endswith(".csv")
      else pd.read_excel(INPUT_FILE, sheet_name=INPUT_SHEET))
if MAX_ROWS:
    df = df.head(MAX_ROWS)
log.info(f"Loaded {len(df)} rows from {INPUT_FILE}")

prior_df = (pd.read_excel(PRIOR_RESULTS_FILE, sheet_name="all_outputs")
            if PRIOR_RESULTS_FILE else None)

# ── Annotate ──────────────────────────────────────────────────────────────────
results = []
for _, row in df.iterrows():
    rid = row[ROW_ID]
    ctx = None
    if prior_df is not None and PRIOR_CONTEXT_COL:
        match = prior_df[prior_df["row_id"] == rid]
        if not match.empty:
            ctx = str(match.iloc[0].get(PRIOR_CONTEXT_COL, ""))

    prompt = build_prompt(row.to_dict(), ctx)
    result = None
    for attempt in range(MAX_RETRIES):
        try:
            raw    = call_llm(TASK_INSTRUCTIONS, prompt)
            result = parse_response(raw, rid)
            log.info(f"Row {rid}: {result.get(OUT_KEYS[0])} "
                     f"[{result.get('confidence', '?')}]  ok={result['parsed_ok']}")
            break
        except Exception as e:
            log.error(f"Row {rid} attempt {attempt+1}/{MAX_RETRIES}: {e}")
            if attempt == MAX_RETRIES - 1:
                result = {"row_id": rid, "parsed_ok": False,
                          **{k: None for k in OUT_KEYS},
                          "raw_response": "", "parse_error": str(e)}
    results.append(result)

# ── Merge & export ────────────────────────────────────────────────────────────
rdf   = pd.DataFrame(results)
final = df.merge(rdf, left_on=ROW_ID, right_on="row_id", how="left")

rev_cols = list(df.columns) + [k for k in OUT_KEYS if k in final.columns]
review   = final[[c for c in rev_cols if c in final.columns]]

with pd.ExcelWriter(OUTPUT_FILE, engine="openpyxl") as w:
    review.to_excel(w, sheet_name="review_output", index=False)
    final.to_excel(w,  sheet_name="all_outputs",   index=False)

ok  = int(rdf["parsed_ok"].sum())
low = int((rdf.get("confidence", pd.Series(dtype=str)) == "Low").sum())
print(f"\n✓ {OUTPUT_FILE}")
print(f"  Rows: {len(rdf)}  |  Parsed OK: {ok}  |  Low confidence: {low}")
```

---

## Reference: Batch Submission Script

### Anthropic (Message Batches API)

```python
#!/usr/bin/env python3
"""Batch submission — Anthropic. Task: {task_name}"""
import os, json
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv
import anthropic

load_dotenv()

# ── Same config block as sync script ─────────────────────────────────────────
# (PROVIDER, MODEL, INPUT_FILE, ROW_ID, IN_COLS, OUT_KEYS, TASK_INSTRUCTIONS,
#  PRIOR_RESULTS_FILE, PRIOR_CONTEXT_COL — same as sync script)
# Set MAX_ROWS = None for full dataset

# (include build_prompt, extract_json helpers from sync script)

# ── Load data ─────────────────────────────────────────────────────────────────
df = (pd.read_csv(INPUT_FILE) if INPUT_FILE.endswith(".csv")
      else pd.read_excel(INPUT_FILE, sheet_name=INPUT_SHEET))
if MAX_ROWS:
    df = df.head(MAX_ROWS)

prior_df = (pd.read_excel(PRIOR_RESULTS_FILE, sheet_name="all_outputs")
            if PRIOR_RESULTS_FILE else None)

# ── Build requests ────────────────────────────────────────────────────────────
client   = anthropic.Anthropic()
requests = []
for _, row in df.iterrows():
    rid = row[ROW_ID]
    ctx = None
    if prior_df is not None and PRIOR_CONTEXT_COL:
        match = prior_df[prior_df["row_id"] == rid]
        if not match.empty:
            ctx = str(match.iloc[0].get(PRIOR_CONTEXT_COL, ""))
    prompt = build_prompt(row.to_dict(), ctx)
    requests.append({
        "custom_id": f"row-{rid}",
        "params": {
            "model": MODEL,
            "max_tokens": MAX_TOKENS,
            "system": TASK_INSTRUCTIONS,
            "messages": [{"role": "user", "content": prompt}],
        },
    })

# ── Submit ────────────────────────────────────────────────────────────────────
batch = client.messages.batches.create(requests=requests)
state = {"batch_id": batch.id, "provider": "anthropic",
         "task": "{task_name}", "input_file": INPUT_FILE,
         "output_file": OUTPUT_FILE}

Path(OUTPUT_DIR).mkdir(exist_ok=True)
state_file = f"{OUTPUT_DIR}/.batch_{task_slug}_anthropic.json"
Path(state_file).write_text(json.dumps(state, indent=2))

print(f"✓ Batch submitted:  {batch.id}")
print(f"  Requests:         {len(requests)}")
print(f"  Status:           {batch.processing_status}")
print(f"  State saved to:   {state_file}")
print(f"\nRun /annotate run to poll for results.")
```

### OpenAI (Batch API)

```python
#!/usr/bin/env python3
"""Batch submission — OpenAI. Task: {task_name}"""
import os, json, tempfile
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()

# ── Same config block + helpers as sync script ────────────────────────────────

# ── Load data ─────────────────────────────────────────────────────────────────
df = (pd.read_csv(INPUT_FILE) if INPUT_FILE.endswith(".csv")
      else pd.read_excel(INPUT_FILE, sheet_name=INPUT_SHEET))
if MAX_ROWS:
    df = df.head(MAX_ROWS)

prior_df = (pd.read_excel(PRIOR_RESULTS_FILE, sheet_name="all_outputs")
            if PRIOR_RESULTS_FILE else None)

# ── Build JSONL ───────────────────────────────────────────────────────────────
client = OpenAI()
lines  = []
for _, row in df.iterrows():
    rid = row[ROW_ID]
    ctx = None
    if prior_df is not None and PRIOR_CONTEXT_COL:
        match = prior_df[prior_df["row_id"] == rid]
        if not match.empty:
            ctx = str(match.iloc[0].get(PRIOR_CONTEXT_COL, ""))
    prompt = build_prompt(row.to_dict(), ctx)
    lines.append(json.dumps({
        "custom_id": f"row-{rid}",
        "method": "POST",
        "url": "/v1/chat/completions",
        "body": {
            "model": MODEL, "max_tokens": MAX_TOKENS, "temperature": TEMPERATURE,
            "messages": [{"role": "system", "content": TASK_INSTRUCTIONS},
                         {"role": "user",   "content": prompt}],
        },
    }))

with tempfile.NamedTemporaryFile(mode="w", suffix=".jsonl",
                                  delete=False) as f:
    f.write("\n".join(lines))
    jsonl_path = f.name

# ── Submit ────────────────────────────────────────────────────────────────────
with open(jsonl_path, "rb") as f:
    batch_file = client.files.create(file=f, purpose="batch")

batch = client.batches.create(
    input_file_id=batch_file.id,
    endpoint="/v1/chat/completions",
    completion_window="24h",
)

state = {"batch_id": batch.id, "provider": "openai",
         "task": "{task_name}", "input_file": INPUT_FILE,
         "output_file": OUTPUT_FILE}

Path(OUTPUT_DIR).mkdir(exist_ok=True)
state_file = f"{OUTPUT_DIR}/.batch_{task_slug}_openai.json"
Path(state_file).write_text(json.dumps(state, indent=2))

print(f"✓ Batch submitted:  {batch.id}")
print(f"  Requests:         {len(lines)}")
print(f"  Status:           {batch.status}")
print(f"  State saved to:   {state_file}")
```

---

## Reference: Batch Poll & Download Script

### Anthropic

```python
#!/usr/bin/env python3
"""Poll and download Anthropic batch results."""
import json, time
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv
import anthropic

load_dotenv()
client = anthropic.Anthropic()

STATE_FILE = "{state_file}"   # path to .batch_*.json
POLL_INTERVAL = 30            # seconds between status checks

state = json.loads(Path(STATE_FILE).read_text())
batch_id = state["batch_id"]

print(f"Polling batch {batch_id} …")
while True:
    batch = client.messages.batches.retrieve(batch_id)
    counts = batch.request_counts
    print(f"  Status: {batch.processing_status}  "
          f"(processing={counts.processing}, "
          f"succeeded={counts.succeeded}, errored={counts.errored})")
    if batch.processing_status == "ended":
        break
    time.sleep(POLL_INTERVAL)

# ── Download results ──────────────────────────────────────────────────────────
results = []
for item in client.messages.batches.results(batch_id):
    rid = item.custom_id.replace("row-", "")
    if item.result.type == "succeeded":
        text = item.result.message.content[0].text
        parsed = parse_response(text, rid)   # reuse helper from sync script
    else:
        parsed = {"row_id": rid, "parsed_ok": False,
                  **{k: None for k in OUT_KEYS},
                  "raw_response": "", "parse_error": str(item.result)}
    results.append(parsed)

# ── Merge & export (same as sync script tail) ─────────────────────────────────
# … (load df, merge, write Excel sheets as in sync script)
print(f"\n✓ Batch complete. {len(results)} results downloaded.")
```

### OpenAI

```python
#!/usr/bin/env python3
"""Poll and download OpenAI batch results."""
import json, time
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()
client = OpenAI()

STATE_FILE    = "{state_file}"
POLL_INTERVAL = 30

state    = json.loads(Path(STATE_FILE).read_text())
batch_id = state["batch_id"]

print(f"Polling batch {batch_id} …")
while True:
    batch = client.batches.retrieve(batch_id)
    print(f"  Status: {batch.status}  "
          f"(completed={batch.request_counts.completed}, "
          f"failed={batch.request_counts.failed})")
    if batch.status in ("completed", "failed", "cancelled", "expired"):
        break
    time.sleep(POLL_INTERVAL)

if batch.status != "completed":
    print(f"Batch ended with status: {batch.status}")
    raise SystemExit(1)

# ── Download ──────────────────────────────────────────────────────────────────
output_file = client.files.content(batch.output_file_id)
results = []
for line in output_file.text.splitlines():
    item = json.loads(line)
    rid  = item["custom_id"].replace("row-", "")
    if item["response"]["status_code"] == 200:
        text   = item["response"]["body"]["choices"][0]["message"]["content"]
        parsed = parse_response(text, rid)
    else:
        parsed = {"row_id": rid, "parsed_ok": False,
                  **{k: None for k in OUT_KEYS},
                  "parse_error": str(item["response"])}
    results.append(parsed)

# ── Merge & export ────────────────────────────────────────────────────────────
# … (same as sync script tail)
print(f"\n✓ Batch complete. {len(results)} results downloaded.")
```

---

## Reference: Validation Script

The validation script follows the same structure as the sync annotation
script, but uses a different system prompt and set of output keys.

**Output keys for validation:** `agreement`, `suggested_label`, `confidence`, `critique`

**System prompt for the validator:**

```
You are a second reviewer for a data annotation task. Your job is to
independently assess whether the first-pass annotation is correct.

Review the task specification, the original row data, and the first-pass
annotation below. Make your own judgment based on the source data.

{full_spec_content}
```

**User prompt per row (build_validation_prompt):**

```python
def build_validation_prompt(row: dict, first_label: str,
                             first_confidence: str, first_rationale: str,
                             in_cols: list) -> str:
    lines = ["ORIGINAL ROW DATA:"]
    lines += [f"  {c}: {row.get(c, 'N/A')}" for c in in_cols]
    lines += [
        "",
        "FIRST-PASS ANNOTATION:",
        f"  Label:      {first_label}",
        f"  Confidence: {first_confidence}",
        f"  Rationale:  {first_rationale}",
        "",
        "Do you agree with this annotation?",
        "",
        'Return JSON: {"agreement": "agree"|"disagree", '
        '"suggested_label": "<label>", "confidence": "High"|"Medium"|"Low", '
        '"critique": "<1-2 sentences>"}',
    ]
    return "\n".join(lines)
```

When writing the validation script, use batch mode by default for >50 rows.
Follow the same batch submission + poll patterns above, substituting
the validation prompt and output keys.

---

## Reference: Dependency Check

Always run this before generating or executing any script:

```bash
python -c "
import sys
missing = []
for pkg in ['anthropic', 'openai', 'pandas', 'openpyxl', 'dotenv']:
    try:
        __import__(pkg)
    except ImportError:
        missing.append(pkg)
if missing:
    print('MISSING: ' + ' '.join(missing))
    sys.exit(1)
else:
    print('OK')
"
```

If any are missing, install with:
```bash
pip install anthropic openai pandas openpyxl python-dotenv --quiet
```

---

## Notes

- **Never treat LLM output as final.** The workflow is designed to
  support human review, not replace it. Always export results in a
  format humans can audit and override.

- **Spec files are the source of truth.** If annotations look wrong,
  the first fix is always to improve the spec. Code changes are rarely needed.

- **Batch jobs may take minutes to hours.** Anthropic typically processes
  Message Batches within a few minutes for small datasets; OpenAI Batch
  API window is up to 24 hours. Always save the batch state file so jobs
  can be resumed across sessions.

- **Chained tasks:** When task 2 uses output from task 1, pass the task 1
  results file as `PRIOR_RESULTS_FILE` in the task 2 script. The prior
  rationale is supporting context — it must not override the primary
  input fields in the task 2 prompt.
