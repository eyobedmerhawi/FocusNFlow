# FocusNFlow — Architecture and Security Report

**Developer:** Eyobed Gebregziabher  
**Course:** CSC 4360 — Mobile App Development  
**University:** Georgia State University  
**Semester:** Fall 2026  
**Project:** FocusNFlow  

---

## 1. Architecture Overview

FocusNFlow is a Flutter-based mobile application that uses Firebase as its cloud backend.

The architecture separates user interface components, application state, service logic, database operations, authentication, and AI-assisted study planning.

The primary architectural objective is to provide a maintainable application that supports real-time collaboration while protecting personal academic information.

## 2. Architectural Layers

### 2.1 Presentation Layer

The presentation layer consists of Flutter screens and widgets responsible for:

- User authentication.
- Study room interactions.
- Study group interactions.
- Personal task management.
- Weekly calendar navigation.
- Baseline study recommendations.
- AI-generated study recommendations.
- Loading, success, and error feedback.

Flutter state management and Firestore streams allow the interface to respond to changes in application data.

### 2.2 Application Service Layer

The application service layer separates reusable business logic from interface components.

Important implementation files include:

| File | Responsibility |
|---|---|
| `lib/main.dart` | Firebase initialization, App Check, and application startup |
| `lib/app/app.dart` | Application configuration |
| `lib/services/firestore_service.dart` | Firestore data operations |
| `lib/services/study_plan_service.dart` | Deterministic study recommendations |
| `lib/services/ai_study_plan_service.dart` | Gemini integration, validation, and fallback |
| `lib/screens/planner/planner_screen.dart` | Weekly planner and recommendation interface |
| `lib/services/study_timer_service.dart` | Shared timer transactions and countdown calculations |
| `lib/screens/groups/study_timer_screen.dart` | Shared timer display and controls |
| `lib/firebase_options.dart` | Firebase client configuration |
| `firestore.rules` | Database authorization and validation |

### 2.3 Cloud Infrastructure Layer

Firebase provides managed backend infrastructure for the application.

Implemented integrations include:

- Firebase Authentication.
- Cloud Firestore.
- Firebase AI Logic.
- Firebase App Check.

Firebase Authentication establishes user identity.

Cloud Firestore stores application data and provides real-time synchronization.

Firebase AI Logic connects the application to Google Gemini.

Firebase App Check provides an additional application attestation mechanism.

## 3. System Architecture Diagram

```mermaid
flowchart TD
    U[Student] --> UI[Flutter User Interface]
    UI --> AUTH[Firebase Authentication]
    UI --> FS[Firestore Service]
    UI --> PL[Weekly Planner]

    AUTH --> ID[Authenticated User Identity]
    ID --> FS

    FS --> RULES[Firestore Security Rules]
    RULES --> DB[(Cloud Firestore)]

    DB --> TASKS[Personal Tasks]
    DB --> ROOMS[Study Rooms]
    DB --> GROUPS[Study Groups]
    UI --> TIMER[Shared Timer Service]
    TIMER --> RULES
    DB --> STATE[Shared Timer State]
    STATE --> UI
    DB --> USERS[User Profiles]

    TASKS --> PL
    PL --> BASE[Deterministic Baseline]
    PL --> AI[AI Study Plan Service]

    AI --> FAI[Firebase AI Logic]
    FAI --> GEM[Google Gemini]
    GEM --> VALID[Response Validation]

    VALID -->|Valid Response| RESULT[Study Recommendations]
    VALID -->|Invalid Response| BASE
    AI -->|Service Failure| BASE
    BASE --> RESULT
    RESULT --> UI

    AC[Firebase App Check] -.-> DB
    AC -.-> FAI
```

App Check is an additional attestation control. It does not replace authentication or database authorization.

## 4. Logical Data Model

The application manages five primary categories of persistent data.

The following table describes the logical data model rather than an exhaustive list of physical Firestore field names.

| Entity | Logical Data | Access Requirements |
|---|---|---|
| User Profile | User identity and profile information | Authenticated access subject to profile rules |
| Study Room | Room information, creator, membership, member count | Authorized room operations |
| Study Group | Group information, creator, membership, member count | Authorized group operations |
| Personal Task | Owner, title, description, deadline, completion status | Task owner only |
| Shared Timer | Group-scoped status, duration, remaining time and timestamps | Member reads; creator writes |

### 4.1 Personal Task Relationships

Personal tasks belong to an authenticated user.

The weekly planner and recommendation services derive their input from these tasks.

Completed tasks are excluded from study recommendations.

### 4.2 Collaborative Membership

Study rooms and groups maintain membership information and associated member counts.

Security rules enforce permitted membership changes, capacity constraints, and ownership protections.

Membership changes are synchronized through Firestore.

### 4.3 AI Recommendation Data

AI recommendations are derived from pending academic tasks.

The planner maintains recommendation results and their associated task signature in application state.

The AI response does not automatically modify the underlying academic tasks.

## 5. Application Data Flows

### 5.1 Authentication

1. The user opens FocusNFlow.
2. The user signs in using email/password or Google Sign-In.
3. Firebase Authentication establishes the authenticated identity.
4. The application accesses authorized Firestore data.
5. The authenticated user enters the main application interface.

Firebase Authentication establishes identity, while Firestore security rules determine which database operations are permitted.

### 5.2 Personal Task Management

1. The authenticated user creates or edits a task.
2. Flutter collects the relevant task information.
3. The Firestore service submits the operation.
4. Firestore security rules evaluate authorization and data validity.
5. An authorized operation updates the database.
6. Firestore streams synchronize the updated task information.
7. The planner reflects the current task state.

Unauthorized operations are rejected by database security rules rather than relying exclusively on interface restrictions.

### 5.3 Study Room and Group Membership

1. The authenticated user selects a study room or group.
2. The user requests a membership change.
3. The application submits the corresponding Firestore operation.
4. Security rules validate the requested membership transition.
5. Valid changes are stored.
6. Firestore synchronizes updated membership information.

Membership constraints include:

- Prevention of duplicate member identifiers.
- Capacity enforcement.
- Validation of membership counts.
- Protection of creator ownership.
- Rejection of unauthorized membership changes.

### 5.4 AI Study Planning

1. The planner retrieves pending academic tasks.
2. The deterministic baseline generates initial recommendations.
3. The user explicitly requests AI recommendations.
4. The application prepares task identifiers, descriptions, and deadline information.
5. Firebase AI Logic submits the structured request to Gemini.
6. Gemini returns a structured JSON response.
7. The application validates the response.
8. Valid recommendations are displayed.
9. Invalid responses or service failures trigger the baseline fallback.

## 6. Technical Decision Records

### ADR-01: Managed Firebase Backend

**Problem:** FocusNFlow requires authentication, persistent data, and real-time synchronization.

**Selected approach:** Firebase Authentication and Cloud Firestore.

**Alternative:** A custom REST API with a relational database and separately implemented authentication.

**Decision rationale:**

Firebase reduces the amount of backend infrastructure required for a short academic development cycle.

Firestore streams also simplify synchronization between the database and Flutter interface.

**Trade-offs:**

- Greater dependency on Firebase services.
- Firestore queries and data modeling differ from relational databases.
- Cloud service usage may introduce operational costs at scale.
- Security rules require careful design and testing.

**Verification:**

Authentication and core Firestore workflows were tested on Android. Firestore authorization behavior was additionally tested using the local emulator.

### ADR-02: Real-Time Collaborative Membership

**Problem:** Study room and group membership must remain consistent while preventing invalid or unauthorized changes.

**Selected approach:** Firestore-backed membership information with database-level security rules.

**Alternative:** Client-only membership validation.

**Decision rationale:**

Client-only validation can be bypassed by a modified application or direct database request.

Database-level authorization provides a stronger trust boundary.

**Acceptance criteria:**

- Authorized users can join and leave.
- Duplicate memberships are rejected.
- Membership counts remain valid.
- Capacity limits are enforced.
- Creator ownership is protected.

**Verification:**

Study room and group workflows were tested on Android, including interaction with a second account.

The automated security suite contains 13 study room tests and 14 study group tests.

**Limitation:**

These tests do not establish correctness under every possible concurrent or high-volume production workload.

### ADR-03: Owner-Based Personal Task Authorization

**Problem:** Personal academic tasks may contain private information.

**Selected approach:** Firebase Authentication combined with Firestore owner-based security rules.

**Alternative:** Hide other users' tasks exclusively through client-side filtering.

**Decision rationale:**

Client-side filtering controls presentation but does not establish a secure database authorization boundary.

Owner-based Firestore rules prevent unauthorized access at the database layer.

**Acceptance criteria:**

- Owners can perform authorized task operations.
- Other users cannot perform unauthorized task operations.
- Invalid task data is rejected.
- Unauthenticated requests are restricted.

**Verification:**

The task security test suite contains 17 automated Firestore tests.

### ADR-04: Deterministic Baseline and Generative AI

**Problem:** Deadline-based prioritization cannot fully distinguish academic tasks with similar deadlines but different preparation requirements.

**Selected approach:** A hybrid recommendation system combining deterministic ranking and Gemini-generated contextual recommendations.

**Alternatives:**

1. A deadline-only recommendation engine.
2. An AI-only recommendation engine.
3. A separately hosted custom AI backend.

**Decision rationale:**

The deterministic baseline provides predictable behavior and remains available without an AI response.

Gemini can consider contextual task descriptions and recommend different study durations for tasks with similar deadlines.

Firebase AI Logic reduces the need to maintain a separate AI backend for this prototype.

**Trade-offs:**

- AI recommendations introduce network dependency.
- Generative responses may be inaccurate.
- AI requests involve external processing of task information.
- Model availability and usage limits may affect functionality.

**Verification:**

The baseline was verified through 11 automated tests.

The AI workflow was evaluated through a fixed five-task comparison and 26 manual verification checks.

### ADR-05: Deterministic Deadline Calculations

**Problem:** During the initial AI evaluation, Gemini incorrectly described a task due tomorrow as due today or immediately.

**Selected approach:** Calculate calendar-day differences in Dart and separate verified deadline information from AI-generated advice.

**Alternative:** Depend exclusively on prompt instructions to improve the model's date calculations.

**Decision rationale:**

Deadline calculations are deterministic and should not depend on probabilistic text generation.

The application can calculate deadline information directly and provide the result to the model.

**Implementation:**

- Extract local calendar date components.
- Normalize those components for calendar-day arithmetic.
- Calculate the number of days until the deadline.
- Generate the deadline status in application logic.
- Include calculated deadline information in the AI request.
- Display the application-generated deadline label separately from AI advice.

**Verification:**

Six runtime checks passed following the corrective implementation.

**Limitation:**

The model's free-text advice may still contain contradictory or inaccurate information in untested scenarios.

### ADR-06: Structured AI Response Validation

**Problem:** Generative AI can return incomplete, malformed, or unexpected results.

**Selected approach:** Require structured JSON responses and validate the returned recommendation data.

**Alternative:** Display unvalidated natural-language model responses directly.

**Decision rationale:**

Structured validation reduces the risk of missing tasks, duplicate recommendations, and invalid priority or duration values.

**Validation requirements:**

- Every eligible task must appear exactly once.
- Returned identifiers must correspond to submitted tasks.
- Priority scores must be integers between 1 and 100.
- Suggested durations must be integers between 15 and 120 minutes.
- Recommendation reasons must satisfy content length requirements.
- Invalid responses must trigger the baseline fallback.

**Limitation:**

Structural validation does not guarantee that the model's reasoning is factually correct or educationally optimal.

### ADR-07: Firebase App Check

**Problem:** Unauthorized or modified clients may attempt to access Firebase resources.

**Selected approach:** Firebase App Check using Android Play Integrity.

**Alternative:** Rely exclusively on Firebase Authentication and Firestore security rules.

**Decision rationale:**

App Check adds an application attestation mechanism that complements existing authentication and authorization controls.

**Observed Firebase Console results:**

| Service | Verified Requests | Configuration |
|---|---:|---|
| Cloud Firestore | 100% | Monitoring |
| Firebase AI Logic | 100% | Basic enforcement enabled |

**Limitations:**

- Firestore App Check monitoring does not enforce rejection of unverified requests.
- Verified metrics apply only to the observed reporting period.
- Release APK compatibility must be verified separately.
- App Check does not replace user authentication or authorization.

### ADR-08: Shared Timer State and Synchronization

**Problem:** Group members need a synchronized focus session that survives navigation and reconnect.

**Selected approach:** A shared Firestore state document, server timestamps, local countdown calculation and transactional creator controls.

**Alternatives:** Independent local timers (rejected because state diverges) and per-second database writes (rejected because of unnecessary writes and network dependence).

The shared study timer is available to members of a study group. The creator can start, pause, resume and reset a 25-minute session; other members can observe it. A Firestore document at `study_groups/{groupId}/timers/shared` stores status, durationSeconds, remainingSeconds, startedAt and updatedAt. Start and resume use server timestamps; clients calculate elapsed time locally instead of writing every second. Transactions and security rules restrict mutations to the creator and reads to members. Completion is derived locally rather than persisted as a completed status.

Acceptance criteria: synchronized countdowns within two seconds under tested conditions, creator-only controls, and restoration after reconnect or reopening. Developer-reported results: 8/8 runtime, 7/7 two-device and 7/7 reconnect checks; 24/24 timer rules tests and 14/14 timer calculation tests. Evidence: commit [a9edf80](https://github.com/eyobedmerhawi/FocusNFlow/commit/a9edf80), issue #7, `lib/services/study_timer_service.dart`, `lib/screens/groups/study_timer_screen.dart`, `tests/study_timer.rules.test.cjs`, and `test/study_timer_service_test.dart`.

Limitations: local clock differences can affect countdowns; pause uses the creator's local elapsed-time calculation. Offline clients may show cached state until reconnect, and offline membership revocation is not immediate. These checks do not establish universal synchronization or production-scale concurrency correctness.

## 7. Security Architecture

### 7.1 Trust Boundaries

FocusNFlow establishes the following trust boundaries:

| Boundary | Security Control |
|---|---|
| User to application | Firebase Authentication |
| Application to Firestore | Authentication and Firestore security rules |
| Application to Firebase AI Logic | Firebase App Check |
| AI response to application | Structured response validation |
| Personal task access | Owner-based authorization |
| Collaborative membership updates | Membership and ownership validation |

### 7.2 Authentication and Authorization

Authentication identifies the user.

Authorization determines which actions the identified user may perform.

FocusNFlow does not treat successful authentication as permission to access every database resource.

Firestore security rules evaluate operations according to the relevant resource and authorization requirements.

### 7.3 Input Validation

Validation is applied at relevant application and database boundaries.

Examples include:

- Task field validation.
- Ownership validation.
- Membership count validation.
- Duplicate membership prevention.
- Membership capacity enforcement.
- AI response validation.

Interface validation improves usability, while database security rules provide an independent enforcement layer.

### 7.4 Credential Management

The Gemini integration uses Firebase AI Logic rather than embedding a separate private Gemini API key in the Flutter application.

Firebase client configuration identifies the Firebase project but must not be treated as a substitute for database security rules.

Private credentials, service account keys, and sensitive environment files should not be committed to GitHub.

A basic credential-pattern scan was performed on the staged final development changes.

No matching patterns were reported during that scan.

This does not constitute a comprehensive repository security audit.

## 8. Threat Model

| Threat | Mitigation | Remaining Risk |
|---|---|---|
| Unauthorized task access | Owner-based Firestore rules | Future rule misconfiguration |
| Unauthenticated database requests | Authentication requirements | Incorrectly configured resource rules |
| Duplicate membership | Membership validation | Untested concurrent scenarios |
| Room capacity bypass | Capacity and count validation | Production-scale behavior not established |
| Unauthorized creator changes | Ownership protection | Future implementation regressions |
| Malformed AI response | Structured validation and fallback | Valid but misleading advice |
| AI deadline hallucination | Deterministic deadline calculations | Contradictory free-text advice |
| Prompt injection through task descriptions | Instructions treating task data as untrusted and response validation | Prompt injection cannot be completely eliminated |
| Unauthorized application clients | Firebase App Check | Device compatibility and attestation limitations |
| AI service interruption | Deterministic baseline fallback | Cloud-dependent features may remain unavailable |
| Sensitive task information sent to AI | User disclosure and explicit AI request | Users may still submit sensitive information |

## 9. AI Privacy and Responsible Use

The AI planning feature processes task titles, descriptions, identifiers, and deadline information.

The application informs users that pending task information is sent to Google Gemini through Firebase AI Logic.

Users are advised not to include sensitive personal information in task descriptions.

AI generation is initiated explicitly by the user rather than automatically on every task update.

The model provides recommendations only.

It does not directly modify Firestore records, change task completion status, or execute privileged database operations.

The deterministic baseline remains available when AI recommendations are unavailable.

## 10. AI Evaluation

### 10.1 Evaluation Design

A fixed scenario containing five pending academic tasks was used to compare the baseline planner with the initial Gemini implementation.

The same task deadlines were used for both recommendation approaches.

### 10.2 Evaluation Results

| Task | Baseline Priority | AI Priority | Baseline Minutes | AI Minutes |
|---|---:|---:|---:|---:|
| Wireless Comp Final | 80 | 100 | 45 | 60 |
| Discussion Post | 80 | 95 | 45 | 30 |
| Mobile App Final Project | 60 | 85 | 40 | 120 |
| Programming Assessment | 60 | 75 | 40 | 90 |
| Lecture Notes Review | 10 | 50 | 25 | 45 |

### 10.3 Named Evaluation Metrics

**Task Coverage Rate**

Number of eligible tasks represented in the recommendations divided by the total number of eligible tasks.

- Baseline: 5/5, or 100%.
- Initial Gemini: 5/5, or 100%.

**Priority Differentiation**

Number of distinct priority scores assigned across the five tasks.

- Baseline: 3 distinct scores.
- Initial Gemini: 5 distinct scores.

**Recommended Study Duration**

Sum of the suggested study session durations.

- Baseline: 195 minutes.
- Initial Gemini: 345 minutes.
- Difference: 150 minutes.
- Relative increase: approximately 76.9%.

### 10.4 Interpretation

Gemini differentiated tasks that received equal priorities under the deterministic baseline.

It also recommended longer sessions for tasks interpreted as more complex.

However, increased priority differentiation does not establish that the resulting ranking is more accurate.

The larger total duration may also represent excessive workload estimation.

No independent student performance measurements or ground-truth priority labels were collected.

### 10.5 Failure Analysis

The initial Gemini response incorrectly described an upcoming deadline.

This failure motivated the deterministic deadline calculation approach documented in ADR-05.

The improved implementation passed the six planned runtime checks.

The evaluation supports the feasibility of contextual recommendations with deterministic safeguards, but it does not demonstrate statistically significant improvements in academic outcomes.

## 11. Reliability and Failure Recovery

| Failure Scenario | Application Response |
|---|---|
| AI request timeout | Display baseline recommendations |
| AI service error | Display baseline recommendations |
| Invalid JSON response | Reject response and use baseline |
| Missing or duplicate AI task identifiers | Reject response and use baseline |
| Invalid priority or duration | Reject response and use baseline |
| Completed task | Exclude from recommendations |
| Relevant task changes | Invalidate outdated AI recommendations |
| Unauthorized Firestore operation | Reject through security rules |
| Invalid membership update | Reject through security rules |
| No pending tasks | Return an empty recommendation result |

The AI request uses a 30-second timeout.

A task signature helps identify when an existing AI recommendation result no longer corresponds to the current task information.

Full offline recovery and production-scale concurrency behavior have not been established.

## 12. Verification and Testing

### 12.1 Automated Testing

| Test Suite | Passed |
|---|---:|
| Study Rooms security rules | 13/13 |
| Study Groups security rules | 14/14 |
| Task Management security rules | 17/17 |
| Baseline study recommendation tests | 11/11 |
| Shared timer security rules | 24/24 |
| Shared timer calculation tests | 14/14 |
| Total | 93/93 |

### 12.2 Manual AI Verification

| Verification Category | Passed |
|---|---:|
| AI smoke testing | 8/8 |
| AI fallback testing | 6/6 |
| Outdated recommendation testing | 6/6 |
| Improved AI runtime testing | 6/6 |
| Total | 26/26 |

93 automated tests (68 Firestore and 25 Flutter) and 22 manual timer checks were reported passing across separate runs. Earlier documentation also records 26 manual AI checks; the complete individual AI checklists have not been independently reconstructed. These counts are not a single consolidated test run.

### Manual timer verification

| Category | Passed |
|---|---:|
| Shared timer runtime checks | 8/8 |
| Two-device synchronization checks | 7/7 |
| Reconnect and restoration checks | 7/7 |


### 12.3 Reproducible Commands

Flutter static analysis:

```bash
flutter analyze
```

Flutter tests:

```bash
flutter test
```

Firestore security tests:

```bash
firebase emulators:exec --only firestore --project focusnflow-5a5a5 "node --test --test-concurrency=1 tests/*.test.cjs"
```

### 12.4 Security Test Isolation

Firestore security tests execute sequentially to reduce interference between test files sharing emulator state.

During regression review, a test file containing duplicated study group tests was corrected to contain the intended study room capacity and membership validation tests.

The earlier corrected suite completed with 44 passing Firestore tests; 24 additional timer rules tests were subsequently reported passing.

Expected permission-denied messages during negative tests represent successful rejection of unauthorized operations.

### 12.5 Testing Limitations

The completed testing does not establish:

- Production-scale performance.
- Comprehensive penetration testing.
- Correctness under all concurrent membership operations.
- Full offline synchronization and recovery.
- Compatibility across all Android devices.
- Correctness of every possible Gemini response.
- Improved academic outcomes.
- Successful release APK execution before separate verification.

## 13. Development Evidence

| Evidence | Location |
|---|---|
| Core application implementation | `lib/` |
| Firestore authorization | `firestore.rules` |
| Baseline recommendation logic | `lib/services/study_plan_service.dart` |
| AI recommendation logic | `lib/services/ai_study_plan_service.dart` |
| Planner integration | `lib/screens/planner/planner_screen.dart` |
| Flutter automated tests | `test/` |
| Firestore security tests | `tests/` |
| Shared timer checkpoint | [a9edf80](https://github.com/eyobedmerhawi/FocusNFlow/commit/a9edf80); issue #7 |
| Development history | GitHub commit history |
| Core feature checkpoint | Git commit `7463b18` |
| AI development checkpoint | Git commit titled "Day 5: Complete Gemini AI study planning, App Check, and regression testing" |
| AI evaluation evidence | Baseline and Gemini comparison results |
| App Check evidence | Firebase Console verification metrics |
| AI transparency | `AI_Usage_Log.md` |

Repository:

https://github.com/eyobedmerhawi/FocusNFlow

## 14. Firebase Integration Scope

| Firebase Service | Status |
|---|---|
| Authentication | Implemented and tested |
| Cloud Firestore | Implemented and tested |
| Firebase AI Logic | Implemented and tested |
| App Check | Implemented; metrics verified |
| Cloud Storage | Not verified |
| Cloud Messaging | Not verified |
| Cloud Functions | Not verified |
| Remote Config | Not verified |
| Analytics | Not verified |
| Crashlytics | Not verified |

Unverified services are not claimed as completed integrations.

## 15. Future Architectural Improvements

- Conflict-free room reservations, group scheduling and stale occupancy handling are not fully implemented or verified.
- AI recommendations are ranked study sessions, not a conflict-free time-block schedule; available-time budgeting, uncovered workload and infeasible-task fallback remain unverified.


Future development should prioritize:

1. Completing and verifying remaining Firebase integrations.
2. Expanding concurrent membership testing.
3. Improving offline synchronization and recovery.
4. Adding a configurable daily study-time budget.
5. Evaluating AI recommendations against independently labeled academic tasks.
6. Expanding automated AI response validation tests.
7. Measuring application performance and cloud service usage.
8. Testing release builds across multiple Android devices.
9. Expanding security and adversarial prompt testing.

## 16. Conclusion

FocusNFlow demonstrates the integration of Flutter, Firebase authentication, real-time database operations, collaborative study workflows, and generative AI-assisted planning.

The architecture combines deterministic business logic with contextual AI recommendations rather than relying exclusively on generative output.

Database security rules, application attestation, structured AI response validation, and fallback behavior provide complementary security and reliability controls.

The completed evaluation identifies both the benefits and limitations of contextual study recommendations.

Future work should expand the application's Firebase integration scope, evaluation dataset, deployment verification, and reliability testing.

## 17. Technical References

- Flutter: https://docs.flutter.dev/
- Firebase Authentication: https://firebase.google.com/docs/auth
- Cloud Firestore: https://firebase.google.com/docs/firestore
- Firestore Security Rules: https://firebase.google.com/docs/firestore/security/get-started
- Firebase AI Logic: https://firebase.google.com/docs/ai-logic
- Firebase App Check: https://firebase.google.com/docs/app-check
- Firebase Emulator Suite: https://firebase.google.com/docs/emulator-suite
