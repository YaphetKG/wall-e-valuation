# Annotation Task Spec: Publication Type Classification

## Task Description

For each publication row, review the `Title` and `Abstract` and classify
what type of article it appears to be.

Use only the title and abstract provided. Do not use outside knowledge,
look up the publication, or make assumptions beyond the available text.
If the abstract is missing or very short, rely on the title alone and
assign Low confidence.


## Row Identifier

The `PMID` column is used as the unique row identifier so every result
can be traced back to the original publication record.


## Input Fields

The model receives the following fields for each row:

- `Title` — the publication title
- `Abstract` — the publication abstract (may be empty)


## Allowed Labels

The model must choose exactly one label from the following list for the
`publication_type` output field.

- `Original Research Article`
  - Reports new research findings, often based on collected or analyzed data,
    experiments, observations, surveys, interviews, clinical data, or secondary
    analysis.

- `Review Article`
  - Summarizes and synthesizes existing literature on a topic without presenting
    a formal systematic review or meta-analysis.

- `Clinical Case Report`
  - Describes one or more patient cases, usually highlighting a unique diagnosis,
    treatment, presentation, or clinical insight.

- `Research Design and Methods`
  - Focuses on study design, protocol development, methodology, tool development,
    measurement approach, or analytic methods rather than reporting primary findings.

- `Opinion Piece`
  - Presents commentary, perspective, interpretation, or argument from the authors
    rather than reporting new empirical findings.

- `Clinical Practice Guidelines`
  - Provides evidence-based recommendations for clinical care, diagnosis, treatment,
    or practice.

- `Systematic Review and Meta-Analysis`
  - Uses a formal, structured process to identify, evaluate, and synthesize multiple
    studies. May include statistical pooling of results.

- `Letter`
  - Short communication, response, comment, or brief academic discussion. May respond
    to a previously published article.

- `N/A`
  - Use when none of the listed publication types clearly applies, or when the title
    and abstract provide no meaningful content to classify.


## Confidence Rules

- `High`
  - The title and abstract provide clear, direct evidence for the selected publication
    type. The article structure or stated purpose strongly matches one category.

- `Medium`
  - The title and abstract provide some evidence for the selected publication type,
    but there is minor ambiguity. More than one category may be plausible, but one
    category appears more likely.

- `Low`
  - The title and abstract provide limited, vague, missing, or conflicting evidence.
    The publication type is difficult to determine and should be reviewed by a human.


## Output Schema

For each row, return a JSON object with exactly these keys and no others:

```json
{
  "publication_type": "<one of the allowed labels above>",
  "confidence": "High | Medium | Low",
  "rationale": "<short explanation based only on the title and abstract>"
}
```

Output raw JSON only. Do not wrap in markdown code fences. Do not include
any text before or after the JSON object.


## Human Review Triggers

Flag a row for human review when any of the following apply:

- Confidence is `Low`
- Label is `N/A`
- Abstract is missing or fewer than 30 characters
