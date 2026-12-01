# A10 notes (facilitator)
Looking for: budget row locked (`for update`) so concurrent calls cannot overspend; calendar-month window in UTC; check-then-insert in one transaction; audit table that structurally cannot hold content; user from the session; append-only log.
Common mistakes: checking the limit in the app; summing all-time usage; `>=` instead of `>` at the limit; a free-text `details` column "for debugging" (that is where prompts leak); letting the caller pass `user_id`; no lock (two calls both pass the check).
Ask: "How would you prove two parallel calls cannot overspend?" (two psql sessions; the second waits on the lock) "Why hash instead of storing the prompt?" "What do you do when the provider reports the real cost later?"
