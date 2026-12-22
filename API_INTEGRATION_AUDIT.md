# Career Portal Frontend/Backend API Integration Audit

**Audit date:** 2026-12-22
**Scope:** Flutter source under `frontend/lib` and Spring Boot source under `backend/src/main`; source review plus automated tests.

## Current status after Phase 4 (Modules 27 and 50)

Flutter repositories contain **65 HTTP call sites**; Spring Boot has **84 HTTP handler mappings**. These include Modules 27 and 50, existing authentication, and Phase 2/3 integration. The no-caller inventory later in this file reflects an earlier Phase 12 baseline and has not been recomputed for newer modules.

- JWT signing key, AI-key encryption key, production CORS, and production Flutter API URL use environment configuration. The local `application.properties` still contains a local PostgreSQL connection configuration; deployments should supply database settings through protected configuration.
- Flutter tokens use platform secure storage, with migration from legacy SharedPreferences. Logout clears local credentials; it does not revoke a stateless JWT.
- Email verification and password recovery are implemented; Google sign-in remains unavailable. `GET /api/health` is a public liveness check, not a database/provider readiness check.
- Candidate-scoped services resolve the authenticated principal and constrain resume, analysis, API-key, application and application-history, profile, progress, interview-history, and resume-builder access by ownership/role.
- Notification reads, counts, read operations, and deletes are scoped to the authenticated recipient. Job alert CRUD is restricted to the candidate role and to alerts owned by that candidate.
- Recommendations, similar jobs, and trending are candidate-only; admin search, role/status changes, and job moderation require an active administrator on the server. Suspended accounts are denied at login and JWT authentication, and account/role changes invalidate old tokens.
- Administrator changes are audit logged in the same transaction. The last active admin and self-account protections are enforced by the backend.
- Application status and job alert notifications are stored in the in-app center only. Email and push notifications are not supported by these Phase 3 modules.
- Backend error responses are consistent for security, validation, and status exceptions; AI-provider failures retain provider-specific details. Flutter rejects malformed successful list/auth payloads.
- Final Phase 4 full suites pass: 148 backend tests and 58 Flutter tests. Full Dart analysis reports 55 info-level Flutter Material import deprecation notices and no warnings or errors.

Modules 46/45/44 and their earlier test totals remain in the Phase 3 follow-up. The Phase 2 follow-up preserves its test totals from the time that work completed.

Earlier Phase 1–12 sections retain implementation history. The final regression section below supersedes their incremental counts, test totals, and historical endpoint findings.

### Current counting method

- Flutter count is repository HTTP invocation sites; dynamic path alternatives are counted once at call-site level.
- Backend count is REST handler mappings annotated with the HTTP mapping annotations, including class-level route prefixes.

## Historical baseline (pre-Phase 1; retained for audit trail)

The following A–H sections record the original audit, not the current implementation. Use the current status above and the Phase 9 follow-up below for present-day counts and findings.

### A. Historical endpoint totals

| Measure | Total |
|---|---:|
| Flutter API call sites / distinct route templates | 28 |
| Spring Boot REST handler mappings | 37 |
| Fully matching frontend APIs | 3 |
| Mismatched/partial frontend API contracts | 7 |
| Frontend API requests with no corresponding backend API | 18 |

## B. Fully matching APIs

| Frontend request | Backend mapping | Result |
|---|---|---|
| `POST /auth/register`, JSON `{name, email, password}` in [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `AuthController`: `POST /api/auth/register` | Compatible. `RegisterRequest` accepts `name`; response `AuthResponse` provides `token` and `user`. Flutter’s `UserProfile` accepts the backend’s `fullName`. |
| `POST /auth/login`, JSON `{email, password}` in [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `AuthController`: `POST /api/auth/login` | Compatible for login; response fields align with `AuthSession`. Backend currently returns no refresh token, which Flutter treats as optional. |
| `DELETE /resumes/{resumeId}` in [resume_repository.dart](frontend/lib/repositories/resume_repository.dart) | `ResumeController`: `DELETE /api/resumes/{resumeId}` | Compatible. Flutter ignores the backend’s success-message body. |

`POST /resumes/upload` is **not** counted as fully matching: its method/path/multipart field match, but the response shape does not.

## C. Mismatched / partial APIs

| Frontend file | Frontend endpoint and method | Backend controller and endpoint | Exact problem | Recommended solution |
|---|---|---|---|---|
| [resume_repository.dart](frontend/lib/repositories/resume_repository.dart) | `GET /resumes` (`fetchResumes`) | `ResumeController`: `GET /api/resumes/history` | No `GET /api/resumes` handler exists. The history handler returns entries with `resumeId`, `fileName`, `fileSize`, `uploadedAt`; Flutter expects `id`, `fileName`, `fileSizeBytes`, and `fileType`. Missing fields become empty/default values in `ResumeDocument`. | Align the client route with the intended list route and normalize/define one resume-list DTO with identifiers and file metadata matching the Flutter model. |
| [resume_repository.dart](frontend/lib/repositories/resume_repository.dart) | `POST /resumes/upload` multipart field `file` | `ResumeController`: `POST /api/resumes/upload` | Request contract matches, but backend returns `{message, resumeId, fileName, uploadedAt}` while `ResumeDocument.fromJson` reads `id`, `fileName`, `fileSizeBytes`, `fileType`, `uploadedAt`. The resulting uploaded item has an empty ID, zero size, and empty type. | Agree on a resume response DTO and use the same JSON property names on both sides (or explicitly map `resumeId` and the available metadata in Flutter). |
| [analysis_repository.dart](frontend/lib/repositories/analysis_repository.dart) | `POST /resumes/{resumeId}/analyze` | `ResumeAnalysisController`: `GET /api/resumes/{resumeId}/analyze` | HTTP method differs. Even if changed to GET, the response is `{resumeId, fileName, skills}`; Flutter expects a persisted analysis with IDs/timestamp, ATS component scores, skills, and insights. Backend’s AI API returns a different `{provider, model, result}` shape. | Decide whether this is heuristic skill extraction or AI ATS analysis, then define one route/method and a response DTO that satisfies the selected UI contract. |
| [job_repository.dart](frontend/lib/repositories/job_repository.dart) | `GET /jobs?q=…&location=…&skills=…` | `JobController`: `GET /api/jobs/search` (`keyword`, `location`, `employmentType`, `experienceLevel`) and `GET /api/jobs/published` | Client path `/jobs` is not mapped. Query names `q` and `skills` are not accepted by search; backend does not expose a `skills` search parameter. Backend `Job` emits `employmentType`, `salaryMin`, `salaryMax`, and `requiredSkills` as a string; `JobListing` expects `jobType`, `salaryRange`, a skills list, and match fields such as `matchPercentage`. | Call the intended search route with supported parameter names and agree on a job-listing DTO. Implement or remove computed match fields explicitly rather than relying on entity serialization. |
| [job_repository.dart](frontend/lib/repositories/job_repository.dart) | `GET /jobs/applied` | `ApplicationController`: `GET /api/applications/my-applications` | The applied-jobs route does not exist. The available endpoint returns `Application` records containing nested candidate/job/status/time, while Flutter parses each item as a flat `JobListing`. | Use the application route and map the nested `job` and `status` to a defined client application/job model. |
| [job_repository.dart](frontend/lib/repositories/job_repository.dart) | `POST /jobs/{jobId}/apply`, JSON `{resumeId?}` | `ApplicationController`: `POST /api/applications/jobs/{jobId}` | Route differs, and the backend handler accepts no request body, so the client’s optional `resumeId` is not part of the backend contract. The backend returns an `Application`; Flutter parses it as a `JobListing`. | Align the path and explicitly decide whether applications support selecting a resume. If so, add that field to the request contract; map the application response to the client’s expected application/job shape. |
| [profile_repository.dart](frontend/lib/repositories/profile_repository.dart) | `GET /profile` | `CandidateProfileController`: `GET /api/candidates/{candidateId}/profile` | Client omits the required candidate ID and uses a different path. The backend response contains only `id`, `name`, `email`, and `createdAt`; Flutter’s richer profile fields default empty. | Resolve the authenticated user ID and use the candidate route, then define the intended profile fields in a response DTO. |

## D. Missing frontend API calls / missing backend routes

These are called by Flutter but have no corresponding backend handler. A protected request with no token can be rejected by Spring Security before route resolution; with a token, it will still not reach an implementation.

| Frontend file | Frontend endpoint and method | Backend counterpart | Recommended solution |
|---|---|---|---|
| [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `POST /auth/forgot-password` | None | Implement the intended reset workflow or remove/disable the API action. Specify verification and reset-token lifecycle. |
| [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `POST /auth/google` | None | Implement a verified Google identity-token exchange, or remove/disable the Google sign-in action. |
| [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `GET /auth/me` | None | Add an authenticated current-user endpoint. This currently blocks reliable session restoration. |
| [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `POST /auth/logout` | None | Decide whether logout is client-only or requires token revocation; implement the matching route if revocation is intended. |
| [auth_repository.dart](frontend/lib/repositories/auth_repository.dart) | `GET /health` | None; Spring Boot Actuator is not declared in [pom.xml](backend/pom.xml) | Add a public health route/Actuator if health checking is needed, or remove the check. Current security rules also require authentication for this path. |
| [resume_repository.dart](frontend/lib/repositories/resume_repository.dart) | `POST /resumes/{resumeId}/replace` | None | Add a replace handler only if replacement is required; define authorization, multipart field, and response contract. |
| [analysis_repository.dart](frontend/lib/repositories/analysis_repository.dart) | `GET /analyses` | None | Implement analysis history if intended, including user scoping and a defined list/empty/error response. |
| [analysis_repository.dart](frontend/lib/repositories/analysis_repository.dart) | `GET /analyses/{analysisId}` | None | Implement detail lookup if analysis records are persisted; define ownership and response DTO. |
| [job_repository.dart](frontend/lib/repositories/job_repository.dart) | `GET /jobs/saved` | None | Add saved-job persistence and list API, or remove the saved-job server request. |
| [job_repository.dart](frontend/lib/repositories/job_repository.dart) | `POST /jobs/{jobId}/save` | None | Add save/unsave behavior and persistence; document whether this is a toggle or separate save/delete operation. |
| [interview_repository.dart](frontend/lib/repositories/interview_repository.dart) | `GET /interview/questions?category=…&role=…` | None. The only related backend mapping is `POST /api/ai/interview/generate`, which accepts provider/key/model/resume/job/interview options. | Define whether questions are curated or AI-generated and implement the requested retrieval contract or adapt the feature to the existing generation API. |
| [interview_repository.dart](frontend/lib/repositories/interview_repository.dart) | `POST /interview/mock/evaluate`, JSON `{questionPrompt, userAnswer, targetRole?}` | None. `POST /api/ai/interview/generate` generates questions, not answer evaluation. | Add an answer-evaluation API or change the feature to a supported flow; document the feedback response DTO. |
| [interview_repository.dart](frontend/lib/repositories/interview_repository.dart) | `GET /interview/guidance` | None | Add the guidance source/API or provide a separately documented local content source. |
| [interview_repository.dart](frontend/lib/repositories/interview_repository.dart) | `GET /resume-builder/draft` | None | Add per-user draft retrieval if server persistence is required. |
| [interview_repository.dart](frontend/lib/repositories/interview_repository.dart) | `PUT /resume-builder/draft`, JSON `ResumeDraft` | None | Add per-user draft save/update if server persistence is required. |
| [profile_repository.dart](frontend/lib/repositories/profile_repository.dart) | `PUT /profile`, JSON `UserProfile.toJson()` | None; `CandidateProfileController` is read-only | Add the intended profile update contract and validation, or make the corresponding UI read-only until the API exists. |
| [profile_repository.dart](frontend/lib/repositories/profile_repository.dart) | `GET /dashboard/stats` | None; `DashboardController` exposes only role-specific `/dashboard/candidate` and `/dashboard/admin` | Define and implement the dashboard metrics required by Flutter, or map supported backend data to a defined response. |
| [progress_repository.dart](frontend/lib/repositories/progress_repository.dart) | `GET /progress` | None | Define and implement a progress response covering the Flutter history, monthly metrics, and milestones, or derive the view from existing APIs. |

## E. Backend APIs not called by Flutter

The following backend handlers are implemented but have no matching Flutter request. This is not automatically a defect if they are intended for a separate client/admin portal, but it means the Flutter app does not exercise them.

| Backend controller | Unused backend mappings |
|---|---|
| `ResumeController` | `GET /api/resumes/{resumeId}/download`; `GET /api/resumes/{resumeId}/parse` |
| `CandidateProfileController` | `GET /api/candidates/{candidateId}/profile`; `GET /api/candidates/{candidateId}/resumes`; `GET /api/candidates/{candidateId}/resumes/{resumeId}/download` |
| `DashboardController` | `GET /api/dashboard/admin`; `GET /api/dashboard/candidate` |
| `JobController` | `POST /api/jobs`; `PUT /api/jobs/{jobId}/publish`; `GET /api/jobs/published`; `GET /api/jobs/my-jobs`; `GET /api/jobs/{jobId}`; `PUT /api/jobs/{jobId}`; `PUT /api/jobs/{jobId}/close`; `GET /api/jobs/search` (Flutter attempts the incompatible `/jobs` route instead) |
| `ApplicationController` | `GET /api/applications/{applicationId}`; `GET /api/applications/admin/received`; `PUT /api/applications/{applicationId}/status`; `GET /api/applications/my-applications` and `POST /api/applications/jobs/{jobId}` are also uncalled at their actual routes |
| `AIAPIKeyController` | `POST /api/ai/keys`; `GET /api/ai/keys`; `PUT /api/ai/keys/{id}`; `PATCH /api/ai/keys/{id}/activate`; `PATCH /api/ai/keys/{id}/deactivate`; `DELETE /api/ai/keys/{id}` |
| `AIAnalysisController` | `POST /api/ai/resume/analyze` |
| `GeminiAIController` | `POST /api/ai/gemini/analyze`; `POST /api/ai/gemini/resume/analyze`; `POST /api/ai/gemini/resume/analyze/pdf` |
| `InterviewPreparationController` | `POST /api/ai/interview/generate` |
| `ResumeAnalysisController` | `GET /api/resumes/{resumeId}/analyze` (Flutter calls the same path with POST) |

## F. Request/response, upload/download, and error handling

### Request and response format issues

- **Resume metadata:** Backend history/upload responses use `resumeId` and `fileSize`; the Flutter model reads `id` and `fileSizeBytes`, and additionally expects `fileType`. The upload response omits size and type.
- **Resume analysis/ATS:** The heuristic backend analysis returns only `resumeId`, `fileName`, `skills`. The Flutter `ResumeAnalysis` model requires an ATS score and several score/insight collections. The provider-selection AI API instead returns `provider`, `model`, and unstructured `result`; it also does not satisfy the Flutter model.
- **Jobs:** The backend serializes `Job` with fields such as `employmentType`, numeric `salaryMin`/`salaryMax`, and string `requiredSkills`; Flutter expects `jobType`, `salaryRange`, a list of required skills, and match-score fields. No explicit adapter/DTO contract was found.
- **Applications:** Backend serializes an `Application` with nested `job`, `candidate`, `status`, and `appliedAt`. Flutter application methods parse responses as `JobListing`, and the applied-jobs reader expects a flat job list.
- **Profile/dashboard:** The Flutter profile model has many fields absent from `CandidateProfileResponse`; Flutter dashboard stats use names and metrics absent from `DashboardResponse`.
- **API base path:** The current default in [app_constants.dart](frontend/lib/core/constants/app_constants.dart) is `http://localhost:8080/api`, consistent with backend mappings prefixed `/api`. This value is an existing uncommitted workspace change; the audit does not alter it. The previous tracked value was `/api/v1`, which would not match this backend.

### Authentication/security integration

- Flutter’s [api_client.dart](frontend/lib/core/services/api_client.dart) adds `Authorization: Bearer <token>` to all calls when a token exists. This matches [JwtAuthenticationFilter.java](backend/src/main/java/com/careerportal/app/security/JwtAuthenticationFilter.java), which expects the `Bearer ` prefix.
- `SecurityConfig` permits only `POST /api/auth/register`, `POST /api/auth/login`, and `OPTIONS`; all other routes require authentication. This conflicts with the missing health/current-user/logout/password-reset/Google endpoints and may produce 401 before a missing-route response.
- JWTs expire after 24 hours; there is no refresh endpoint or refresh-token issuance in `AuthResponse`. Flutter stores an optional refresh token but cannot refresh an expired access token.
- `AuthNotifier.build()` converts any session-restore exception to an unauthenticated session. Since `GET /auth/me` is missing, a persisted token can be silently discarded from app state on startup.
- `AuthRepository.logout()` catches all backend request errors and clears local state. With no backend logout endpoint, server-side token revocation cannot occur.
- Tokens are persisted via `SharedPreferences` in [storage_service.dart](frontend/lib/core/services/storage_service.dart), not a platform secure-storage abstraction. Assess mobile threat requirements before treating this as secure token storage.
- `SecurityConfig` CORS origins are limited to `http://localhost:*` and `http://127.0.0.1:*`. This supports local Flutter Web origins but excludes production web domains unless separately configured. Native Flutter apps do not enforce browser CORS.
- `defaultApiBaseUrl` uses `localhost`. On an Android emulator or physical device, that usually resolves to the device itself, not the development machine. Use a reachable deployment/host address in Settings for those targets.
- `AuthController` has no rate limiting or lockout visible at the controller/security layer. This audit does not determine any infrastructure-level protections.
- AI-key CRUD and AI invocation controllers have no controller-level `@PreAuthorize` restrictions; they rely on authenticated access and service-layer user scoping. Verify service ownership checks remain enforced for every key ID.

### File upload/download

- Upload request itself is aligned: Flutter sends multipart field `file`, and `ResumeController.uploadResume` accepts `@RequestParam("file")`.
- Flutter’s file validator permits up to **5 MiB**. No `spring.servlet.multipart.max-file-size` override was found in the backend properties/YAML, so Spring Boot’s default per-file limit (1 MiB) can reject files the Flutter UI accepts.
- Backend supports resume download and candidate-resume download, but no Flutter repository/API-client download method calls either route. Flutter’s `downloadUrl` model property is not populated by the backend response.
- Backend can generate an analysis PDF at `POST /api/ai/gemini/resume/analyze/pdf`, but there is no Flutter call or download handling for it.

### Error behavior

- The API client maps server `message`, `error`, or `detail`, which covers the backend’s common `{message: ...}` errors and Spring problem details using `detail`.
- Repositories can mask malformed or unexpected success payloads: list readers often return an empty list; profile/dashboard/progress/draft methods return default objects; profile update may return the submitted profile. This makes contract failures look like successful empty data rather than explicit integration errors.
- Session restore and logout also suppress errors as described above. These paths make API failures difficult to distinguish from valid empty/guest state.

## G. Backend endpoint inventory (37 mappings)

Full paths below include each controller’s `/api/...` class prefix.

| Controller | Handler mappings |
|---|---|
| `AuthController` | `POST /api/auth/register`; `POST /api/auth/login` |
| `ResumeController` | `POST /api/resumes/upload`; `GET /api/resumes/{resumeId}/download`; `DELETE /api/resumes/{resumeId}`; `GET /api/resumes/history`; `GET /api/resumes/{resumeId}/parse` |
| `ResumeAnalysisController` | `GET /api/resumes/{resumeId}/analyze` |
| `JobController` | `POST /api/jobs`; `PUT /api/jobs/{jobId}/publish`; `GET /api/jobs/published`; `GET /api/jobs/my-jobs`; `GET /api/jobs/{jobId}`; `PUT /api/jobs/{jobId}`; `PUT /api/jobs/{jobId}/close`; `GET /api/jobs/search` |
| `ApplicationController` | `POST /api/applications/jobs/{jobId}`; `GET /api/applications/my-applications`; `GET /api/applications/{applicationId}`; `GET /api/applications/admin/received`; `PUT /api/applications/{applicationId}/status` |
| `CandidateProfileController` | `GET /api/candidates/{candidateId}/profile`; `GET /api/candidates/{candidateId}/resumes`; `GET /api/candidates/{candidateId}/resumes/{resumeId}/download` |
| `DashboardController` | `GET /api/dashboard/admin`; `GET /api/dashboard/candidate` |
| `AIAnalysisController` | `POST /api/ai/resume/analyze` |
| `AIAPIKeyController` | `POST /api/ai/keys`; `GET /api/ai/keys`; `PUT /api/ai/keys/{id}`; `PATCH /api/ai/keys/{id}/activate`; `PATCH /api/ai/keys/{id}/deactivate`; `DELETE /api/ai/keys/{id}` |
| `GeminiAIController` | `POST /api/ai/gemini/analyze`; `POST /api/ai/gemini/resume/analyze`; `POST /api/ai/gemini/resume/analyze/pdf` |
| `InterviewPreparationController` | `POST /api/ai/interview/generate` |

No separate health, registration-refresh, saved-job, profile-update, or progress controller mapping was found.

## H. Module-wise integration status

| Module | Status | Summary |
|---|---|---|
| Registration and login | **Partial / mostly aligned** | Register/login requests and response fields align. Current-user/session restore, logout, forgot-password, Google sign-in, and health routes are missing. |
| Resume upload and management | **Partial** | Upload request and delete route align. Upload/list JSON fields differ; list route is wrong; replace has no backend route. Backend downloads are not called. |
| AI resume analysis | **Not integrated end-to-end** | Flutter’s analyze method is POST and expects structured ATS results; backend heuristic route is GET and returns extracted skills. Provider-based AI route has a separate required body and response shape. |
| ATS score | **Not integrated** | Flutter model expects several ATS scores; no matching backend response currently supplies them. |
| Job management | **Partial / admin UI not wired** | Backend has admin create/update/publish/close and search/list operations, but Flutter repository has only candidate search/list patterns and route/query drift. |
| Job matching and applications | **Not integrated end-to-end** | Search route/query/model differ; apply route/body/response differ; saved jobs are absent; applied-jobs API exists at a different route and has a different response model. |
| Candidate profile | **Partial** | Backend has read-only profile by candidate ID. Flutter uses `/profile` and attempts a PUT that has no counterpart. Most profile fields are not returned by the backend DTO. |
| Dashboard | **Not integrated** | Flutter calls `/dashboard/stats`; backend exposes role-specific dashboard routes with a different response schema. |
| Interview preparation | **Not integrated end-to-end** | Flutter question retrieval/evaluation/guidance calls have no matching routes. Backend supports AI question generation with a different request schema only. |
| Progress tracking | **Not integrated** | Flutter calls `/progress`; no backend handler or matching progress DTO was found. |
| AI provider management | **Backend only** | Backend’s provider enum includes OpenAI, Gemini, Anthropic/Claude, and Meta Llama/Groq; no Flutter API-key CRUD or provider-management calls exist. |
| API key management | **Backend only** | Backend provides create/list/update/activate/deactivate/delete under `/api/ai/keys`; Flutter has no matching endpoint definitions, repositories, or provider calls. Backend response masks keys, which is appropriate. |
| AI model selection | **Backend capability, no Flutter wiring** | Backend analysis/interview request DTOs accept provider/model/key IDs; Flutter does not send these fields or call those APIs. |

## I. Recommended changes in implementation order

1. **Agree on canonical contracts first.** Define request/response DTOs for auth/current user, resumes, analysis/ATS, jobs/applications, profile/dashboard, interview, and progress. Resolve ID and property naming (`resumeId` vs `id`, `employmentType` vs `jobType`, application nesting, score payloads).
2. **Restore authentication flow.** Implement or remove `/auth/me`, clarify logout/revocation, define refresh-token behavior, and ensure startup distinguishes expired/network-failed sessions from genuinely signed-out sessions.
3. **Align resume routes and payloads.** Fix list/analysis route-method mismatches, decide whether replacement is supported, reconcile upload metadata and the 5 MiB client/backend upload limits, and add download handling if the UI promises downloads.
4. **Align job search and application flows.** Use the actual search path/parameters, define a saved-job API, map applications to application DTOs, and specify whether an application selects a resume.
5. **Implement or remove unsupported profile, dashboard, and progress calls.** Provide a candidate ID strategy and define response metrics required by the UI.
6. **Choose the interview/AI architecture and wire Flutter to it.** Connect API key CRUD and provider/model selection if user-managed keys are intended. Decide whether question banks/evaluation/guidance/drafts are backed by new routes or use existing AI generation. Preserve the supported OpenAI, Gemini, Claude, and Groq/Llama providers.
7. **Harden environment-specific connectivity.** Set deployment-specific API URLs; allow only intended production web origins in CORS; use platform-secure token storage as required by the threat model.
8. **Make errors observable.** Avoid treating malformed payloads as empty success, and expose session-restore/API failures to state/UI in a distinguishable way.
9. **Validate contracts with focused integration tests.** Cover each finalized route’s method, body/query names, authorization, representative JSON, multipart upload/download, and both expired-token and CORS/browser cases.

## Audit limitations

This is a static repository audit, not a live-server exercise. No API requests were sent and no tests/builds were run for the baseline audit. Runtime behavior, PostgreSQL state, deployed CORS/proxy settings, service-layer data ownership, and production environment variables were not independently verified. Existing uncommitted workspace changes were read as-is and left untouched.

## Phase 1 follow-up: Authentication session restoration

Implemented after the audit baseline:

- Added authenticated `GET /api/auth/me`. The identity comes from the JWT-backed Spring `Authentication` principal; no user ID is accepted from Flutter. It returns the existing safe `AuthResponse.UserData` DTO (`id`, `fullName`, `email`, `role`) and never serializes the `User` entity or password.
- Missing, invalid, and expired JWTs are rejected with HTTP 401. The existing JWT filter and token validation remain unchanged; the security entry point now explicitly maps unauthenticated access to 401.
- Flutter uses its existing `/auth/me` endpoint constant to restore the user from persisted tokens. A 401 clears the invalid session, while network and malformed-response errors remain visible instead of becoming a successful signed-out state.
- The previous endpoint totals and missing-route findings above describe the **pre-implementation audit baseline**; this change adds one backend mapping and resolves the `/auth/me` finding only.

## Phase 2 follow-up: Resume management

Implemented after the audit baseline:

- Flutter now requests resume history from `/resumes/history`, matching the existing backend handler. Upload, history, and replacement responses use a safe DTO with `id`, `fileName`, `fileSizeBytes`, `fileType`, and `uploadedAt`; storage paths and owner data are not exposed.
- Added owner-scoped `POST /api/resumes/{resumeId}/replace` and connected the existing Flutter replace flow. The existing owner-scoped delete endpoint remains in use.
- Flutter now calls the existing authenticated `GET /api/resumes/{resumeId}/download` endpoint, receives binary data, and offers a save-file dialog.
- Flutter and backend accept PDF and DOCX and enforce a 5 MiB file limit. Spring multipart request allowance is 6 MiB to accommodate multipart framing while preserving the 5 MiB per-file maximum.
- Focused backend and Flutter tests cover metadata mapping, CRUD routes, binary download, replacement, and the 5 MiB boundary. The baseline findings above describe the pre-implementation audit.

## Phase 3 follow-up: Job management and matching

Implemented after the audit baseline:

- Flutter search now calls `GET /api/jobs/search` with the backend query names; published listings, job details, and admin-owned listings use their matching `/api/jobs/...` routes.
- Job responses use explicit DTOs rather than serializing JPA entities. The DTO aligns the Flutter fields, returns required/matched/missing skills and a rounded match percentage, and avoids case-insensitive duplicate required skills inflating the score.
- Admin job create/update/delete, publish, and close are connected through typed Flutter repository methods and a role-gated job-management screen. Backend controller and service checks restrict these operations to admins and scope edits/deletes to the owning admin. Deletion returns a conflict when application history references the job.
- Applying now calls `POST /api/applications/jobs/{jobId}` with an optional `resumeId`. If omitted, the backend selects the candidate’s latest owned resume. Applications persist the selected resume ID in a nullable column without a foreign key that could block resume deletion; application list/detail responses use explicit application DTOs and candidate lookups are owner-scoped. Matching skips the resume if that ID no longer resolves to a resume owned by the applicant.
- Job search/details can use an optional selected resume; otherwise matching uses the candidate’s latest owned resume. Application and match responses include the job fields expected by Flutter.
- Existing application rows remain valid because `resume_id` is nullable. The configured Hibernate schema update adds the nullable column without changing existing rows.
- Saved-job endpoints were outside Phase 3 and remained unmatched at that point; the gap is addressed in the Phase 4 follow-up below. No new admin application-review UI was added; backend received-applications/status APIs remain available separately.
- Phase 3 focused tests cover DTO skill matching, job/application ownership and service behavior, controller routes/authorization, and Flutter request paths and payload mapping. The baseline totals and findings above describe the pre-implementation audit and are not recalculated here.

## Phase 4 follow-up: Saved jobs

Implemented after the audit baseline:

- Flutter and Spring Boot now align on `GET /api/jobs/saved`, `POST /api/jobs/{jobId}/save`, and `DELETE /api/jobs/{jobId}/save`. List/save responses use `JobResponse` and correctly set `isSaved`; unsave is idempotent and returns 204.
- Saved-job records are scoped to the authenticated candidate. All three endpoints require the CANDIDATE role, and service queries use the candidate resolved from the JWT principal rather than a caller-supplied user ID.
- A database unique constraint on `(candidate_id, job_id)` plus a PostgreSQL `ON CONFLICT DO NOTHING` insert prevents duplicate saves, including concurrent requests. Repeated save calls return the existing saved state.
- Published/search/detail job responses now include the candidate’s saved state. Deleting an admin-owned job removes its saved-job rows when deletion is otherwise allowed; jobs with application history retain the existing conflict behavior.
- Flutter save controls select POST versus DELETE based on the job’s saved state and refresh the saved-jobs list after changes.
- Focused backend tests pass 19/19 and focused Flutter repository/workflow tests pass 3/3, covering route/role enforcement, duplicate-safe save behavior, candidate scoping, state mapping, and request methods. Endpoint totals above remain the original audit baseline.

## Phase 5 follow-up: Profile, dashboard, and progress

Implemented after the audit baseline:

- Flutter profile fetch/update now use `GET /api/candidates/profile` and `PUT /api/candidates/profile`. Both require the CANDIDATE role and derive the owner from the authenticated JWT principal; the request does not accept a user ID, role, or email as an identity override.
- Profile updates persist the candidate's name on the existing `users` row and the additional profile fields (headline, contact/location, skills, experience, education, avatar, and job preferences) in a new one-to-one `candidate_profile_details` row. The schema change is additive; password, email, and role are not mutable through this API.
- Candidate dashboard stats now use the existing `GET /api/dashboard/candidate` route. The response includes Flutter's `totalResumes`, `appliedJobs`, `savedJobs`, and `latestAtsScore` fields alongside the existing application-status counts. Flutter surfaces malformed profile/dashboard/progress responses instead of substituting default success-shaped values.
- Progress tracking now uses authenticated `GET /api/progress`, scoped to the candidate resolved from the JWT principal. Its response DTO provides analysis history and ATS scores, application history/statuses, monthly metrics, job-match history associated with applications, and career milestones. The monthly interview count was added in Phase 11; see that follow-up for its persisted-evaluation semantics.
- Job-match history entries are recomputed from each application's owned resume and current job requirements when progress is fetched; the database does not store immutable match-score snapshots.
- Candidate dashboard `averageMatchScore` remains null because historical match scores are not persisted. No score is fabricated for this optional statistic.
- Focused backend tests cover profile ownership/updates, dashboard counts, progress aggregation/milestones, authenticated routes, and rejection of unauthenticated access. Focused Flutter tests verify methods, routes, JWT headers, DTO mapping, and that profile updates omit server-owned identity fields.
- Current source counts after Phase 5 are 42 Flutter repository API invocation sites and 49 Spring REST handler mappings. The totals and match/mismatch counts in sections A–H above remain the original pre-implementation audit baseline; they have not been globally recalculated during this phase.

## Phase 4 follow-up: AI Resume Analyzer

Implemented against the existing provider dispatch and encrypted API-key services:

- Flutter API-key management now uses the authenticated `GET`/`POST /api/ai/keys`, `PUT /api/ai/keys/{id}`, `PATCH /api/ai/keys/{id}/activate`, `PATCH /api/ai/keys/{id}/deactivate`, and `DELETE /api/ai/keys/{id}` endpoints. The existing backend encrypts key material, scopes CRUD to the JWT user, and returns only masked values. Provider labels map to the backend enum values `OPENAI`, `GEMINI`, `ANTHROPIC` (Claude), and `META_LLAMA` (Llama/Groq).
- Flutter analysis now calls `POST /api/ai/resume/analyze` with `provider`, `apiKeyId`, `model`, `resumeId`, `analysisType`, and an optional `jobDescription`. The authenticated user's uploaded PDF/DOCX is read through the existing resume parser and the existing provider service; the analyzer screen accepts the model ID for the selected provider.
- Analysis results are persisted per user. `GET /api/ai/analyses` and `GET /api/ai/analyses/{id}` return the stored result and resume metadata; user ownership is enforced for detail and PDF access. `GET /api/ai/analyses/{id}/pdf` generates a report from the saved analysis without re-running a paid provider request.
- Flutter maps the backend's provider/model/result contract into ATS score, explanation, strengths, weaknesses, missing skills, summary, and improvement suggestions. The UI also provides analysis history and downloads the report as a PDF. Upload still uses the existing PDF/DOCX resume flow and its 5 MB limit.
- The legacy Gemini POST-PDF route remains available for compatibility. It generates a new analysis on each call; Flutter uses the new owner-scoped stored-analysis PDF route instead.
- There is no backend model-discovery/catalog API. The Flutter model ID is editable and passed through to the provider, so users must enter a model identifier supported by their provider account.
- API keys continue to use the existing AES-GCM encryption and masked response contract. Before production deployment, externalize and rotate the existing encryption secret through the deployment secret manager; no secret values are included in this report.
- Focused AI backend and Flutter tests were added for key masking/ownership, saved-analysis ownership and response validation, request paths/DTOs, result mapping, API-key CRUD, and PDF download. Run results are reported with this implementation.

## Phase 6 follow-up: Interview preparation

Implemented against the existing AI-provider selection and candidate authentication flows:

- Flutter now generates questions through authenticated `POST /api/ai/interview/generate`, passing the selected provider, active API-key ID, model, owned resume ID, published job ID, interview type, and requested question count. The backend returns a structured question DTO with category, key points, and a sample approach instead of exposing the raw provider response.
- Flutter's shared interview setup uses the existing active provider-key and resume providers plus published jobs. Provider changes clear the selected key and model so incompatible settings are not reused.
- Mock answer evaluation uses authenticated `POST /api/ai/interview/evaluate`. The backend calls the existing provider dispatcher, validates scores and feedback output, and persists the candidate's answer, scores, feedback, suggestions, provider/model, and timestamp.
- Authenticated `GET /api/ai/interview/history` returns only evaluations belonging to the JWT-authenticated candidate. All three routes require the CANDIDATE role; API-key ownership and active-state checks continue through existing provider services.
- The new `interview_evaluations` table is additive and is created by the project's configured Hibernate schema update. No existing table or completed module was altered for interview history.
- Interview question generation and mock evaluation/history are integrated. The separate Career Guidance and Resume Builder endpoints remained unmatched at the end of Phase 6.
- Focused backend tests cover JWT-protected routes, structured generation/evaluation responses, candidate role enforcement, and owner-scoped history. Flutter repository tests cover request routes, DTO mappings, and Bearer-token forwarding.
- Source counts after Phase 6 are 43 Flutter repository API invocation sites and 51 Spring REST handler mappings. Earlier audit counts remain the pre-implementation baseline and are not recalculated.

## Phase 7 follow-up: Career guidance

- Added candidate-authenticated `POST /api/ai/career-guidance`. Flutter posts provider, active API-key ID, model, and an optional target role to `/ai/career-guidance`; the backend derives identity from JWT authentication and obtains skills, experience, education, headline, and saved target roles from the signed-in candidate's existing profile.
- Reuses `CandidateProfileService` for candidate-only profile resolution and `AIProviderSelectionService` for provider dispatch and existing API-key ownership/active-state checks. The request does not accept a candidate/user ID, API credentials are not returned, and generated guidance is not persisted.
- The structured response contains a summary, ranked career paths with fit scores/next steps, skill-gap entries, recommended skills, and an ordered learning roadmap. Provider output is validated and malformed or out-of-range data returns 502 rather than an incomplete success response.
- Flutter's Career Guidance tab now uses the same provider/key/model state and active-key service as Interview Preparation while omitting interview-only resume, job, and question fields. It can use the candidate's saved target role or accept an optional career goal, and renders each response section.
- Focused backend tests cover authenticated route/validation behavior, authenticated candidate profile/provider dispatch, empty-profile rejection, and invalid AI output. Focused Flutter tests cover request route/payload/Bearer token and the guidance setup UI.
- Source counts after Phase 7 are 43 Flutter repository API invocation sites and 52 Spring REST handler mappings; the Flutter career-guidance call replaces the previous unsupported GET site. Original audit totals in sections A–H remain the pre-implementation baseline and are not recalculated. Resume Builder remains outside the completed phases.

## Phase 8 follow-up: Resume Builder

- Implemented candidate-owned `GET /api/resume-builder/draft`, idempotent create/update with `PUT /api/resume-builder/draft`, and `GET /api/resume-builder/draft/pdf`. The authenticated principal determines ownership; no candidate ID is accepted.
- Drafts are stored as JSON in the additive `resume_builder_drafts` table, with a unique user association. Backend request validation and DTOs cover personal details, education, experience, skills, and projects. The builder remains separate from uploaded resume files and does not change Resume Management behavior.
- PDF generation uses the existing PDFBox dependency and returns `application/pdf`; the endpoint generates the PDF from the authenticated candidate's saved draft. Flutter saves current edits before requesting the PDF and uses the existing FilePicker save flow.
- Flutter now retrieves the saved draft when the builder opens, supports editing/removing experience, education, and project entries, adds projects to the live preview and copied text, and downloads the generated PDF. The project form supports name, role, period, description, and technologies.
- Focused backend tests cover draft retrieval/upsert ownership, candidate-only access, validation, PDF response authorization, and generated PDF section content. Flutter tests cover GET/PUT payload mapping, project DTO round-trip, Bearer-token forwarding, PDF bytes, and the mobile project editor.
- Source counts after Phase 8 are 44 Flutter repository API invocation sites and 55 Spring REST handler mappings. The two existing draft API calls were aligned rather than duplicated; the new PDF download adds one Flutter invocation and three backend mappings. Original audit totals in sections A–H remain the pre-implementation baseline and are not recalculated.

## Phase 9 follow-up: Security and configuration remediation

- Removed in-file database credentials, JWT signing key, and AI-key encryption key from `backend/src/main/resources/application.properties`. Runtime configuration now requires `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET`, and `AI_ENCRYPTION_SECRET`; `DB_URL` may override the local development database URL. Blank database credentials, invalid JWT key material, and invalid encryption key material fail startup with generic messages that do not echo configured values.
- `JWT_SECRET` must be Base64 encoding of at least 256 bits. JWT subject, signature, and expiry validation remain in place; token lifetime remains 24 hours and the backend still does not issue refresh tokens. Stateless logout now only deletes local access/refresh tokens; no server revocation route is implied.
- Added `application-prod.properties`; `CORS_ALLOWED_ORIGINS` is required with comma-separated, explicit HTTPS origins when `SPRING_PROFILES_ACTIVE=prod`. Production origins reject HTTP and wildcard entries. Development retains localhost origin patterns. Credentials are not sent by CORS because API authentication uses bearer headers.
- Flutter accepts build-time `APP_ENV` and `API_BASE_URL` values. Production mode requires an HTTPS API base URL; Settings validation prevents saving non-HTTPS production endpoints. Example build configuration uses `APP_ENV=production` and an HTTPS URL ending in `/api`; no production secret values belong in build arguments.
- Flutter access/refresh tokens now use `flutter_secure_storage`; existing token values in SharedPreferences are copied to secure storage and then removed. Other non-sensitive preferences remain in SharedPreferences.
- Implemented public `GET /api/health`. Removed unsupported forgot-password and Google sign-in API calls from the app; the UI now explains that reset is unavailable without email delivery and disables Google sign-in until a verified identity-token flow is configured.
- The final targeted scan of committed properties/YAML/environment-file history found no literal assignments to recognized sensitive keys, and no tracked `.env` or secret-named files. This is not a dedicated high-entropy secret scan. If separate evidence of prior exposure exists, treat the affected values as compromised and rotate them through the deployment secret manager. Changing `AI_ENCRYPTION_SECRET` without re-encrypting stored provider keys will make those keys unreadable; plan a migration before changing it.
- Current source count after Phase 9 is 43 Flutter repository API invocation sites and 56 Spring REST mappings. All Flutter invocation sites have backend mappings; 12 backend mappings remain without a Flutter caller. These figures supersede earlier incremental counts.
- Validation: `mvn test` passed all 86 backend tests. `flutter test` passed 32 tests and retained three previously known failures in `widget_test.dart` (desktop auth navigation and overflow, mobile navigation overflow, and API-supplied data/provider overrides); the focused Phase 9 auth/session suite passed all 9 tests. `flutter analyze` exits nonzero with 45 info-level notices (primarily existing Flutter Material import deprecations); no analyzer warnings or errors remain. `git diff --check` is clean. No live production endpoint or AI provider was contacted.

## Phase 10 follow-up: Missing contracts and error handling

The route counts remain 43 Flutter repository API call sites and 56 Spring REST mappings; Phase 10 adds no routes. The historical missing-route list is resolved or intentionally unsupported as follows:

| Route | Current backend status | Flutter behavior | Remaining gap |
|---|---|---|---|
| `POST /api/auth/forgot-password` | Not implemented | No API call; the sign-in screen explains that email delivery/reset is unavailable. | Intentionally deferred until the email-verification and reset-token lifecycle is implemented. |
| `POST /api/auth/google` | Not implemented | Google sign-in remains unavailable; no API call is made. | Intentionally deferred until verified Google identity-token validation is configured. |
| `POST /api/auth/logout` | Not implemented | Logout clears secure access/refresh tokens and guest-preview state locally; it does not call the backend. | Intentional for stateless JWTs: a copied token remains valid until expiry (24 hours). Immediate revocation would require a server-side denylist/revocation design. |
| `GET /api/health` | Implemented as a public liveness endpoint returning `{"status":"UP"}`. | The relative `GET /health` request resolves to `/api/health` using the configured `/api` base URL and validates the response shape. | This is process liveness only; it does not verify database or provider readiness. |

- `GET /api/auth/me` remains implemented and authenticated; the earlier missing-route finding for it is historical.
- Login and registration responses must contain a non-empty token and valid user fields. Invalid success payloads raise `FormatException`; the authentication notifier surfaces an explicit response-format error rather than accepting a session.
- Job and resume list readers accept a JSON list or a recognized list wrapper, and reject unexpected payload shapes or non-object list entries rather than silently presenting an empty list.
- Candidate profile authorization now returns 403 for denied ownership/role access and 404 for missing users, candidates, or resumes. Known security, validation, malformed-body, and status errors use `{status, error, message}`; internal 5xx reasons are sanitized, while AI provider failures retain their provider-specific error shape. Flutter preserves the backend message and marks 403 errors explicitly.
- The 12 backend mappings without a Flutter caller from the prior route inventory are unchanged; confirm their intended external/admin consumers before removing or adding client calls.
- Validation: full `mvn test` passed **93 tests**. Focused Flutter auth/job/resume tests passed **17 tests**. Full `flutter test` passed **38 tests** and retained the same three known `widget_test.dart` failures noted in Phase 9. `flutter analyze` reports **45 info-level notices** and no warnings/errors (the command exits nonzero due to these infos). `git diff --check` is clean.

## Phase 11 follow-up: Progress tracking and interview history

- `GET /api/progress` now counts persisted `InterviewEvaluation` records in `interviewsCount`, grouped by each evaluation's `submittedAt` calendar month. The service uses the existing owner-scoped `findAllByUser_IdOrderBySubmittedAtDesc(candidateId)` query and does not create or duplicate evaluation records.
- Monthly metrics include interview-only months. `averageAtsScore` is `null` when no resume analysis exists for that month rather than reporting a misleading zero score. Flutter parses the nullable score, omits missing scores from the chart, and displays monthly application and interview-evaluation counts.
- Interview history continues to contain submitted answer evaluations only. Generated question sets remain ephemeral and are not persisted; the generation test verifies question generation does not write evaluation history. The existing authenticated history endpoint remains candidate-scoped.
- Focused backend tests cover persisted evaluation counts, candidate-scoped repository queries, December/January boundary grouping, and the ephemeral generated-question behavior. Focused Flutter tests cover nonzero count mapping and display of interview-only months without a fabricated ATS score. Validation: full `mvn test` passed **94 tests**; focused Flutter progress tests passed **3 tests**. `flutter analyze` reported **45 info-level deprecation notices**, with no warnings or errors; its exit status remains nonzero because of those notices.

## Phase 12 follow-up: Flutter widget test failures

- The desktop navigation test now scrolls the lazily built sidebar to off-screen destinations before tapping them. Dashboard workflow and highlight rows use flexible text so constrained layouts do not overflow. The Settings notification card provides a local transparent Material surface for its `SwitchListTile`s.
- The mobile overflow came from non-flexible text in horizontal dashboard rows, which could exceed their available width. The workflow heading now truncates within its flex slot and highlight labels wrap within flexible slots.
- The API-supplied data test previously changed provider overrides on an already-mounted `ProviderScope`, which Riverpod does not permit. Each scenario now uses a keyed scope and its own provider container while retaining the API data assertions.
- Validation: full `flutter test` passed **43 tests**. `flutter analyze` reports **45 info-level Flutter Material deprecation notices**, with no warnings or errors; its exit status is nonzero due to those notices. `git diff --check` is clean.

## Final regression audit: Phases 1–12

### Validation results

- Backend: full `mvn test` passed **94 tests**, with no failures or errors.
- Flutter: full `flutter test` passed **43 tests**.
- Static analysis: `flutter analyze` exited nonzero with **45 info-level Flutter Material deprecation notices**; no warnings or errors were reported.
- Whitespace validation: `git diff --check` passed after this report update. It does not inspect untracked files.
- No live production endpoint, database, or external AI provider was contacted.

### Current API alignment and unused routes

- Inventory: **43 Flutter repository API call sites** and **56 Spring handler mappings**. Frontend paths, methods, multipart upload field, query parameters, and DTO use were compared against controller mappings. All Flutter requests have a corresponding backend method and request contract.
- Backend handlers without a Flutter caller (12): `GET /api/applications/{applicationId}`, `GET /api/applications/admin/received`, `PUT /api/applications/{applicationId}/status`; `GET /api/dashboard/admin`; `GET /api/candidates/{candidateId}/profile`, `GET /api/candidates/{candidateId}/resumes`, `GET /api/candidates/{candidateId}/resumes/{resumeId}/download`; `GET /api/resumes/{resumeId}/parse`, `GET /api/resumes/{resumeId}/analyze`; and `POST /api/ai/gemini/analyze`, `POST /api/ai/gemini/resume/analyze`, `POST /api/ai/gemini/resume/analyze/pdf`.
- These routes are backend-only/legacy or intended for a separate client; confirm intended consumers before removing or adding Flutter calls. Forgot-password, Google sign-in, and server-side JWT revocation remain intentionally unimplemented.
- Upload/download flows use multipart `file` uploads and authenticated byte downloads. DTO parsing is explicit; unexpected list/auth payloads are surfaced as format errors rather than success-shaped empty data.

### Security, configuration, and deployment

- JWT remains stateless and validates signature, subject, and expiry. Protected APIs require authentication; role guards and owner-scoped repository queries cover candidate data. AI provider keys are encrypted at rest, masked in responses, and loaded through owner-scoped queries.
- Current configuration uses environment placeholders for DB credentials, JWT signing material, AI-key encryption material, and production CORS origins. Production Flutter configuration requires `APP_ENV=production` plus an HTTPS `API_BASE_URL`.
- The current tool shell does not have `DB_URL`, `JWT_SECRET`, `AI_ENCRYPTION_SECRET`, `CORS_ALLOWED_ORIGINS`, or `API_BASE_URL` configured; provide the corresponding deployment values through the secret/configuration manager before production startup/build. No secret values were read or printed.
- The Java 17 Dockerfile is multi-stage, but its Maven image build skips tests, the runtime image does not declare a non-root user, and no Compose/Kubernetes/other deployment manifest was found. Run tests in CI and harden the runtime image before production deployment.
- Two local PDF files were present under `backend/uploads/`. Their contents and names were not inspected. Added `/uploads/` to `backend/.gitignore` to prevent accidental staging; the files remain local and were not deleted.
- The committed configuration-history scan found no literal sensitive-key assignments in properties/YAML/environment-file patch lines, and no tracked environment/secret-named files. A dedicated high-entropy secret scanner was unavailable, so perform an approved full-repository scan before release.

### Worktree and push readiness

- No application code was changed during this final audit. The only audit-time changes are this report and the upload ignore rule; all prior local work remains in place.
- The worktree contains **83 tracked changed entries** and **86 untracked entries**, with **0 staged entries**. Review and curate those phase deliverables before staging.
- **GitHub push readiness: NOT READY.** Do not push until the full diff and untracked files are reviewed, the approved secret scan is clean, and production configuration/deployment hardening is complete. No commit, push, merge, or branch switch was performed.

## Phase 2 follow-up: Module 43 Application History and Module 42 Withdrawal

### Backend and persistence

- Added `application_status_history` as an append-only table. Each row stores the application, nullable previous status, new status, acting user, change time, and the selected resume record ID plus its upload timestamp when available.
- Creating an application records the initial `null → APPLIED` event. Existing admin status changes and candidate withdrawal record history in the same transaction as the application update. Repeating an unchanged admin status does not add a duplicate event.
- Candidate history reads are scoped to the authenticated candidate. Admin history reads are restricted to applications for jobs owned by that admin. Unauthorized application IDs return 404. Status updates and withdrawals lock the application row with a pessimistic write lock.
- Withdrawal is permitted from active statuses. `ACCEPTED`, `REJECTED`, and `WITHDRAWN` cannot be withdrawn; a duplicate withdrawal returns 409. Admins cannot set `WITHDRAWN` or reopen a withdrawn application.
- `ApplicationStatus.WITHDRAWN` is stored using the existing string enum mapping. The existing `spring.jpa.hibernate.ddl-auto=update` setting creates the history table and updates schema on startup; this project has no migration framework, so no migration file was added.
- The test application context uses H2 and now verifies that application history rows persist with their actor and resume snapshot. The full test suite did not connect to a live PostgreSQL server. The runtime PostgreSQL configuration remains in `application.properties`; use protected deployment configuration rather than local credentials in production.

### API integration

Current measured totals are **49 Flutter repository call sites** and **64 Spring REST mappings**. The new calls map as follows:

| Method and path | Authorization | Result |
|---|---|---|
| `GET /api/applications/{applicationId}/history` | Candidate owner or admin who owns the job | Ordered status history, actor and resume snapshot |
| `PATCH /api/applications/{applicationId}/withdraw` | Candidate role and application owner | Updated `ApplicationResponse` with `status: "WITHDRAWN"` |

Example history response:

```json
[
  {
    "id": 4,
    "applicationId": 91,
    "previousStatus": "APPLIED",
    "newStatus": "UNDER_REVIEW",
    "changedByUserId": 3,
    "changedByName": "Alex Admin",
    "changedByRole": "ADMIN",
    "changedAt": "2026-12-22T10:00:00",
    "resumeVersionId": 31,
    "resumeUploadedAt": "2026-12-20T09:00:00"
  }
]
```

Withdrawal has no request body. A successful response uses the existing application DTO shape (`id`, `status`, `appliedAt`, `resumeId`, and the existing `job` DTO). Foreign application IDs return 404; duplicate or final-state withdrawal requests return 409.

Flutter now fetches full application records for the Applied Jobs screen, shows a history timeline with loading/empty/error states, and presents a confirmation dialog before withdrawal. After success it refreshes application lists and history state and shows a message. Saved Jobs continues to use its existing API and behavior.

### Verification

- `mvn test`: **125 tests passed, 0 failures, 0 errors**.
- `flutter test`: **53 tests passed**.
- Scoped `dart analyze` on changed Flutter files: **6 info-level deprecation notices**, all for the existing Flutter Material import convention; **0 warnings and 0 errors**.
- `git diff --check`: passed with no whitespace errors.
- The Phase 12 endpoint no-caller inventory above is historical and predates Modules 20/21 and Phase 2. The 49/64 totals record the measured counts at Phase 2 completion; Phase 3 recorded 57/75. Phase 4 now has 65 Flutter repository HTTP call sites and 84 Spring HTTP handler mappings.
- No Phase 3 or Phase 4 work was started. No commit, push, merge, or publish was performed.

## Phase 3 follow-up: In-app notifications and job alerts (Modules 46, 45, 44)

The section above is the current status. Historical Phase 1–12 headings earlier in this audit are retained as implementation history.

### Module 46 — In-app notification center

- Added a `Notification` entity with recipient, title, message, notification type, related entity type/ID, read state, creation/read timestamps, and a unique deduplication key. Recipient/time and recipient/read indexes support listing and unread counts.
- Added recipient-scoped paginated listing (page size capped at 100), unread count, mark-one-read, mark-all-read, delete-one, and clear-all operations. Missing/foreign notification IDs return 404.
- Flutter has a notification center with pagination, unread badge, read/unread styling, mark-all-read, delete/clear, and loading/empty/error/retry states.

### Module 45 — Application status notifications

- `ApplicationService` creates an in-app notification after each persisted application history event (initial application, admin status change, or candidate withdrawal). Notification creation shares the status/history transaction.
- The event key uses the persisted history ID, preventing duplicate notifications for the same history event. The notification stores `APPLICATION_STATUS`, `APPLICATION`, and the application ID.
- Tapping a status notification marks it read, invalidates application/history state, and opens the existing application history screen. Missing or unsupported related data displays an error message; job alert items load the real job before navigating.

### Module 44 — Job alert subscriptions

- Added candidate-owned alert CRUD and active status APIs. Criteria include keywords, title, location, job type, experience level, and skills. At least one matching preference is required.
- `Job.publishedAt` is stamped when a job transitions to published. An indexed scheduled processor checks active alerts at a configurable 60-second default interval, locks the alert and candidate user while processing, pages newly published jobs, and sends matches through Module 46.
- Configured filters are combined; comma/semicolon/pipe separated keywords match any term, and skill preferences match any required job skill. A candidate/job deduplication key prevents duplicate notifications across repeated processing and overlapping alerts. Reactivating an alert advances its cursor to the current time.
- Flutter provides an authenticated create/edit/list/activate/deactivate/delete screen backed by the job-alert APIs.

### API integration

| Method and path | Authorization | Result |
|---|---|---|
| `GET /api/notifications?page=0&size=20` | Authenticated user | Paged `items`, `page`, `size`, `totalElements`, `totalPages`, `hasNext` |
| `GET /api/notifications/unread-count` | Authenticated user | `{ "unreadCount": 2 }` |
| `PATCH /api/notifications/{id}/read` | Recipient only | Read notification DTO |
| `PATCH /api/notifications/read-all` | Authenticated user | 204 No Content |
| `DELETE /api/notifications/{id}` | Recipient only | 204 No Content |
| `DELETE /api/notifications` | Authenticated user | Clears own notifications; 204 |
| `GET /api/job-alerts` | Candidate | Candidate's saved alert DTOs |
| `POST /api/job-alerts` | Candidate | Creates an active alert; 201 |
| `PUT /api/job-alerts/{id}` | Owning candidate | Replaces alert criteria |
| `PATCH /api/job-alerts/{id}/status` | Owning candidate | `{ "active": true }` toggles processing |
| `DELETE /api/job-alerts/{id}` | Owning candidate | 204 No Content |

Example alert creation:

```json
{
  "name": "Backend roles",
  "keywords": "Java, backend",
  "jobTitle": "Engineer",
  "location": "Remote",
  "jobType": "Full-time",
  "experienceLevel": "Mid",
  "skills": ["Java", "PostgreSQL"]
}
```

Example notification item:

```json
{
  "id": 18,
  "title": "Application status updated",
  "message": "Your application for Backend Engineer changed to UNDER_REVIEW.",
  "type": "APPLICATION_STATUS",
  "relatedEntityType": "APPLICATION",
  "relatedEntityId": 91,
  "read": false,
  "createdAt": "2026-12-22T10:00:00",
  "readAt": null
}
```

### Database and verification

- Hibernate's existing `ddl-auto=update` creates `notifications`, `job_alerts`, and `job_alert_skills`, adds `jobs.published_at`, and creates supporting indexes. No migration framework is present, so no migration file was added.
- H2 integration tests verify an application status update persists history and its notification together, and repeated job-alert processing produces one notification. Unit tests cover recipient ownership, unread/read behavior, alert ownership, filter matching, and deduplication. Flutter tests cover actual status-notification read and application-history navigation plus job alert response mapping.
- `mvn test`: **137 passed, 0 failures, 0 errors**. `flutter test`: **56 passed**. Scoped Dart analysis: **0 warnings/errors**, with 5 informational Material import deprecation notices from the installed Flutter SDK.
- The tests use H2, not live PostgreSQL. A PostgreSQL smoke test remains pending. Notifications are in-app only; no Gmail SMTP or Firebase FCM support was added.
- No unrelated module work, Phase 4 work, commit, push, merge, or publish was performed.

## Phase 4 follow-up: Similar/trending jobs and moderation (Modules 27 and 50)

### Module 27 — Similar & Trending Jobs

- Added candidate-only `GET /api/jobs/recommendations`, `GET /api/jobs/{jobId}/similar`, and `GET /api/jobs/trending` APIs. Recommendation relevance is the percentage of exact, case-normalized required skills found in the candidate's selected/latest resume. Similarity combines 70% required-skill Jaccard overlap with 30% candidate fit. Both recommendation lists exclude saved and previously applied jobs.
- Recommendation queries use published, approved, unexpired jobs. Trending counts applications created within a clamped 1–90 day period, excludes withdrawn applications, and excludes closed, unapproved, and expired jobs. All three APIs use page and size parameters; the default trending period is 30 days.
- Flutter adds Recommended for You and Trending Jobs sections to the candidate job screen and Similar Jobs to candidate job details. Cards use the shared `JobCard`; sections show loading, empty, error, and retry states and call the actual API.
- Ranking currently loads eligible jobs before applying in-memory relevance sorting and pagination. This is appropriate for the current data model but will need database-side scoring or a normalized skills relation if the job catalog grows substantially.

### Module 50 — Moderation & User Management

- Added admin-only paginated user and job search with optional text, role/account status, job status, and moderation-status filters. Admins can activate/suspend accounts, assign `CANDIDATE`/`ADMIN`, and approve/reject/deactivate/suspend jobs.
- Account status and role changes increment `tokenVersion`. Suspended principals are disabled for password authentication and rejected by the JWT filter. Admin operations also verify the active administrator in the service, use row locks for target updates, block self-suspension and self-role changes, and lock active admin rows in a consistent order before changes.
- Added durable administrator audit records with actor, action, target, previous/new values, details, and timestamp. Audit rows are written in the same transaction as the user/job change. `GET /api/admin/audit-logs` is available to admins.
- Flutter adds admin-only user management and job moderation screens with search, filters, pagination, confirmation dialogs, success/error feedback, and self-account controls. Backend method authorization remains authoritative.

### APIs

| Method and path | Access | Request/result |
|---|---|---|
| `GET /api/jobs/recommendations?page=0&size=20&resumeId=31` | Candidate | Paged `{items:[{job,relevanceScore,reason}], page,size,totalElements,totalPages,hasNext}` |
| `GET /api/jobs/{jobId}/similar?page=0&size=8&resumeId=31` | Candidate | Paged relevance-scored job envelopes |
| `GET /api/jobs/trending?days=30&page=0&size=8` | Candidate | Paged `{items:[{job,applicationCount,periodDays}], ...}` |
| `GET /api/admin/users?search=alex&role=CANDIDATE&status=ACTIVE&page=0&size=20` | Active admin | Paged user `{id,name,email,role,status,createdAt}` records |
| `PATCH /api/admin/users/{id}/status` | Active admin | `{ "status": "SUSPENDED" }` or `{ "status": "ACTIVE" }`; returns user record |
| `PATCH /api/admin/users/{id}/role` | Active admin | `{ "role": "ADMIN" }` or `{ "role": "CANDIDATE" }`; returns user record |
| `GET /api/admin/jobs?search=engineer&status=PUBLISHED&moderationStatus=APPROVED&page=0&size=20` | Active admin | Paged job records including moderation status and expiry |
| `PATCH /api/admin/jobs/{id}/moderation` | Active admin | `{ "status": "REJECTED" }` (also `APPROVED`, `DEACTIVATED`, `SUSPENDED`); returns job record |
| `GET /api/admin/audit-logs?page=0&size=20` | Active admin | Paged administrator audit records |

Example recommendation item:

```json
{
  "job": {
    "id": 55,
    "title": "Platform Engineer",
    "companyName": "Career Portal",
    "location": "Remote",
    "requiredSkills": ["Java", "Spring"],
    "moderationStatus": "APPROVED",
    "status": "PUBLISHED"
  },
  "relevanceScore": 100,
  "reason": "Matches 2 of 2 required skills"
}
```

### Database and verification

- Hibernate's configured schema update adds `users.account_status` (default `ACTIVE`), `jobs.moderation_status` (default `APPROVED`) and `jobs.expires_at`, plus `admin_audit_logs` and lookup indexes. The project does not currently use a versioned migration framework; the live PostgreSQL schema has not been smoke-tested in this run.
- Tests include skill ranking and exclusion, pagination, trending period/count behavior, persisted H2 trend query filtering, audit persistence, self/last-admin guards, suspended-user principal disablement, and HTTP candidate denial/admin access. Flutter repository tests verify discovery and moderation URLs, request bodies, and nested response mappings.
- Final full suites: `mvn test` — **148 passed, 0 failures, 0 errors**; `flutter test` — **58 passed**. Full Dart analysis — **0 warnings and 0 errors**, with 55 info-level Flutter Material import deprecation notices. `git diff --check` passed with only existing LF-to-CRLF working-copy warnings.
- H2 integration verified trending filtering and audit persistence. No live PostgreSQL smoke test was run, so the runtime PostgreSQL migration/update behavior remains unverified.
- No Module 47 or unrelated phase work was started. No commit, push, merge, or publish was performed.
