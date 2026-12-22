# CareerPortal Phase 3 Checklist

Updated: 2026-12-22

## Module 46 — In-App Notification Center

- [x] Persist recipient, title, message, type, related entity, read status, and timestamps.
- [x] Provide authenticated pagination and unread count.
- [x] Provide owner-scoped mark-read, mark-all-read, delete-one, and clear-all APIs.
- [x] Add Flutter notification center with unread badge, read styling, pagination, loading/empty/error states, and clear/read actions.
- [x] Verify ownership, counts, read operations, deletion paths, and API mapping.

## Module 45 — Application Status Notification

- [x] Create in-app notifications in the existing transactional status/history flow.
- [x] Include initial application, admin status changes, and withdrawal events.
- [x] Deduplicate using the persisted application history event ID.
- [x] Provide application related-entity type and ID for deep links.
- [x] Mark notifications read and open application history from Flutter.
- [x] Handle missing/unsupported deep-link data and verify valid navigation.

## Module 44 — Job Alert Subscriptions

- [x] Add candidate-owned alert preferences for keywords, title, location, job type, experience, and skills.
- [x] Add list/create/update/activate/deactivate/delete endpoints with owner checks.
- [x] Timestamp job publication and index status/publication time.
- [x] Match newly published jobs in a scheduled, paged worker with alert and candidate locking.
- [x] Deduplicate job notifications per candidate/job through Module 46.
- [x] Reset the processing cursor when a paused alert is reactivated.
- [x] Add Flutter create/edit/list/activate/deactivate/delete UI with real API calls.
- [x] Verify filter matching, scheduled processing, duplicate prevention, and Flutter API mapping.

## Database and API integration

- [x] Add notification, job alert, and alert skill tables through the project's existing Hibernate schema update.
- [x] Keep application notification creation in the Module 43 status history transaction.
- [x] Keep all notification delivery in-app; no SMTP or FCM integration.
- [ ] Run a smoke test against live PostgreSQL; automated tests use H2.

## Test results

- [x] `mvn test` — 137 passed, 0 failures, 0 errors.
- [x] `flutter test` — 56 passed.
- [x] Scoped Dart analysis — 0 warnings/errors; 5 informational Flutter Material import deprecation notices.
- [x] Notification deep-link widget test — marks read and navigates to application history.
- [x] Job alert repository mapping tests — list response and request serialization.
- [x] H2 integration test — status history/notification transaction and repeated alert processing deduplication.

Phase 3 only was implemented. Module 47 and Phase 4 were not started. No commit, push, merge, or publish was performed.
