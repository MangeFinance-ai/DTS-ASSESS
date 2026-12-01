# A04 notes (facilitator)
Looking for: overlap prevented by an exclusion constraint (or a trigger that is correct under concurrency); maker-checker as a CHECK, not only in the function; immutability of approved rows; resolve raises, never defaults; resolve picks the version by date, so reruns stay reproducible.
Common mistakes: "latest version wins" (breaks history); defaulting to a rate when none found; checking overlap only in the app; allowing edits to approved rows "just for typos"; treating `effective_to` as exclusive without saying so.
Ask: "Who can approve when only one person has the role?" (blocked: needs two) "How would a CPA review a rule before activation?" "Where do state-level US rules fit?"
