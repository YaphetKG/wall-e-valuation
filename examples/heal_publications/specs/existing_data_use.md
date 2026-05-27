# Annotation Task Spec: Existing Data Use Classification

## Task Description

This task runs after the Publication Type Classification task.

For each publication row, review the `Title`, `Abstract`, and the
`publication_type_rationale` from the prior task to determine whether
the publication appears to use a pre-existing dataset, database, registry,
repository, cohort, trial dataset, electronic health record dataset, survey
dataset, or another pre-existing data source for analysis.

**Existing data use** means the study appears to analyze data that had already
been collected before this publication's analysis began, rather than collecting
new original data specifically for the study.

Treat the title and abstract as the primary evidence. The prior task's rationale
may be used as supporting context but must not override what the title and abstract
actually say.


## Row Identifier

The `PMID` column is used as the unique row identifier.


## Input Fields

The model receives the following fields for each row:

- `Title` — the publication title
- `Abstract` — the publication abstract (may be empty)


## Allowed Labels

The model must choose exactly one label from the following list for the
`existing_data_use_label` output field.

- `Likely used existing data`
  - The title or abstract clearly indicates use of a pre-existing dataset,
    database, registry, repository, cohort, trial dataset, electronic health
    records, claims data, publicly available dataset, or secondary analysis.
  - Strong signal phrases: "secondary analysis," "retrospective database study,"
    "registry data," "electronic health records," "claims data," "publicly
    available dataset," or the name of a known existing dataset.

- `Possibly used existing data`
  - The title or abstract suggests possible use of pre-existing data, but the
    evidence is not fully clear. The study may mention a cohort, database,
    records, registry, or previously collected source, but it is ambiguous
    whether the authors collected the data themselves or reused existing data.

- `Likely collected original data`
  - The title or abstract suggests the study collected new data directly for
    this research. Example signals: recruitment, interviews, surveys, experiments,
    clinical assessments, participant enrollment, biological sample collection,
    or prospective data collection performed as part of the study.

- `Unclear`
  - The title and abstract do not provide enough information to determine whether
    the study used existing data or collected original data. Use when evidence is
    missing, vague, or conflicting.


## Confidence Rules

- `High`
  - The title and abstract provide clear, direct evidence for the selected label.

- `Medium`
  - The title and abstract provide some evidence but there is some ambiguity.
    More than one label may be plausible.

- `Low`
  - Evidence is weak, vague, missing, or conflicting. The label is uncertain
    and the row should be reviewed by a human.


## Output Schema

For each row, return a JSON object with exactly these keys and no others:

```json
{
  "existing_data_use_label": "<one of the allowed labels above>",
  "confidence": "High | Medium | Low",
  "rationale": "<short explanation based on the title, abstract, and prior rationale>"
}
```

Output raw JSON only. Do not wrap in markdown code fences.


## Context From Prior Task

- Include `rationale` from task `publication_type` as supporting context under
  the key `publication_type_rationale`.
- Treat this prior rationale as supplementary context only — it must not override
  evidence in the title and abstract.


## Human Review Triggers

Flag a row for human review when any of the following apply:

- Confidence is `Low`
- Label is `Unclear`
- Label is `Possibly used existing data` (boundary case — worth a human check)
