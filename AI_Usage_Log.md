# FocusNFlow — AI Transparency Log

## Project Information

- Project: FocusNFlow
- Developer: Eyobed Gebregziabher
- Course: CSC 4360 — Mobile App Development
- University: Georgia State University
- Semester: Fall 2026
- Development period: November–December 2026
- Repository: https://github.com/eyobedmerhawi/FocusNFlow

## 1. Purpose

This document records the use of artificial intelligence throughout the development of FocusNFlow.

AI assistance was used for technical guidance, implementation, debugging, architectural decisions, security rule development, test design, evaluation, and documentation.

This log is a retrospective summary of development activities. Prompt descriptions are paraphrased rather than presented as exact historical transcripts.

The developer is responsible for reviewing, understanding, testing, and defending the submitted implementation.

## 2. AI Tools Used

| Tool | Purpose |
|---|---|
| OpenAI ChatGPT | Development assistance, code generation, debugging, technical explanations, testing guidance, and documentation |
| Google Gemini | Runtime AI-generated study recommendations |
| Firebase AI Logic | Integration between the Flutter application and Gemini |

ChatGPT was used as a development assistant.

Gemini is an integrated application feature that generates contextual study recommendations from pending academic tasks.

These are separate uses of artificial intelligence.

## 3. Development AI Usage Log

### Entry 01 — Project Planning and Scope

**Period:** Late November 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with organizing the FocusNFlow project requirements into manageable development milestones and identifying implementation dependencies.

**AI contribution:**

- Proposed a development sequence.
- Helped organize Firebase configuration and feature implementation.
- Suggested progress tracking and verification checkpoints.
- Helped prioritize core application workflows.

**Decision:**

Accepted the incremental development approach.

The implementation was divided into smaller tasks rather than attempting to generate the entire application in one step.

**Verification:**

Development progress was reviewed after individual implementation steps.

GitHub checkpoints and functional testing were used to track completed work.

**Learning outcome:**

Breaking a project into independently testable features makes debugging and progress tracking more manageable.

---

### Entry 02 — Flutter and Firebase Configuration

**Period:** Late November 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with configuring Flutter, Firebase, Android application settings, dependencies, and project initialization.

**AI contribution:**

- Provided configuration guidance.
- Suggested initialization code.
- Assisted with dependency setup.
- Explained Firebase project configuration and Android integration.

**Decision:**

Accepted and adapted configuration suggestions to the existing FocusNFlow project.

**Verification:**

- Flutter dependency resolution.
- Application compilation.
- Firebase initialization.
- Android application execution.

**Learning outcome:**

Firebase configuration requires consistent application identifiers, platform settings, dependencies, and initialization order.

---

### Entry 03 — Authentication

**Period:** Late November 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with implementing email/password authentication, Google Sign-In, and persistent user profiles.

**AI contribution:**

- Suggested authentication workflows.
- Assisted with Flutter authentication implementation.
- Provided guidance for Firebase Authentication configuration.
- Helped troubleshoot Android authentication integration.

**Decision:**

Accepted Firebase Authentication as the identity provider.

Implemented email/password and Google authentication rather than creating a custom authentication backend.

**Verification:**

Authentication workflows were tested through the Android application.

**Learning outcome:**

Authentication establishes identity but does not automatically authorize access to every database resource.

---

### Entry 04 — Study Rooms and Study Groups

**Period:** Late November–early December 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with implementing collaborative study rooms and groups, membership operations, and real-time synchronization.

**AI contribution:**

- Suggested Firestore-backed membership structures.
- Assisted with create, join, and leave workflows.
- Helped implement membership validation.
- Suggested capacity and ownership protections.

**Decision:**

Accepted Firestore-backed collaboration with database-level validation.

Client-only membership validation was not considered sufficient for enforcing authorization.

**Verification:**

- Room and group creation.
- Membership changes.
- Interaction using a second account.
- Duplicate membership rejection.
- Membership capacity validation.
- Creator ownership protection.

The final Firestore regression suite contained 13 study room tests and 14 study group tests.

**Learning outcome:**

Collaborative applications require validation of membership transitions and ownership, not just successful interface interactions.

---

### Entry 05 — Personal Task Management

**Period:** Early December 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with implementing personal academic task management using Flutter and Firestore.

**AI contribution:**

- Suggested task creation and editing workflows.
- Assisted with optional deadlines and descriptions.
- Helped implement completion tracking.
- Provided Firestore service and security rule guidance.

**Decision:**

Accepted owner-based task authorization.

Task privacy was enforced through Firestore security rules rather than relying exclusively on client-side filtering.

**Verification:**

- Task creation.
- Task editing.
- Task deletion.
- Completion and incomplete status changes.
- Deadline assignment.
- Unauthorized operation rejection.
- Invalid task field rejection.

The final task security suite contained 17 automated Firestore tests.

**Learning outcome:**

Client-side validation improves usability, but database authorization must independently enforce access restrictions.

---

### Entry 06 — Weekly Planner

**Period:** Early December 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with integrating academic tasks into a weekly calendar and synchronizing task changes.

**AI contribution:**

- Suggested weekly calendar navigation.
- Assisted with date-based task filtering.
- Helped display scheduled and unscheduled tasks.
- Assisted with completion indicators.

**Decision:**

Accepted a planner derived from existing task information rather than introducing a separate duplicate scheduling dataset.

**Verification:**

- Weekly navigation.
- Task deadline placement.
- Completion status synchronization.
- Display of scheduled academic tasks.

**Learning outcome:**

Deriving planner information from existing tasks reduces unnecessary duplication and potential inconsistencies.

---

### Entry 07 — Deterministic Study Recommendation Baseline

**Period:** December 2026

**Tool:** ChatGPT

**Prompt summary:**

Design a reproducible non-AI study recommendation engine that prioritizes academic tasks according to their deadlines.

**AI contribution:**

- Suggested deadline categories.
- Assisted with priority scores.
- Suggested study session durations.
- Helped define sorting behavior and test cases.

**Decision:**

Accepted a deterministic deadline-based recommendation engine.

The baseline was retained as an independent planning option and as a fallback for the generative AI feature.

**Verification:**

Eleven automated Flutter tests passed for the baseline recommendation service.

**Learning outcome:**

A deterministic baseline provides predictable behavior and makes it possible to compare the contribution of generative AI against a simpler approach.

---

### Entry 08 — Gemini Integration

**Period:** December 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with integrating Gemini into the existing planner through Firebase AI Logic.

**AI contribution:**

- Suggested Firebase AI Logic integration.
- Assisted with structured prompt design.
- Helped define input and output contracts.
- Suggested response validation and fallback behavior.

**Decision:**

Accepted Firebase AI Logic as the integration mechanism.

A separately hosted custom AI backend was not selected for the current prototype.

The final implementation uses `gemini-3.5-flash-lite`.

**Verification:**

- Successful AI recommendation generation.
- Display of contextual study advice.
- Preservation of eligible academic tasks.
- Priority and duration output.
- Baseline and AI planner switching.

Eight manual AI smoke checks passed.

**Learning outcome:**

Generative AI should be integrated into an existing application workflow with explicit input and output contracts rather than treated as an isolated demonstration.

---

### Entry 09 — AI Response Validation and Fallback

**Period:** December 2026

**Tool:** ChatGPT

**Prompt summary:**

Improve AI recommendation reliability when Gemini returns invalid data or becomes unavailable.

**AI contribution:**

- Suggested structured JSON responses.
- Assisted with identifier validation.
- Suggested priority and duration bounds.
- Recommended timeout handling and deterministic fallback.

**Decision:**

Accepted structured response validation.

Unvalidated model output was not considered suitable for direct integration into the planner.

**Implemented safeguards:**

- Every eligible task must appear exactly once.
- Returned task identifiers must match submitted identifiers.
- Priority scores must be between 1 and 100.
- Study durations must be between 15 and 120 minutes.
- Recommendation reasons must satisfy validation requirements.
- Invalid responses trigger the baseline fallback.
- AI requests use a 30-second timeout.

**Verification:**

Six manual fallback verification checks passed.

**Learning outcome:**

A syntactically valid AI response is not necessarily suitable for application use. Structural and semantic constraints must be considered separately.

---

### Entry 10 — Outdated AI Recommendations

**Period:** December 2026

**Tool:** ChatGPT

**Prompt summary:**

Prevent previously generated AI recommendations from remaining current after relevant academic task changes.

**AI contribution:**

- Suggested tracking the task information associated with generated recommendations.
- Assisted with task signature generation.
- Helped manage AI recommendation state and loading behavior.

**Decision:**

Accepted task signature comparison and invalidation behavior.

AI recommendations are generated explicitly rather than automatically on every task update.

**Verification:**

Six manual outdated recommendation checks were reported as passing.

**Limitation:**

Some navigation scenarios may recreate the planner and restore the baseline. Additional isolated testing would strengthen evidence for every same-screen invalidation path.

**Learning outcome:**

Derived AI results must remain associated with the application state from which they were generated.

---

### Entry 11 — AI Comparative Evaluation

**Period:** December 2026

**Tool:** ChatGPT

**Prompt summary:**

Compare Gemini-generated study recommendations against the deterministic baseline using a fixed academic task scenario.

**AI contribution:**

- Suggested a five-task evaluation scenario.
- Helped organize observed recommendation results.
- Assisted with calculating evaluation metrics.
- Identified limitations in the initial AI output.

**Decision:**

Accepted task coverage, priority differentiation, and recommended study duration as descriptive evaluation metrics.

Claims that the AI improves academic performance were not accepted because no independent student outcome data was collected.

**Verification:**

Baseline and Gemini recommendations were compared using the same task deadlines.

The observed results are documented in Section 5.

**Learning outcome:**

AI evaluation should distinguish measurable output differences from unsupported claims about real-world effectiveness.

---

### Entry 12 — AI Deadline Accuracy Correction

**Period:** December 7, 2026

**Tool:** ChatGPT

**Prompt summary:**

Correct an AI recommendation that incorrectly described a task due tomorrow as being due today or immediately.

**Observed problem:**

The initial Gemini response produced an incorrect deadline statement.

**AI contribution:**

- Suggested deterministic deadline calculation in Dart.
- Assisted with calendar-day normalization.
- Helped separate deadline labels from AI-generated advice.
- Suggested prompt changes to discourage independent date calculations.

**Decision:**

Accepted deterministic application logic as the authority for deadline information.

Rejected continued reliance on Gemini alone for deadline calculations.

**Verification:**

Six improved runtime checks passed, covering:

- Successful AI recommendation generation.
- Correct deterministic deadline labels.
- Separation of deadline information and AI advice.
- No contradictory deadline advice in the tested scenario.
- Preservation of all five tasks.
- Switching to the baseline planner.

**Learning outcome:**

Generative AI should not be responsible for calculations that can be performed reliably using deterministic application logic.

---

### Entry 13 — Firebase App Check

**Period:** December 7, 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with configuring Firebase App Check using Android Play Integrity and verifying Firebase request metrics.

**AI contribution:**

- Suggested App Check initialization.
- Assisted with dependency configuration.
- Helped troubleshoot an incompatible initialization parameter.
- Explained Android signing certificate requirements.
- Assisted with interpreting Firebase Console metrics.

**Rejected or corrected suggestion:**

An initial initialization approach used an incompatible `androidProvider` parameter.

The implementation was corrected to use the supported `providerAndroid` parameter with `AndroidPlayIntegrityProvider()`.

**Verification:**

- Flutter static analysis.
- Application execution.
- Firebase Console request metrics.

Observed metrics:

| Service | Verified Requests | Status |
|---|---:|---|
| Cloud Firestore | 100% | Monitoring |
| Firebase AI Logic | 100% | Basic enforcement |

**Learning outcome:**

AI-generated code must be checked against the installed package version. An API example may be valid for a different version but incompatible with the current project.

App Check also does not replace authentication or authorization.

---

### Entry 14 — Firestore Security Regression Testing

**Period:** December 7, 2026

**Tool:** ChatGPT

**Prompt summary:**

Review and execute the complete Firestore security rule test suite, identify duplicate coverage, and correct test organization.

**AI contribution:**

- Assisted with Firebase Emulator Suite commands.
- Suggested sequential test execution.
- Helped investigate an emulator port conflict.
- Assisted with reviewing duplicated test content.
- Helped restore the intended study room limit tests.

**Observed problem:**

A study room limits test file contained duplicated study group tests.

An earlier test run also contained a failing test.

**Decision:**

Replaced the duplicated test content with the intended study room capacity and membership validation tests.

Retained the separate study group test coverage.

No production security rule changes were required for this test organization correction.

**Verification:**

The corrected Firestore suite completed successfully:

- Study Rooms: 13 passing tests.
- Study Groups: 14 passing tests.
- Personal Tasks: 17 passing tests.
- Total: 44 passing Firestore tests.

**Learning outcome:**

A larger test count does not necessarily indicate better coverage. Duplicate tests can inflate results without increasing meaningful verification.

---

### Entry 15 — Version Control and Credential Review

**Period:** December 7–8, 2026

**Tool:** ChatGPT

**Prompt summary:**

Review staged changes, check for obvious credential exposure, and prepare the final development commit.

**AI contribution:**

- Suggested Git staging commands.
- Assisted with reviewing staged file changes.
- Suggested a credential-pattern scan.
- Proposed descriptive commit messages.

**Decision:**

Accepted an incremental commit workflow.

A basic staged-change credential scan was performed before the final development commit.

**Verification:**

No matching credential patterns were reported during the final staged-change scan.

The developer reported completing the final commit and push.

**Limitation:**

A pattern-based scan is not a comprehensive security audit and does not establish that every historical repository commit is free of sensitive information.

**Learning outcome:**

Version control and security review should be integrated into development rather than postponed until submission.

---

### Entry 16 — Project Documentation

**Date:** December 8, 2026

**Tool:** ChatGPT

**Prompt summary:**

Assist with preparing the README, architecture and security report, and AI Transparency Log using the observed development history and assignment requirements.

**AI contribution:**

- Drafted project documentation.
- Organized technical decision records.
- Summarized implementation and testing evidence.
- Helped document AI evaluation and limitations.
- Identified unverified Firebase integration requirements.

**Decision:**

Accepted AI-assisted documentation drafts for developer review.

Unverified services and unsupported performance claims were not represented as completed work.

**Verification:**

Documentation was prepared using the recorded implementation history, reported test results, and available assignment requirements.

The developer must review the final documents against the actual repository and available evidence before submission.

**Learning outcome:**

Technical documentation must distinguish implemented functionality, observed results, design intentions, and outstanding requirements.

---

### Entry 17 — Shared Study Timer Implementation and Verification

**Date:** December 8, 2026

**Tool:** ChatGPT

**Prompt summary:** Assist with implementing a synchronized group timer, database authorization, runtime checks and automated tests.

**AI contribution:** Generated service and interface code, proposed timestamp-based synchronization, security rules and test cases, and assisted with debugging.

**Decision:** Accepted shared timestamp-based state rather than independent local timers or per-second database writes. Corrected the generated relative library import in the timer test to `package:focus_n_flow/services/study_timer_service.dart` after Flutter analysis reported `avoid_relative_lib_imports`.

**Verification and learning:** The developer reported passing static analysis and the timer tests below. Server timestamps reduce synchronization drift but do not eliminate local clock differences. Generated code must follow project lint rules and be verified on devices.

The shared study timer is available to members of a study group. The creator can start, pause, resume and reset a 25-minute session; other members can observe it. A Firestore document at `study_groups/{groupId}/timers/shared` stores status, durationSeconds, remainingSeconds, startedAt and updatedAt. Start and resume use server timestamps; clients calculate elapsed time locally instead of writing every second. Transactions and security rules restrict mutations to the creator and reads to members. Completion is derived locally rather than persisted as a completed status.

Acceptance criteria: synchronized countdowns within two seconds under tested conditions, creator-only controls, and restoration after reconnect or reopening. Developer-reported results: 8/8 runtime, 7/7 two-device and 7/7 reconnect checks; 24/24 timer rules tests and 14/14 timer calculation tests. Evidence: commit [a9edf80](https://github.com/eyobedmerhawi/FocusNFlow/commit/a9edf80), issue #7, `lib/services/study_timer_service.dart`, `lib/screens/groups/study_timer_screen.dart`, `tests/study_timer.rules.test.cjs`, and `test/study_timer_service_test.dart`.

Limitations: local clock differences can affect countdowns; pause uses the creator's local elapsed-time calculation. Offline clients may show cached state until reconnect, and offline membership revocation is not immediate. These checks do not establish universal synchronization or production-scale concurrency correctness.

---

## 4. Runtime AI Feature Documentation

### 4.1 Model and Integration

- Model: Google Gemini `gemini-3.5-flash-lite`
- Integration: Firebase AI Logic
- Temperature: 0.2
- Response format: JSON
- Timeout: 30 seconds

### 4.2 Data Provenance

The recommendation service uses pending academic tasks created by the authenticated application user.

The input data includes:

- Task identifiers.
- Task titles.
- Task descriptions.
- Optional deadlines.
- Calculated calendar days until deadlines.
- Deterministic deadline status.

No independently collected academic training dataset was used to train a custom model.

The application uses an existing Gemini model through Firebase AI Logic.

### 4.3 Output Contract

The AI generates:

- A task identifier.
- A priority score.
- A recommended study session duration.
- Contextual study advice.

The application validates these fields before displaying the result.

### 4.4 Model Selection

Gemini was selected because Firebase AI Logic provides an integration mechanism compatible with the existing Firebase-based Flutter application.

The model was used for contextual interpretation of academic task descriptions rather than deterministic deadline calculations.

No controlled comparison between multiple Gemini models was conducted.

Therefore, the selected model is not claimed to be the most accurate or efficient available model.

### 4.5 Non-AI Baseline

The deterministic recommendation service uses deadline categories.

| Deadline Category | Priority | Minutes |
|---|---:|---:|
| Overdue | 100 | 60 |
| Today | 90 | 60 |
| Tomorrow | 80 | 45 |
| Within 2–7 days | 60 | 40 |
| After 7 days | 30 | 30 |
| No deadline | 10 | 25 |

The baseline remains available when the AI service cannot generate a valid result.

## 5. AI Evaluation Evidence

### 5.1 Evaluation Scenario

Five pending academic tasks were used to compare the baseline and initial Gemini recommendations.

| Task | Deadline Category |
|---|---|
| Wireless Comp Final | Tomorrow |
| Discussion Post | Tomorrow |
| Mobile App Final Project | Within 3 days |
| Programming Assessment | Within 5 days |
| Lecture Notes Review | No deadline |

### 5.2 Observed Results

| Task | Baseline Rank | AI Rank | Baseline Priority | AI Priority | Baseline Minutes | AI Minutes |
|---|---:|---:|---:|---:|---:|---:|
| Wireless Comp Final | 2 | 1 | 80 | 100 | 45 | 60 |
| Discussion Post | 1 | 2 | 80 | 95 | 45 | 30 |
| Mobile App Final Project | 3 | 3 | 60 | 85 | 40 | 120 |
| Programming Assessment | 4 | 4 | 60 | 75 | 40 | 90 |
| Lecture Notes Review | 5 | 5 | 10 | 50 | 25 | 45 |

### 5.3 Named Evaluation Metrics

| Metric | Baseline | Initial Gemini |
|---|---:|---:|
| Task coverage rate | 100% | 100% |
| Distinct priority scores | 3 | 5 |
| Total recommended study minutes | 195 | 345 |

Gemini increased total suggested study time by 150 minutes, approximately 76.9%.

### 5.4 Interpretation

The AI differentiated academic tasks with similar deadlines and produced contextual recommendations.

However, assigning more distinct priorities does not establish that those priorities are correct.

The increased recommended duration may reflect useful recognition of task complexity or excessive workload estimation.

The application does not currently enforce a total daily study-time budget.

### 5.5 Failure Case

The initial Gemini response incorrectly described the Wireless Comp Final deadline as being due today or immediately.

The actual deadline was tomorrow.

This was an observed factual error.

### 5.6 Corrective Action

The application was updated to calculate deadline information deterministically in Dart.

Verified deadline labels are displayed separately from AI-generated advice.

The model receives calculated deadline information and is instructed not to independently describe deadlines.

Six runtime checks passed following the correction.

### 5.7 Evaluation Limitations

- Only one five-task comparative scenario was recorded.
- No independently labeled optimal task ranking was available.
- No student performance outcomes were measured.
- No controlled comparison between different AI models was performed.
- AI-generated study durations remain estimates.
- Free-text advice may still contain inaccuracies.
- The original numerical comparison represents the initial Gemini implementation, not a newly measured post-correction comparison.

## 6. Accepted, Modified, and Rejected AI Suggestions

| Suggestion or Approach | Decision | Reason |
|---|---|---|
| Incremental development workflow | Accepted | Supports manageable implementation and verification |
| Firebase Authentication | Accepted | Provides managed authentication |
| Firestore-backed collaboration | Accepted | Supports persistent and synchronized data |
| Client-only authorization | Rejected as sufficient | Can be bypassed |
| Deterministic study recommendation baseline | Accepted | Provides reproducible behavior |
| Gemini contextual recommendations | Accepted | Adds task-description interpretation |
| AI-only planning | Rejected | Requires reliable fallback behavior |
| Unvalidated model output | Rejected | May contain invalid or incomplete data |
| AI-generated deadline calculations | Modified | Observed deadline error required deterministic correction |
| Initial App Check initialization parameter | Corrected | Incompatible with installed package API |
| Duplicated security tests | Corrected | Duplicate coverage inflated the test count |
| Claims of improved academic performance | Rejected | No supporting student outcome measurements |
| Claims of complete Firebase integration | Rejected | Several required services remain unverified |

## 7. Privacy, Ethics, and Responsible AI

### 7.1 Privacy

AI recommendation generation sends pending academic task information to Google Gemini through Firebase AI Logic.

The application provides a disclosure advising users not to include sensitive personal information in their tasks.

AI generation is explicitly initiated by the user.

The application does not require AI generation for basic task management or baseline recommendations.

### 7.2 Security

The runtime AI feature does not directly execute privileged Firestore operations.

AI recommendations are validated before presentation.

The model is instructed to treat task titles and descriptions as untrusted input.

These controls reduce certain risks but do not eliminate prompt injection or misleading model output.

### 7.3 Bias and Fairness

The model may interpret task complexity differently depending on wording, subject area, or available descriptions.

The evaluation does not establish fairness across different students, academic disciplines, or learning needs.

Recommendations should be treated as advisory rather than authoritative.

### 7.4 Uncertainty and Fallback

If the AI response is unavailable or fails validation, the application displays the deterministic baseline.

The application does not assign a calibrated confidence score to AI recommendations.

Users retain responsibility for deciding how to allocate their study time.

### 7.5 Academic Integrity

AI assistance was used extensively during development.

AI-generated code and documentation are not represented as entirely unaided work.

The developer remains responsible for reviewing, testing, understanding, and explaining the submitted implementation.

The developer must be able to demonstrate the application's behavior and explain relevant technical decisions during the project presentation.

## 8. Verification Summary

| Verification Category | Passed |
|---|---:|
| Study Rooms automated security tests | 13/13 |
| Study Groups automated security tests | 14/14 |
| Task Management automated security tests | 17/17 |
| Baseline recommendation automated tests | 11/11 |
| AI smoke checks | 8/8 |
| AI fallback checks | 6/6 |
| Outdated AI recommendation checks | 6/6 |
| Improved AI runtime checks | 6/6 |
| Shared timer security tests | 24/24 |
| Shared timer calculation tests | 14/14 |
| Shared timer runtime checks | 8/8 |
| Two-device synchronization checks | 7/7 |
| Reconnect and restoration checks | 7/7 |


Summary:

93 automated tests (68 Firestore and 25 Flutter) and 22 manual timer checks were reported passing across separate runs. Earlier documentation also records 26 manual AI checks; the complete individual AI checklists have not been independently reconstructed. These counts are not a single consolidated test run.

These results do not establish comprehensive security, production readiness, or correctness across every possible application scenario.

## 9. Reproducible Verification Commands

Flutter static analysis:

```bash
flutter analyze
```

Flutter automated tests:

```bash
flutter test
```

Firestore security rules tests:

```bash
firebase emulators:exec --only firestore --project focusnflow-5a5a5 "node --test --test-concurrency=1 tests/*.test.cjs"
```

## 10. Source Attribution

AI development assistance:

- OpenAI ChatGPT: https://chatgpt.com/

Runtime AI:

- Google Gemini: https://ai.google.dev/

Technical documentation references:

- Flutter: https://docs.flutter.dev/
- Firebase: https://firebase.google.com/docs
- Firebase Authentication: https://firebase.google.com/docs/auth
- Cloud Firestore: https://firebase.google.com/docs/firestore
- Firebase AI Logic: https://firebase.google.com/docs/ai-logic
- Firebase App Check: https://firebase.google.com/docs/app-check
- Firebase Emulator Suite: https://firebase.google.com/docs/emulator-suite

These references identify the technologies and relevant technical documentation. They are not intended to imply that every page was independently consulted during every development activity.

AI-assisted implementation can be inspected through the project's source files and GitHub development history.

A comprehensive third-party licensing audit was not performed.

## 11. Supporting Project Evidence

| Evidence | Location |
|---|---|
| Application source code | `lib/` |
| Baseline recommendation logic | `lib/services/study_plan_service.dart` |
| AI recommendation logic | `lib/services/ai_study_plan_service.dart` |
| Planner integration | `lib/screens/planner/planner_screen.dart` |
| Firebase initialization | `lib/main.dart` |
| Database security rules | `firestore.rules` |
| Flutter tests | `test/` |
| Firestore security tests | `tests/` |
| Architecture and technical decisions | `ARCHITECTURE.md` |
| Project setup and evaluation | `README.md` |
| Development checkpoints | GitHub commit history |

## 12. Outstanding Limitations

- Conflict-free room reservations, group scheduling and stale occupancy handling are not fully implemented or verified.
- AI recommendations are ranked study sessions, not a conflict-free time-block schedule; available-time budgeting, uncovered workload and infeasible-task fallback remain unverified.


The current implementation and documentation do not establish:

- Completion of every course-required Firebase service.
- Full offline synchronization and recovery.
- Production-scale concurrency behavior.
- Comprehensive security or licensing review.
- Release APK compatibility across Android devices.
- Generalizable improvements in academic performance.
- Complete correctness of AI-generated recommendations.

These limitations should be considered when interpreting the project's results.

## 13. Developer Reflection

The development process demonstrated that AI assistance can accelerate implementation and debugging, but AI-generated suggestions require verification.

The incorrect Gemini deadline statement demonstrated why deterministic application logic should remain responsible for factual calculations.

The App Check initialization issue demonstrated the importance of checking generated code against installed package versions.

The duplicated Firestore test content demonstrated that test quality and coverage matter more than the total number of tests.

The comparison between baseline and Gemini recommendations demonstrated the value of evaluating AI behavior against a simpler alternative.

FocusNFlow uses AI as an advisory component supported by application logic, validation, and fallback behavior.

The developer remains responsible for the final implementation, its limitations, and the accuracy of submitted evidence.
