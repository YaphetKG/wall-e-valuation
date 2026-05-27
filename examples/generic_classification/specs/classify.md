# Annotation Task Spec: Generic Classification

## Task Description

For each row, review the provided input fields and assign the most
appropriate category label from the allowed list.

Use only the information in the provided fields. Do not use outside knowledge
or make assumptions beyond what the text contains.


## Row Identifier

The `id` column is used as the unique row identifier.


## Input Fields

- `title` — short title or name of the item
- `description` — longer descriptive text (may be empty)


## Allowed Labels

The model must choose exactly one label for the `category` output field.

- `Category A`
  - [Define when this applies]

- `Category B`
  - [Define when this applies]

- `Category C`
  - [Define when this applies]

- `Unclear`
  - Use when evidence is insufficient to assign any other label with confidence.


## Confidence Rules

- `High`
  - The input fields provide clear, unambiguous evidence for the selected label.

- `Medium`
  - Evidence points toward the label but there is some ambiguity.

- `Low`
  - Evidence is weak, vague, missing, or conflicting. Row should be reviewed by a human.


## Output Schema

```json
{
  "category": "<one of the allowed labels above>",
  "confidence": "High | Medium | Low",
  "rationale": "<short explanation based only on the provided fields>"
}
```

Output raw JSON only. No markdown fences. No surrounding text.


## Human Review Triggers

- Confidence is `Low`
- Label is `Unclear`
