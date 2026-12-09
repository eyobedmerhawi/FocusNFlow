# FocusNFlow

A Flutter and Firebase campus study organizer with real-time collaboration, task management, and AI-assisted study planning.

## Project Overview

FocusNFlow helps university students organize academic responsibilities, collaborate with other students, and make informed decisions about how to prioritize their study time.

The application combines personal task management, collaborative study rooms and groups, a weekly planner, and personalized AI-generated study recommendations within a single mobile application.

### Academic Information

- University: Georgia State University
- Course: CSC 4360 — Mobile App Development
- Semester: Fall 2026
- Developer: Eyobed Gebregziabher
- Platform: Android
- Repository: https://github.com/eyobedmerhawi/FocusNFlow

## Problem Statement

Students frequently manage academic deadlines, study schedules, and collaborative activities across multiple disconnected applications.

Traditional task organizers can help students track deadlines but may not account for task complexity or the amount of preparation required.

FocusNFlow addresses this problem by combining collaborative study tools with personal organization and contextual study recommendations.

## Core Features

### Authentication

- Email and password registration and login.
- Google Sign-In.
- Firebase Authentication integration.
- Persistent user profiles stored in Firestore.

### Study Rooms

- Create and browse study rooms.
- Join and leave existing rooms.
- Real-time membership updates.
- Maximum capacity of 50 members.
- Protection against duplicate memberships.
- Creator ownership protection.

### Study Groups

- Create and browse study groups.
- Join and leave groups.
- Real-time membership synchronization.
- Membership capacity enforcement.
- Protection against unauthorized membership changes.

### Shared Study Timer

The shared study timer is available to members of a study group. The creator can start, pause, resume and reset a 25-minute session; other members can observe it. A Firestore document at `study_groups/{groupId}/timers/shared` stores status, durationSeconds, remainingSeconds, startedAt and updatedAt. Start and resume use server timestamps; clients calculate elapsed time locally instead of writing every second. Transactions and security rules restrict mutations to the creator and reads to members. Completion is derived locally rather than persisted as a completed status.

Acceptance criteria: synchronized countdowns within two seconds under tested conditions, creator-only controls, and restoration after reconnect or reopening. Developer-reported results: 8/8 runtime, 7/7 two-device and 7/7 reconnect checks; 24/24 timer rules tests and 14/14 timer calculation tests. Evidence: commit [a9edf80](https://github.com/eyobedmerhawi/FocusNFlow/commit/a9edf80), issue #7, `lib/services/study_timer_service.dart`, `lib/screens/groups/study_timer_screen.dart`, `tests/study_timer.rules.test.cjs`, and `test/study_timer_service_test.dart`.

Limitations: local clock differences can affect countdowns; pause uses the creator's local elapsed-time calculation. Offline clients may show cached state until reconnect, and offline membership revocation is not immediate. These checks do not establish universal synchronization or production-scale concurrency correctness.

### Task Management

- Create, read, update, and delete personal tasks.
- Add task titles and descriptions.
- Assign optional deadlines.
- Mark tasks as completed or incomplete.
- Synchronize task changes with Firestore.
- Restrict task access to the authenticated owner.

### Weekly Planner

- View academic tasks within a weekly calendar.
- Navigate between weeks.
- Display scheduled and unscheduled tasks.
- Track task completion.
- Generate study recommendations from pending tasks.

### AI-Assisted Study Planning

- Generate personalized recommendations using Google Gemini.
- Analyze task urgency, descriptions, and complexity.
- Recommend study session durations.
- Assign priority scores.
- Provide contextual study advice.
- Calculate deadline labels deterministically in Dart.
- Fall back to deadline-based recommendations when AI is unavailable.
- Exclude completed tasks from recommendations.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database and real-time synchronization |
| Firebase AI Logic | Generative AI integration |
| Google Gemini | Contextual study recommendations |
| Firebase App Check | Application attestation |
| Google Sign-In | Google authentication |
| Firebase Emulator Suite | Security rules testing |
| Node.js | Firestore automated test execution |
| Git and GitHub | Version control and project management |

## System Architecture

FocusNFlow separates presentation, application services, and cloud infrastructure.

```text
Flutter User Interface
        |
        v
Screens and Application State
        |
        v
Application Services
        |
        +-------------------------+
        |                         |
        v                         v
Firebase Authentication     Cloud Firestore
                                  |
                                  v
                         Pending Academic Tasks
                                  |
                     +------------+------------+
                     |                         |
                     v                         v
              Baseline Planner          Firebase AI Logic
                                               |
                                               v
                                         Google Gemini
                     |                         |
                     +------------+------------+
                                  |
                                  v
                        Study Recommendations
```

The baseline planner operates without requiring an AI-generated response. Firebase AI Logic is used when the student explicitly requests AI recommendations.

Additional architectural decisions and security considerations are documented in `ARCHITECTURE.md`.

## Firebase Integration

| Service | Implementation Status |
|---|---|
| Firebase Authentication | Implemented and tested |
| Cloud Firestore | Implemented and tested |
| Firebase AI Logic | Implemented and tested |
| Firebase App Check | Implemented; request metrics verified |
| Cloud Storage | Not verified |
| Firebase Cloud Messaging | Not verified |
| Cloud Functions | Not verified |
| Remote Config | Not verified |
| Analytics | Not verified |
| Crashlytics | Not verified |

Services without verified implementations are not represented as completed features.

## Featured AI Logic

FocusNFlow uses Google Gemini through Firebase AI Logic to generate contextual study recommendations.

### AI Model

- Model: `gemini-3.5-flash-lite`
- Integration: Firebase AI Logic
- Response format: Structured JSON
- Temperature: 0.2
- Request timeout: 30 seconds

### Input Contract

The AI planning service processes pending academic tasks containing:

- Task identifier.
- Task title.
- Task description.
- Optional deadline.
- Calculated calendar days until the deadline.
- Deterministic deadline status.

Completed tasks and tasks without valid titles are excluded.

### Output Contract

Each recommendation contains:

- Task identifier.
- Priority score between 1 and 100.
- Suggested study session between 15 and 120 minutes.
- Contextual study advice.

The application validates the response before displaying recommendations.

Responses containing invalid identifiers, duplicate tasks, missing tasks, invalid priority scores, invalid durations, or invalid reasons trigger the baseline fallback.

### Non-AI Baseline

The deterministic baseline ranks tasks according to their deadlines.

| Deadline Category | Priority | Suggested Minutes |
|---|---:|---:|
| Overdue | 100 | 60 |
| Due today | 90 | 60 |
| Due tomorrow | 80 | 45 |
| Due within 2–7 days | 60 | 40 |
| Due after 7 days | 30 | 30 |
| No deadline | 10 | 25 |

Tasks with equal priorities are ordered using deadlines and task titles.

### AI Evaluation

A five-task academic scenario was used to compare the deterministic baseline with the initial Gemini-generated recommendations.

| Task | Baseline Rank | AI Rank | Baseline Minutes | AI Minutes |
|---|---:|---:|---:|---:|
| Wireless Comp Final | 2 | 1 | 45 | 60 |
| Discussion Post | 1 | 2 | 45 | 30 |
| Mobile App Final Project | 3 | 3 | 40 | 120 |
| Programming Assessment | 4 | 4 | 40 | 90 |
| Lecture Notes Review | 5 | 5 | 25 | 45 |

### Evaluation Metrics

| Metric | Baseline | Initial AI |
|---|---:|---:|
| Pending task coverage | 100% | 100% |
| Total suggested minutes | 195 | 345 |
| Unique priority scores | 3 | 5 |
| Deadline label accuracy for dated tasks | Not separately measured | Not fully measured |

The AI preserved all five tasks and differentiated tasks with similar deadlines using contextual information.

However, total recommended study time increased by 150 minutes, approximately 76.9%. This highlights a potential workload estimation limitation.

These results describe one evaluation scenario and do not establish that AI recommendations improve academic performance.

### Identified AI Failure

During the initial evaluation, Gemini incorrectly described a task due tomorrow as being due today or immediately.

This demonstrated that a generative model should not be solely responsible for deadline calculations.

### Corrective Design

The application was updated to:

1. Calculate calendar-day differences in Dart.
2. Provide calculated deadline information to Gemini.
3. Display deterministic deadline labels.
4. Separate verified deadline information from AI-generated advice.
5. Instruct Gemini not to independently calculate or describe deadlines.

The updated implementation passed all six planned runtime verification checks, including deadline accuracy and the absence of contradictory deadline advice in the tested scenario.

Free-text AI advice can still contain inaccuracies in other scenarios.

### Failure and Fallback Behavior

If AI generation fails because of network connectivity, service errors, timeouts, or invalid responses, the application displays the deterministic baseline recommendations.

The application also prevents outdated AI recommendations from being presented as current after relevant task changes.

### AI Privacy

AI generation requires sending pending task information to Google Gemini through Firebase AI Logic.

The application informs users about this data transfer and advises them not to include sensitive personal information in task descriptions.

AI recommendations are advisory and do not automatically modify academic tasks.

## Security

FocusNFlow uses multiple security controls:

- Firebase Authentication for user identity.
- Firestore security rules for authorization.
- Owner-only access to personal academic tasks.
- Validation of task fields and permitted updates.
- Study room and group ownership protection.
- Membership capacity enforcement.
- Prevention of duplicate member identifiers.
- Prevention of unauthorized membership changes.
- Firebase App Check using Play Integrity.
- Validation of AI-generated structured responses.

### App Check Verification

During development, Firebase Console reported:

| Service | Verified Requests | Status |
|---|---:|---|
| Cloud Firestore | 100% | Monitoring |
| Firebase AI Logic | 100% | Basic enforcement enabled |

These metrics reflect the observed reporting period and do not guarantee compatibility with every Android device.

Release APK compatibility requires separate verification.

## Installation and Setup

### Prerequisites

- Flutter SDK compatible with the project's Dart SDK constraint.
- Android Studio and Android SDK.
- Android emulator or physical Android device.
- Git.
- Node.js and npm.
- Firebase CLI for emulator testing.
- Java runtime compatible with the Firebase Emulator Suite.

### Clone the Repository

```bash
git clone https://github.com/eyobedmerhawi/FocusNFlow.git
cd FocusNFlow
```

### Install Dependencies

```bash
flutter pub get
npm install
```

### Firebase Configuration

The application uses the Firebase project:

```text
focusnflow-5a5a5
```

For an independent deployment, configure a Firebase project with:

- Firebase Authentication.
- Email/password and Google authentication providers.
- Cloud Firestore.
- Firebase AI Logic.
- Firebase App Check.

Configure the Android application using the package identifier:

```text
com.example.focus_n_flow
```

Google Sign-In and Play Integrity may require registration of the appropriate Android signing certificate fingerprints.

If using a separate Firebase project, regenerate the FlutterFire configuration and update the relevant Firebase project settings.

Deploy the provided Firestore security rules only to a Firebase project you own or are authorized to manage.

### Run the Application

```bash
flutter run
```

### Build the Android APK

```bash
flutter build apk --release
```

Expected output location:

```text
build/app/outputs/flutter-apk/app-release.apk
```

The release APK must be tested on a compatible Android device before distribution.

## Testing

### Flutter Static Analysis

```bash
flutter analyze
```

### Flutter Automated Tests

```bash
flutter test
```

### Firestore Security Rules Tests

Run from the project root:

```bash
firebase emulators:exec --only firestore --project focusnflow-5a5a5 "node --test --test-concurrency=1 tests/*.test.cjs"
```

The Firestore tests run against the local emulator.

Sequential execution reduces interference between test files that share emulator state.

### Verified Testing Results

| Test Category | Passed |
|---|---:|
| Study Rooms security rules | 13/13 |
| Study Groups security rules | 14/14 |
| Task Management security rules | 17/17 |
| Baseline recommendation unit tests | 11/11 |
| AI smoke testing | 8/8 |
| AI fallback testing | 6/6 |
| Outdated AI recommendation testing | 6/6 |
| Improved AI runtime testing | 6/6 |
| Shared timer security tests | 24/24 |
| Shared timer calculation tests | 14/14 |
| Shared timer runtime checks | 8/8 |
| Two-device synchronization checks | 7/7 |
| Reconnect and restoration checks | 7/7 |


93 automated tests (68 Firestore and 25 Flutter) and 22 manual timer checks were reported passing across separate runs. Earlier documentation also records 26 manual AI checks; the complete individual AI checklists have not been independently reconstructed. These counts are not a single consolidated test run.

### Security Test Coverage

The Firestore emulator tests verify:

- Authenticated and unauthenticated access.
- Authorized task creation, editing, and deletion.
- Rejection of unauthorized task operations.
- Task ownership protection.
- Invalid task field rejection.
- Study room and group membership operations.
- Duplicate membership rejection.
- Membership count validation.
- Maximum membership capacity.
- Creator ownership protection.

Expected permission-denied messages during negative tests indicate that unauthorized operations were successfully rejected.

## Technical Challenges

### Real-Time Collaboration

Study rooms and groups require synchronized membership information across users.

Firestore synchronization and security rules support membership updates while restricting unauthorized changes.

### Personal Task Security

Academic tasks must remain accessible only to their owners.

Firebase Authentication identifies the user, while Firestore security rules enforce ownership and field validation.

### Contextual Study Prioritization

Deadline-based ranking alone cannot distinguish tasks that share similar deadlines but require different amounts of effort.

Gemini provides contextual recommendations while the deterministic baseline ensures that planning remains available when AI generation fails.

### AI Reliability

Generative models can produce inaccurate statements or malformed responses.

FocusNFlow addresses this through structured response validation, deterministic deadline calculations, and fallback recommendations.

## Development Workflow

The project was developed incrementally using Git and GitHub.

Development activities included:

- Firebase configuration and authentication.
- Firestore schema and security rules.
- Study room and group implementation.
- Task management and weekly planning.
- Baseline recommendation development.
- Gemini integration.
- AI evaluation and corrective improvements.
- Automated and manual testing.
- Security verification and documentation.

GitHub commit history provides evidence of development checkpoints.

## Known Limitations

- Conflict-free room reservations, group scheduling and stale occupancy handling are not fully implemented or verified.
- AI recommendations are ranked study sessions, not a conflict-free time-block schedule; available-time budgeting, uncovered workload and infeasible-task fallback remain unverified.

- AI-generated study durations are estimates.
- AI advice may contain inaccurate or unsuitable recommendations.
- The initial comparative evaluation uses one five-task scenario.
- The planner does not enforce an overall daily study-time budget.
- AI generation requires network access.
- Full offline collaboration behavior has not been established.
- Release APK compatibility requires separate verification.
- Several course-required Firebase services have not been verified.
- Testing does not establish production-scale performance or comprehensive security.

## Future Improvements

- Add a configurable daily study-time budget.
- Evaluate recommendations using larger academic task datasets.
- Measure recommendation usefulness through student feedback.
- Improve study planning personalization.
- Expand offline recovery and concurrency testing.
- Complete and verify additional Firebase integrations.
- Evaluate application performance across multiple Android devices.

## AI Transparency

AI-assisted development was used for implementation guidance, debugging, test design, technical explanations, and documentation.

AI-generated suggestions were reviewed and tested during development.

Detailed AI usage, verification activities, accepted and rejected suggestions, and lessons learned are documented in `AI_Usage_Log.md`.

## Documentation

- `README.md` — Project overview, setup, evaluation, and testing.
- `ARCHITECTURE.md` — System architecture and security decisions.
- `AI_Usage_Log.md` — AI usage and transparency record.
- `firestore.rules` — Database authorization and validation rules.
- `test/` — Flutter automated tests.
- `tests/` — Firestore security rules tests.

## References

- Flutter Documentation: https://docs.flutter.dev/
- Firebase Documentation: https://firebase.google.com/docs
- Firebase AI Logic: https://firebase.google.com/docs/ai-logic
- Firebase App Check: https://firebase.google.com/docs/app-check
- Firestore Security Rules: https://firebase.google.com/docs/firestore/security/get-started
- Firebase Emulator Suite: https://firebase.google.com/docs/emulator-suite

## Author

Eyobed Gebregziabher

Computer Science — Georgia State University

GitHub: https://github.com/eyobedmerhawi
