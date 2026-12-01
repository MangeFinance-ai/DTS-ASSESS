# A03 notes (facilitator)
Looking for: balance check in the function AND constraints on lines; idempotency key unique per organization with return-existing behaviour; period and account ownership validated; immutability by trigger (applies to superusers too); no direct writes for app users; one reversal only (partial unique index).
Common mistakes: comparing floats; idempotency by "select then insert" without the unique constraint; updating an existing journal to fix it; allowing a reversal into a closed period; forgetting that lines can name another tenant's account.
Ask: "What if the same key arrives with a different payload?" (reference returns the original; discuss raising instead) "What about two reversals racing?" "Where do foreign-currency journals go?"
