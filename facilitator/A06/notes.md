# A06 notes (facilitator)
Looking for: visibility by owner/manager/HR in the database; column privileges so status cannot be written; self-approval blocked before role checks; event written in the same transaction as the approval and made idempotent by a unique key; outbox unreachable by app users.
Common mistakes: publishing the event from the app after commit (lost or duplicated events); checking `HR` first so HR can self-approve; letting the owner edit after submit; per-row `select` loops instead of policies; trusting the client for `employee_id`.
Ask: "What if the event consumer fails?" (outbox retries, consumer idempotent) "What if the manager changes after submission?" "Why is only *approved* time sent to payroll?"
