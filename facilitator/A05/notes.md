# A05 notes (facilitator)
Looking for: transitions in one place; maker-checker both in the function and as a CHECK; partial unique index for "one active run"; users cannot write status/prepared_by; frozen rows enforced by trigger.
Common mistakes: letting any member advance; comparing the approver to the wrong column; a plain unique constraint (cancelled runs block forever); allowing update on approved rows for "notes"; forgetting to lock the row (two approvals racing).
Ask: "What if only one admin exists?" (the system blocks: needs two) "How does a correction after posting work?" (reversal run, never edit) "What does posting call in Ledger?" (idempotent post_journal, see A03)
