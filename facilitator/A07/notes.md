# A07 notes (facilitator)
Looking for: RLS on the personal-data table; a *definer-style* view (the default) filtered by membership, NOT `security_invoker` (that would apply the recruiter-only policy and show members nothing); exactly three exposed columns; transitions as an allow-list; append-only history by trigger.
Common mistakes: a `security_invoker` view that returns empty; leaking `full_name` or phone in the view; masking in the app instead of the database; a deny-list of transitions; history written by the client; forgetting the view must also filter by organization (views bypass RLS of the owner).
Ask: "Why does the view not need the recruiter role?" "What if masking rules differ for India (DPDP) and the US?" "How would you handle a deletion request?"
