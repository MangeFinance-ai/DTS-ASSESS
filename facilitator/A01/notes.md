# A01 notes (facilitator)
Looking for: user from `auth.uid()` only; membership required AND grant; FULL_ACCESS ≠ APPROVE; fixed `search_path`; revoke from public; policies on all four operations; fails closed.
Common mistakes: trusting a user-id argument; forgetting membership (role row alone is not enough); `FULL_ACCESS` covering APPROVE; DEFINER without `search_path`; granting `anon`; UPDATE policy with USING but no WITH CHECK.
Ask: "What happens if two roles overlap?" "Why SECURITY DEFINER here, and what could go wrong?" "How would you test cross-tenant on a real service?"
Stretch (spoken): how would this change with row/field scopes tied to a specific assignment?
