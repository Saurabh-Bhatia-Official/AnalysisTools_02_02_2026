# CareerPortal Phase 2 Checklist

Updated: 2026-12-22

## Module 43 — Application History and Audit Log

- [x] Record the initial `null → APPLIED` event when a candidate applies.
- [x] Record every actual admin status change and candidate withdrawal without replacing earlier rows.
- [x] Store application ID, previous/new status, authenticated actor, timestamp, and resume record version ID/upload timestamp when available.
- [x] Create history rows transactionally with application status changes.
- [x] Restrict candidate history reads to the owner and admin reads to the job owner.
- [x] Add `GET /api/applications/{applicationId}/history` and connect it to Flutter.
- [x] Add a Flutter history timeline with loading, empty, and error/retry states.
- [x] Verify service ownership checks, controller authorization, response mapping, and H2 persistence.

## Module 42 — Application Withdrawal

- [x] Add `WITHDRAWN` to the existing application status enum.
- [x] Add `PATCH /api/applications/{applicationId}/withdraw` for authenticated application owners with the candidate role.
- [x] Lock the application row during withdrawal and status updates.
- [x] Reject duplicate withdrawal and withdrawal from `ACCEPTED` or `REJECTED` applications with 409.
- [x] Prevent admins from setting `WITHDRAWN` or reopening a withdrawn application through the status endpoint.
- [x] Record withdrawal in Module 43 history in the same transaction.
- [x] Add a Flutter confirmation dialog, duplicate-submit guard, API call, success/error message, and provider refresh.
- [x] Verify successful, duplicate, unauthorized, and final-state behavior.

## Database and integration

- [x] Add the JPA `application_status_history` entity and repository; schema is managed by the existing Hibernate `ddl-auto=update` configuration.
- [x] Verify entity persistence and relations in the Spring test context using H2.
- [x] Verify Flutter requests and response mapping for the history and withdrawal routes.
- [ ] Run a smoke test against a live PostgreSQL database before deployment; the full automated suite uses H2.
- [ ] Supply PostgreSQL credentials through protected deployment configuration; local `application.properties` is not production secret management.

## Test results

- [x] `mvn test` — 125 passed, 0 failures, 0 errors.
- [x] `flutter test` — 53 passed.
- [x] Scoped Dart analysis — 0 warnings/errors; 6 info-level Flutter Material import deprecation notices.
- [x] `git diff --check` — no whitespace errors.

Phase 2 only was implemented. No Phase 3 or Phase 4 work, commit, push, merge, or publish was performed.
