# Frontend

Flutter application scaffold with Windows desktop support.

## Structure

- `lib/core/`: shared constants, utilities, services, and widgets
- `lib/models/`: application data models
- `lib/screens/`: auth, home, profile, and settings screens
- `lib/routes/`: application navigation
- `assets/`: images, icons, and fonts
- `test/`: Flutter widget tests
- `windows/`: Windows desktop runner

## Run

From this directory, run `flutter run -d windows`.

## Test

Run `flutter test` from this directory.

## Module API limitations

- Candidate profile updates support the existing skill list, but the profile API does not expose endorsement records or public profile visibility controls. Skill endorsements are shown as unavailable; privacy preferences are stored locally and do not change server visibility.
- Job detail responses provide listing fields such as company, location, logo, role, and expiry. There is no company-profile or recruiter-profile API, so the UI does not invent company or recruiter details.
- Direct application submission uses the existing job application endpoint and optional resume ID. The endpoint does not accept a cover letter or an analysis-record ID.
- Resume history displays the records returned by the existing resume API. Immutable version pinning, a default-resume endpoint, and an in-app document viewer are not available.
- The AI provider-key and analysis APIs do not expose model discovery. Users enter a provider-supported model ID; no model catalog is fabricated.
- The notification API supports in-app notification history. Email/push notification delivery, device registration, and server-side delivery preferences are not available. Notification toggles in Settings are explicitly local-only.
- Admin analytics uses the existing admin dashboard endpoint. Recruiter and company totals are displayed only if returned by the API; absent metrics are called out as unavailable.
