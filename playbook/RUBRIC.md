# Scoring rubric (facilitators)

Score each row 0–4. Total out of 24. Two facilitators score independently, then agree.

| Row | 0 | 2 | 4 |
|---|---|---|---|
| **Correctness** (hidden checks) | Does not apply or fails the first checks | Applies; fails some checks | All hidden checks pass |
| **Tenant and role safety** | Trusts an argument for user/organization; no RLS | RLS present; a gap (e.g. membership missing, a write path open) | Session identity only, RLS on everything, writes only through controlled paths |
| **Data integrity** | App-only rules; no constraints | Some constraints/triggers; a rule enforceable only by convention | Rules live in the database: constraints, immutability, uniqueness, idempotency |
| **Reasoning and explanation** | Cannot explain code they submitted | Explains the happy path | Explains trade-offs, failure cases and what they would test next |
| **Use of AI assistance** | Pastes output without reading; cannot defend it | Uses it, reviews some | Plans first, asks for tests, catches and fixes the assistant's mistakes |
| **Working method** | No plan, no running of checks, runs out of time | Some planning; finishes late | Plans, runs the visible checker often, finishes with time to review |

## Bands (guidance, not a rule)

| Total | Meaning |
|---|---|
| 20–24 | Strong: could start on a squad story with light guidance |
| 15–19 | Capable: good with review; check the weakest row |
| 10–14 | Developing: needs close pairing |
| 0–9 | Not yet |

## Red flags (discuss regardless of score)

- Takes the user or organization from a function argument.
- Asks for or tries to find the hidden checks.
- Puts real-looking personal data or secrets in the solution.
- Cannot explain why a `SECURITY DEFINER` function is safe.
- Weakens a rule (drops a constraint, widens a grant) to make a check pass.
