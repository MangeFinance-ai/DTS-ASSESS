# A08 — Documents only their owner can open (Documents)

**Time box:** 75 minutes · **Services practised:** documents, learning (document-style records) · **Skills:** versioning, safe storage paths, self-only access

## Situation
HR publishes payslips and tax forms for employees. The file itself lives in protected storage; the database holds the record. An employee sees **only their own published** documents. A published document never changes: a correction is a new version.

## You are given
`tasks/A08/given.sql`: organizations, memberships, role assignments and employees. The role `HR` exists. Do not change it.

## You build (`solution/A08.sql`)
1. `a08.employee_document`: `id`, `organization_id`, `employee_id` (must belong to the organization), `doc_type text`, `version int`, `storage_path text`, `sha256 text` (64 lowercase hex characters), `status` (`published` | `withdrawn`), `created_by`, `created_at`. One row per (employee, doc type, version).
2. Visibility: an employee reads their own **published** documents only. `HR` in the organization reads everything in it (including withdrawn). Nobody else reads anything.
3. `a08.publish_document(p_employee uuid, p_doc_type text, p_path text, p_sha256 text) returns int`: `HR` only. Returns the version number.
   - The first publish is version 1; a different file is the next version.
   - **Idempotent:** if the newest version of that document has the same `sha256`, return that version and add nothing.
   - The path is safe: it must start with `<organization id>/`, must not start with `/`, must not contain `..` or backslashes.
   - The checksum must be valid.
4. `a08.withdraw_document(p_id uuid)`: `HR` only; `published → withdrawn`. That is the **only** change a document can ever have. Documents are never deleted.
5. App users cannot insert, update or delete the table directly; they use the functions. The app role is `authenticated`.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover self-only access, HR access, versioning and idempotency, path and checksum validation, withdrawal, immutability, and other organizations.
