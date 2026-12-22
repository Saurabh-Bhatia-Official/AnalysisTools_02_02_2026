# CareerPortal Phase 4 Checklist

Updated: 2026-12-22

## Module 27 — Similar & Trending Jobs

- [x] Add candidate-only recommendation, similar-job, and trending APIs.
- [x] Score recommendations by normalized exact required-skill matches and sort by relevance.
- [x] Score similar jobs with required-skill Jaccard overlap and candidate skill fit.
- [x] Exclude unavailable, moderated, expired, saved, and previously applied jobs from recommendations and similar results.
- [x] Count non-withdrawn applications from a bounded 1–90 day trending window.
- [x] Add backend pagination and stable ranking; wire real Flutter APIs and loading, empty, error, and retry states.
- [x] Add recommended and trending sections to job discovery and similar jobs to job details.

## Module 50 — Moderation & User Management

- [x] Add paginated administrator user/job search with role, status, and moderation filters.
- [x] Add activate/suspend and role assignment endpoints with active-admin checks.
- [x] Add approve/reject/deactivate/suspend job moderation with row locking.
- [x] Block suspended accounts at login and JWT authentication; increment token version on account status or role changes.
- [x] Prevent self-suspension/role changes and preserve an active administrator.
- [x] Store administrator actor, action, target, old/new values, details, and timestamp in an audit table.
- [x] Add admin-only Flutter routes, user management, search/filter/pagination, confirmation dialogs, and job moderation actions.

## Database and API integration

- [x] Add account and job moderation status columns, job expiry, supporting indexes, and administrator audit records using the existing Hibernate schema update.
- [x] Connect Flutter repositories to all recommendation, trending, user moderation, and job moderation endpoints.
- [ ] Run a smoke test against live PostgreSQL; automated backend tests use H2.
- [x] Verify H2 trending query filters, administrator audit persistence, and backend admin authorization.
- [x] Verify Flutter endpoint paths, filters, mutation bodies, and nested discovery response mappings.

## Test results

- [x] `mvn test` — 148 passed, 0 failures, 0 errors.
- [x] `flutter test` — 58 passed.
- [x] Full Dart analysis — 0 warnings/errors; 55 informational Flutter Material import deprecation notices.
- [x] `git diff --check` — no whitespace errors; Git reported existing LF-to-CRLF warnings on unrelated working-copy files.

Phase 4 only was implemented. No Git commit, push, merge, or publish was performed.
