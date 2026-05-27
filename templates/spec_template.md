# Annotation Task Spec: [Task Name]

<!--
  This file defines the task the LLM performs on each row of your dataset.
  The /annotate skill reads this file at runtime — editing it changes model
  behavior immediately without touching any code.

  Fill in every section. Delete comments when done.
-->

## Task Description

<!--
  Describe what the model should do for each row.
  Be explicit about:
  - The goal of this annotation
  - What evidence the model should look for in the input fields
  - What the model should NOT do (e.g., use outside knowledge, guess beyond the text)
-->

[Describe the annotation task here.]


## Row Identifier

The `[COLUMN_NAME]` column is used as the unique row identifier so every
result can be traced back to the original record.


## Input Fields

The model receives the following fields for each row:

- `Column1` — [describe what this field contains]
- `Column2` — [describe what this field contains]

<!--
  Only list columns the model actually needs. Fewer columns = cleaner prompts.
-->


## Allowed Labels

The model must choose exactly one label from the following list for
the `[output_field_name]` output field.

- `Label One`
  - [When to use this label]
  - Example signals: [phrases, patterns, or characteristics that indicate this label]

- `Label Two`
  - [When to use this label]
  - Example signals: [phrases, patterns, or characteristics that indicate this label]

- `Label Three`
  - [When to use this label]

- `Unclear`
  - Use when evidence is insufficient, missing, vague, or conflicting and
    no other label can be applied with reasonable confidence.

<!--
  Tips:
  - Define each label precisely enough that two humans would assign the same one.
  - Include an "Unclear" or "N/A" escape valve for genuinely ambiguous rows.
  - Keep the list short — 4–9 labels is a good range.
-->


## Confidence Rules

The model must assign one of the following confidence levels:

- `High`
  - The input fields provide clear, direct evidence for the selected label.
  - [Add any task-specific high-confidence criteria]

- `Medium`
  - The input fields provide some evidence but there is minor ambiguity.
  - More than one label may be plausible, but one is clearly more likely.
  - [Add any task-specific medium-confidence criteria]

- `Low`
  - Evidence is weak, missing, vague, or conflicting.
  - The selected label is uncertain and should be reviewed by a human.
  - [Add any task-specific low-confidence criteria]


## Output Schema

For each row, return a JSON object with exactly these keys and no others:

```json
{
  "[output_field_name]": "<one of the allowed labels above>",
  "confidence": "High | Medium | Low",
  "rationale": "<short explanation based only on the provided input fields>"
}
```

Rules:
- Output raw JSON only. Do not wrap in markdown code fences.
- Do not include any text before or after the JSON object.
- `rationale` must be grounded only in the provided input fields — no outside knowledge.
- `rationale` should be 1–3 sentences.


## Context From Prior Task (optional)

<!--
  Remove this section if this is a standalone (non-chained) task.

  If this task runs after another task in the pipeline, you can include
  that task's output as supporting context. Specify the task name and the
  field to include.
-->

- Include `rationale` from task `[prior_task_name]` as supporting context.
- Treat prior context as supplementary — it must not override evidence
  in the primary input fields.


## Human Review Triggers

Flag a row for human review when any of the following apply:

- Confidence is `Low`
- Label is `Unclear`
- [Add any task-specific trigger conditions here]
