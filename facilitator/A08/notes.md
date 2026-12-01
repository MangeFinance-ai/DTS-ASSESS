# A08 notes (facilitator)
Looking for: two SELECT policies (self-published OR HR); every write through definer functions; path validation as an allow-list (prefix) not just a deny-list; idempotency on checksum of the *latest* version; trigger permitting only published → withdrawn.
Common mistakes: letting the employee see withdrawn files; version computed with `count(*)` (breaks after deletes/races); validating `..` only; uppercase hex accepted; unlocked version assignment (two HR users publishing at once); storing the file bytes in the database.
Ask: "How would you serve the file without exposing the path?" (short-lived signed URL after an access check) "Why a checksum?" "What changes for a US W-2 vs an India Form 16?"
