# MyPortfolio Mobile

[![Flutter CI and release APK](https://github.com/Marcelm1806/myportofolio_mobile/actions/workflows/main.yaml/badge.svg?branch=feature%2Fassignment_9_education)](https://github.com/Marcelm1806/myportofolio_mobile/actions/workflows/main.yaml?query=branch%3Afeature%2Fassignment_9_education)

A Flutter companion to my [Django portfolio](https://github.com/Marcelm1806/myportofolio), built for Platform-Based Programming at Universitas Indonesia. Projects and education records come from Django. Anyone can read either section; the portfolio owner can sign in and publish new entries from Flutter.

- **Name:** Marcel Mikula
- **NPM:** 2606816592
- **Class:** PBP A

[Tutorial 08: Basic Flutter](https://pbp.cs.ui.ac.id/en/tutorial/tutorial-8.html) · [Assignment 7: Basic Flutter](https://pbp.cs.ui.ac.id/en/assignments/individual/tugas-7.html) · [Tutorial 09: Navigation and Forms](https://pbp.cs.ui.ac.id/en/tutorial/tutorial-9.html) · [Assignment 8: Education form](https://pbp.cs.ui.ac.id/en/assignments/individual/tugas-8.html)

## Run locally

Use Flutter 3.47.9 / Dart 3.13.7. Start the [matching Django backend](https://github.com/Marcelm1806/myportofolio/tree/feature/tutorial_10_integration) after installing its requirements and applying migrations. An empty database is valid. For a new demo database you can load the backend's `main/projects.json` and `main/education.json` fixtures; use an existing owner or `python manage.py createsuperuser` for the write flow.

```sh
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

The assignment shows `--delete-conflicting-outputs`. The locked generator accepts the command but reports that the flag is ignored; `dart run build_runner build`, as used by CI, generates the same files.

On an Android emulator, run `flutter run` (or `flutter run -d <emulator-id>`). The default API origin is `http://10.0.2.2:8000`. For a physical phone use `--dart-define=API_BASE_URL=https://your-backend.example` with your own reachable HTTPS backend. Use an origin, without `/api/v1/`. Android permits local HTTP only on the loopback/emulator hosts. For deployed Flutter Web, allow the exact frontend origin on Django via `CORS_ALLOWED_ORIGINS`.

## Tutorial 10: projects over HTTP

1. **View Projects** loads the public Django list. Tap a card to see its description, technology stack, URLs and ID. If an image exists, the detail screen displays it. Pull down or tap Refresh to fetch current data; a failed request offers Retry.
2. **Add Project** (card or drawer) asks guests to log in. Fill in title, description, tech stack and a project URL; the image URL is optional. A success dialog appears only after the API returns **201 Created**. The new row can be read from the public list after logout.
3. **Login / Logout** in the drawer and on the home screen share a `ChangeNotifier`. Tokens live in memory; a restart asks for login again. Logout calls Django to revoke the token. **401** asks for login again without discarding or resending the draft; **403** means the account lacks owner permission.
4. **Browse project notes** is the original offline highlight. The Education form, originally a local preview in Assignment 8, now writes to its own API. Neither supplies data to the live project feed.

`lib/models/project.dart` uses `json_serializable`. `id` is server-assigned and omitted from POST. An absent or null `project_image_url` becomes an empty string. The backend exposes `summary` as `description` and `technologies` as `tech_stack` for this client. Run the generator after cloning or editing the model; `*.g.dart` is intentionally ignored.

The workflow in `.github/workflows/main.yaml` runs on the Tutorial 10 and Assignment 9 branches, on main, and on pull requests. The reusable Very Good workflow generates the model, checks formatting, analyzes the app, and runs tests with coverage. Its dependent `build_apk` job regenerates the model, compiles the release APK and uploads `app-release-apk`. The optional GitHub Actions repository variable `API_BASE_URL` sets the target backend at build time; without it the APK targets the Android emulator. The app is signed using the starter project's development key for this course build.

## Try Assignment 9: education from Flutter to Django

Use the [Assignment 9 checklist](https://pbp.cs.ui.ac.id/en/assignments/individual/tugas-9.html) and the [matching Django source at the tested revision](https://github.com/Marcelm1806/myportofolio/tree/bd082df89a76c172a306cccce5006b831969d8f5). The existing education API requires no backend patch. With the backend checked out at that revision, use a Django-supported Python in a virtual environment and run:

```sh
python -m pip install -r requirements.txt
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

Then run the Flutter setup above in a separate terminal. The optional command `python manage.py loaddata main/education.json` seeds **a new local database**; the list also handles an empty one. Use [the education API](http://localhost:8000/api/v1/education/) or [the Django education page](http://localhost:8000/education/) on the same backend to confirm persistence.

1. While signed out, open **View Education** from Home or the drawer. Open a record for its degree, years, status, description, website and server metadata. Pull to refresh; disconnecting the server and selecting refresh offers **Retry**. Reads never send a token.
2. Choose **Add Education**. Cancel login to remain where you started, or log in with your local portfolio owner. Try an ongoing programme: its end year is sent as JSON `null`. Enter valid data and save. After Django confirms creation, **View education list** refreshes the records; the same entry should now be visible on the Django site, including after restarting the app.
3. An authenticated non-owner receives **403** on creation. For **401**, revoke only your own temporary test account's API token in Django Admin, then try to save a draft. Log in again and explicitly press Save: the draft is retained and the POST is never silently replayed. Logout revokes the token; browsing still works.
4. After pushing, open the badge above and select the workflow run for the submitted commit. Download **app-release-apk** under **Artifacts**. A build without a repository variable `API_BASE_URL` targets the Android emulator; a physical phone needs the build configured for a reachable HTTPS backend.

## Code map

| Path | Responsibility |
| --- | --- |
| `lib/main.dart` | Starts the app and defines its Material 3 theme |
| `lib/screens/menu.dart` | Stateless home page, owner information, and adaptive card layout |
| `lib/models/item_homepage.dart` | Immutable label, icon, and color for each action |
| `lib/widgets/info_card.dart` | Reusable labeled identity card |
| `lib/widgets/project_card.dart` | Tappable action card, feedback, and an optional navigation callback |
| `lib/widgets/project_preview.dart` | Featured-project summary and scrollable preview sheet |
| `lib/widgets/left_drawer.dart` | Shared drawer, selected destination, and return-to-Home behavior |
| `lib/navigation/portfolio_page.dart` | Portfolio destinations and the route used by both navigation entry points |
| `lib/models/education.dart` | Typed JSON contract; separates editable fields from server metadata |
| `lib/screens/education_list_screen.dart`, `lib/screens/education_detail_screen.dart` | Public academic history, retry/refresh and full record details |
| `lib/screens/education_form.dart` | Education fields, validation, authenticated creation and server confirmation |
| `test/assignment9_test.dart` | Mock HTTP contract, permissions, retry and recovery of a draft after a revoked token |
| `lib/models/education_rules.dart` | Plain Dart field validators and study-period formatting, independent of Flutter widgets |
| `lib/screens/project_form.dart` | Stateful project form, validation, and data confirmation |
| `lib/services/api_client.dart`, `lib/services/auth_state.dart` | JSON requests, status handling and in-memory login state |
| `lib/screens/project_list_screen.dart`, `lib/screens/project_detail_screen.dart` | Public list and project detail |
| `test/tutorial10_test.dart` | Serialization, refresh/retry, navigation and token lifecycle |
| `test/widget_test.dart` | Checks identity, contrast, offline notes, and a narrow layout with large text |
| `test/tutorial9_test.dart` | The upgraded Tutorial 9 form: login, validation, server confirmation, permissions, expired tokens and draft recovery |
| `test/education_rules_test.dart`, `test/assignment8_test.dart` | Education rule boundaries, both navigation paths, recovery from errors, summaries, and keyboard-sized layouts |

The action colors are assigned once in the `ItemHomepage` data and used by the same `ItemCard` widget. `LayoutBuilder` uses the available content width, and the action cards wrap into up to three columns on wide screens, two on a typical phone, and one at very narrow widths or large text sizes. The design reuses the cream, dark ink, and terracotta tones of the web portfolio; the action surfaces use blue, green, plum, and rust.

At the Assignment 7 checkpoint on Flutter 3.47.9, analysis found no issues, all five widget tests passed, and the release web build completed. The widget tests cover the preview at 390 × 844 and the menu at 320 × 640 with text scaled to 180%. These checks do not constitute testing on a physical phone.

## Weekly progress

| Stage | Work |
| --- | --- |
| Tutorial 08 | Created the Flutter project, separated `main.dart` and `menu.dart`, made the home page stateless, and built the example cards. [Tutorial commit](https://github.com/Marcelm1806/myportofolio_mobile/commit/561a77e852bae9c8bf4687d6da888f399314fe99) |
| Assignment 7 | Replaced sample identity data, styled each action through the model, added the local preview and adaptive layout, replaced the starter counter test, and documented the implementation. |
| Tutorial 09 | Continued from Assignment 7, added the drawer and project form, and refactored screens and the action card. [Tutorial 09 commit](https://github.com/Marcelm1806/myportofolio_mobile/commit/96a21321eacc18f30e9c205ae322bf215f8b1ecb) |
| Assignment 8 | Added the Education form for the same section as the Django portfolio; covered navigation, year and URL validation, and reviewing entries on a phone. |
| Tutorial 10 | Integrated project reads and owner writes with Django, added token login/logout and an APK workflow. |
| Assignment 9 | Connected the Education form to Django, exposed public education list/detail screens and extended CI and tests. |

Assignment 7's deadline was November 16, 2026, 23:59 WIB. Assignment 8 was due on **November 23, 2026 at 23:59 WIB**; it requires Tutorial 09 to have been completed by November 18 at 23:59 WIB. The current Assignment 9 submission is a **public commit URL** in its own SCELE slot, pushed by **November 30, 2026, 23:59 WIB**; Tutorial 10 was its prerequisite.

## Reflections

Each set of answers describes its own assignment. The Tutorial 09 checkpoint is recorded separately below.

### Assignment 9

1. **Why generate a model instead of constructing maps in widgets?** Flutter calls the field `startYear`; DRF expects `start_year`. With `@JsonSerializable(fieldRename: FieldRename.snake)`, the list, detail screen and form all use one mapping. Sending a widget-built map with `startYear` would leave a required field missing. The UUID is assigned by Django; `@JsonKey(includeToJson: false)` lets the model read it without sending it back. Timestamps, the period label, star metadata and links are also read-only. A wire-format test checks the exact eight writable fields, including a null end year for ongoing study.
2. **Why keep the Future in `initState()`, and why throw an exception?** Opening the list starts one GET. A rebuild can happen when the theme or screen size changes; creating a Future inside `build()` would start another network request each time. Pull-to-refresh and Retry explicitly replace the stored Future. An HTTP 200 with `[]` means no one has entered any education yet. A server error is different: a typed `ApiException` lets the list show Retry and lets the form distinguish an expired session (401) from a valid account lacking permission (403). Returning null would lose that distinction.
3. **Browser sessions versus DRF tokens.** Django's browser login stores a session ID in a cookie; the browser sends it automatically, and unsafe requests using session authentication need a CSRF token. Flutter instead exchanges credentials at `POST /api/v1/auth/token/` and sends `Authorization: Token <key>` on writes. There is no browser cookie jar or HTML login form to coordinate on the phone. The token stays in memory, should travel over HTTPS outside local development, and is revoked on logout. Keeping both DRF authentication classes lets the existing Django site and browsable API continue using browser sessions. Neither a cookie nor a valid token by itself grants permission to add a record: Django still checks the owner role.
4. **Why two CI jobs, and where do generated files come from?** The reusable `very_good_workflows` Flutter job installs the pinned SDK and dependencies, runs our code-generation setup, checks Dart formatting, analyzes the code and runs the test suite with coverage. The configured minimum coverage is 0%, so a passing run is not a claim of complete coverage. Only if that job passes does `build_apk` start on a separate runner with Java 17. It installs the locked packages, regenerates the models on that runner, builds in release mode and uploads the APK. Git tracks the declarations and dependency lockfile; generated `*.g.dart` files are reproducible, ignored by Git and excluded from analyzer diagnostics. They still exist locally when Dart compiles the models.

**AI disclosure for Assignment 9.** ChatGPT/Codex assisted with comparing the assignment against the existing Django serializer, drafting the Flutter changes and tests, and preparing these explanations. A copied Project example would have sent the wrong fields and would have missed the ongoing-year rule. The Education model was matched to the actual serializer, and the previous local-only form tests were adapted to check server confirmation. One widget test caught a stale expiry notice covering Save immediately after re-login; the form now removes that notice once a new session is established. The suite passes all 28 tests, and the analyzer reports no issues on the pinned SDK. A separate local check used the actual Dart client and Django with temporary accounts: an owner created a record, a guest could read it from both the API and the Django site, a member got 403, and a revoked token got 401. These checks do not establish that a deployed server is reachable or that GitHub produced an APK; the latter must be checked on the workflow run for the submitted commit.

### Assignment 7

1. **Widget tree and parent-child relationships.** The widget tree describes how the UI is composed. Each parent configures one or more children. For example, `MyApp` builds `MaterialApp`, whose home is `MyHomePage`. The home page builds a `Scaffold`; its `Column` contains the introduction, the card groups, and the project highlight. A layout parent passes size constraints down to its children, and each child chooses a size within them. A widget can also read inherited data such as the theme from a parent above it.

2. **Widgets used in the app.** The table lists the widgets explicitly built in the application code. Calls such as `Theme.of`, `MediaQuery.textScalerOf`, `Navigator.of`, and `ScaffoldMessenger.of` use services or inherited data already in the tree; `showModalBottomSheet` opens the preview route.

   | Widget | Function |
   | --- | --- |
   | `MyApp`, `MaterialApp` | Start the portfolio UI and configure its title, theme, and home screen. |
   | `MyHomePage`, `Scaffold`, `AppBar` | Compose the home screen, provide its Material page structure, and show the title bar. |
   | `SafeArea`, `SingleChildScrollView`, `ListView` | Avoid screen edges or system overlays, scroll the home content, and scroll the preview entries. |
   | `Center`, `Align`, `ConstrainedBox` | Center the content, align the preview close button, and constrain content width or card height. |
   | `_CardGroup`, `LayoutBuilder`, `Row`, `Column`, `Expanded` | Choose horizontal or vertical cards based on available space, arrange children, and share the row width. |
   | `Padding`, `SizedBox` | Add space around content and create consistent gaps. |
   | `_Introduction`, `DecoratedBox` | Build the welcome panel and paint its rounded background. |
   | `InfoCard`, `ProjectHighlight`, `Card` | Display one student field and the featured project in reusable card surfaces. |
   | `ItemCard`, `Material`, `InkWell` | Build one action, supply its colored Material surface, and handle taps with an ink response. |
   | `Text`, `Icon`, `Semantics` | Render labels and symbols and identify headings and actions to assistive technology. |
   | `SnackBar`, `SnackBarAction` | Show feedback for each tap and offer the optional project preview. |
   | `TextButton` (including `TextButton.icon`) | Open project notes and close the preview. |

3. **MaterialApp.** It sets up app-wide Material styling and common infrastructure such as navigation and the scaffold messenger. In this project, my root `MyApp` returns a `MaterialApp` that provides the shared colors and text styles. The `home` property establishes the initial page, and the navigation infrastructure lets the preview open and close without rebuilding the app from scratch.

4. **StatelessWidget and StatefulWidget.** Both are immutable widget configurations. A stateless widget depends on its constructor values and inherited inputs; it can still rebuild when those inputs change. A stateful widget has a separate `State` object that can keep values across rebuilds, such as editable form input or a selection. Calling `setState` signals that a rebuild is needed. `MyHomePage` can stay stateless because its menu is fixed and Flutter's `ScaffoldMessenger` and `Navigator` manage the feedback and preview state.

5. **BuildContext.** A context represents a widget's location in the tree. Inside `build`, `Theme.of(context)` gets the enclosing theme, while `MediaQuery.textScalerOf(context)` reads the text scale at the card group's position. The `ItemCard` tap uses its context below `MaterialApp` to find the `ScaffoldMessenger`, and the preview's close button uses the sheet's context to find its `Navigator`.

6. **Hot reload and hot restart.** Hot reload applies supported Dart changes in a debug session and rebuilds the affected UI while preserving current state. It is useful for changing the card layout or text. It does not rerun `main()` or initialization such as `initState()`. Use a hot restart when changed startup logic or initial values need to run again and the in-memory state can be reset. Changes to native host code, such as Kotlin or Swift, need a full stop and rebuild.

Reference: Flutter documentation on [BuildContext](https://api.flutter.dev/flutter/widgets/BuildContext-class.html) and [hot reload and restart](https://docs.flutter.dev/tools/hot-reload).

### Assignment 8

1. **What do push, pushReplacement, and pop do?** The **Add Education** card calls `Navigator.push`: it puts the form above Home, so system Back removes the form and reveals the *same* Home page. `pushReplacement` replaces just the top route; it is useful for a drawer destination because Back should not retrace every drawer selection. `pop` closes the top route or its local drawer entry. Our drawer closes itself first. When Home is still below a card-opened form, choosing **Home** pops back to that original route. When a drawer-opened form is the only route, Home replaces it. Selecting the current destination simply closes the drawer and keeps the draft.

2. **What keeps the page structure and colors consistent?** Each screen puts its title in `Scaffold.appBar`, its content in `body`, and the same `LeftDrawer` in `drawer`. Home, Add Project and Add Education all use the cream scaffold background (`#F7F2EB`) in their app bars. The drawer header on all three uses the same terracotta primary color (`#963F2C`). The selected menu entry changes to reflect the current screen.

3. **Why this layout?** Names, years and notes have different lengths, so a single vertical column leaves room for wrapped labels and field errors. `Padding` provides margins; `SizedBox` separates the sections. A centered `ConstrainedBox` caps the form at 640 logical pixels on larger displays. When the keyboard reduces the available height, the scaffold resizes its body and the `SingleChildScrollView` lets the last field and Save scroll into view. The summary scrolls separately, so a long description does not push OK off-screen.

4. **What happens when Save is pressed?** The form's State owns one `GlobalKey<FormState>` across rebuilds. Save calls `currentState!.validate()`; each field's `validator` returns either an error string or `null`. If any field fails, the page shows its error next to the input and scrolls to the first error. For example, the numeric keyboard can enter both 2025 and 2023, yet 2023 is not a valid end year for a degree starting in 2025. A keyboard type also cannot prevent invalid pasted text. Only after validation succeeds does `showDialog` receive a snapshot of all eight fields.

#### Education form: fields and verification

The reference is the [Education model in the Django portfolio](https://github.com/Marcelm1806/myportofolio/blob/17701576aed815aa04c2fd6bb6003e8431da0143/main/models.py). It stores **years**, not exact dates. IDs, timestamps and stars are not form inputs.

| Input | What to expect |
| --- | --- |
| Institution; degree / programme | Required plain text, up to 255 Unicode code points each after trimming. |
| Start year; end year; currently studying | Whole years from 1900 to 2100. A completed entry needs an end year at or after its start. The switch hides the end year for ongoing studies; that draft value is never included in an ongoing summary. |
| Description; institution website | Both optional. Notes can span several lines; a supplied URL needs a supported scheme and host and must fit 200 characters. |
| Display order | Starts at zero; accepts non-negative integers up to 2147483647. |

**Quick check:** Open Add Education from the card and use system Back; open it from the drawer and return with **Home** in Chrome. Try saving a blank entry, then try a completed entry with the years reversed. Correct it, compare the values with the summary, and press OK. Turn on **Currently studying** and save again: the timeline ends in *Present* and the summary no longer reports an end year. Closing the summary keeps the draft. Leaving the form discards it; there is no server or database write.

**Verification on Flutter 3.47.9 / Dart 3.13.7:** Static analysis reported no issues, all 19 tests (15 widget tests and four rule tests) passed, and the release web build compiled. To reproduce these checks, run the commands under *Run locally* from the repository root. One test uses a 320 × 640 viewport, 180% text and a 220-pixel simulated keyboard inset; it checks that Save is reachable and OK closes a long summary. For a release build, run `flutter build web`. Actual mobile keyboard behavior should also be checked on the device used for the demo.

Sources: [official assignment](https://pbp.cs.ui.ac.id/en/assignments/individual/tugas-8.html), [Flutter navigation](https://docs.flutter.dev/cookbook/navigation/navigation-basics), [pushReplacement](https://api.flutter.dev/flutter/widgets/Navigator/pushReplacement.html), [Flutter form validation](https://docs.flutter.dev/cookbook/forms/validation).

## Tutorial 09: Navigation, layouts, and forms

This section describes the Tutorial 09 checkpoint, which continued from [Assignment 7 commit a7627e5](https://github.com/Marcelm1806/myportofolio_mobile/commit/a7627e535450387e5b62b074768f3eec7740adbd). It preserves the personal content, theme, and project preview while adding the tutorial's new flow.

| Tutorial element | Implementation |
| --- | --- |
| Drawer | `LeftDrawer` is shared by Home and Add Project. It closes before switching routes and simply closes when the current entry is selected. |
| Push and pop | The Add Project card opens `ProjectFormPage` with `Navigator.push` and `MaterialPageRoute`; Back returns to the existing menu. |
| Replacement | The drawer uses `pushReplacement`. It replaces the current page; routes below it remain in the stack. |
| Form state | `ProjectFormPage` is stateful and owns a stable `GlobalKey<FormState>` and the input values. Home remains stateless. |
| Inputs | Project Name and Project Description are required after trimming. Category is a dropdown; Technologies Used and Project Link are optional text fields. |
| Categories | Web Development (default), Mobile Development, Machine Learning, Data Science, and Other. |
| Confirmation | Save validates the fields and shows all five values in a scrollable `AlertDialog`. Empty optional values read Not provided. |
| Reset | OK closes the dialog and resets the fields and backing values, including the default category. Repeated taps cannot open duplicate confirmations. |
| Organization | Screens are under `lib/screens/`, and the action card is in `lib/widgets/project_card.dart`. Affected imports are updated. |
| Layout | Both the form and confirmation scroll; the form has safe-area padding and a bounded content width. |

The tutorial's newer examples import `package:material_ui/material_ui.dart`. This Flutter 3.47.9 project already uses the SDK's Material widgets, so it keeps `package:flutter/material.dart` and adds no package. The dropdown uses `initialValue`.

The confirmation is a local preview: **no entry is added to a database, file, or in-memory portfolio list**. The existing project preview stays unchanged after submitting. Networking and storage come later. This implements Tutorial 09; Assignment 8 separately requires a form for the independently chosen portfolio section.

### Verify locally

Preparation on Flutter 3.47.9 and Dart 3.13.7 passed all **10 widget tests** (five existing, adapted where navigation changed, plus five new tests). `flutter analyze` found no issues, Dart formatting passed, and `flutter build web` completed successfully. The new layout test exercises the form and its long confirmation at 320 × 640 with text scaled to 180%. Native-device testing remains a local step.

Run `flutter analyze`, `flutter test`, and `flutter run -d chrome`, then check:

1. Open the drawer from Home. Select Add Project, then use its drawer to return Home. The drawer closes after navigation.
2. Open Add Project with its colored card. The form appears and Back returns to the existing menu.
3. Press Save with empty or whitespace-only required fields. Errors appear and no confirmation opens.
4. Fill the name, multiline description, category, technologies, and link. Save and compare all five values with the dialog.
5. Press OK. Text clears and Web Development is selected. Submit a second entry using only required fields and check that the old optional values do not reappear.
6. Try a narrow screen and larger text. Check that the form and dialog scroll and the original project preview still works.

The tutorial deadline is **Wednesday, November 18, 2026, at 23:59 WIB**. It is a prerequisite for Assignment 8, due **Monday, November 23, 2026, at 23:59 WIB**. Push the final public commit before the tutorial deadline and submit its **commit URL** through the Tutorial 09 slot in SCELE.

References: [official Tutorial 09](https://pbp.cs.ui.ac.id/en/tutorial/tutorial-9.html), [Flutter form validation](https://docs.flutter.dev/cookbook/forms/validation), and [FormState.reset](https://api.flutter.dev/flutter/widgets/FormState/reset.html).

## AI assistance

| My request | Assistance and verification |
| --- | --- |
| Check whether Assignment 7 is due and continue from my mobile repository using the usual patch workflow. | ChatGPT/Codex read the course specification and inspected the public Tutorial 08 commit before making changes. |
| Work from the existing portfolio and prepare the assignment as a patch. | The assistant drafted the Flutter widgets, local preview, tests, and README. It matched the Flutter/Dart versions to the repository and checked the prepared changes there. |
| Continue with the linked Tutorial 09 using the usual patch workflow. | ChatGPT/Codex checked the live course page and GitHub base, adapted the drawer and form to the existing theme, updated imports, added flow tests, and drafted this documentation. |
| Continue with Assignment 8 using our usual patch workflow; use the supplied assignment PDF. | ChatGPT/Codex compared the brief with the existing Tutorial 09 code and the Django Education fields. It drafted the form, validators, navigation changes, tests and English reflections, and ran the automated checks. |

The existing Tutorial 08 commit and the Assignment 7 patch are separate. The starting code still contained sample identity fields and the default counter test; keeping the tutorial structure did not mean keeping those placeholders. The tests now exercise this portfolio's own buttons and layout. Automated checks cover the Flutter build and simulated widget interactions; I still review the interface on my device and check that I can explain the code and the reflection answers before submitting.

For Tutorial 09, the form resets its backing values as well as its visible fields. A second-submission test checks that old optional text and a previous category do not reappear. The generated patch was also checked against the exact public base commit. Automated tests do not verify keyboard behaviour or appearance on my Mac, and patch preparation does not submit anything to SCELE.

For Assignment 8, the indexed course timetable and the current brief did not agree; the PDF supplied for this semester was used for the checklist and deadline. Another point that needed checking was the drawer: always replacing a form with a new Home would leave two Homes after entering from a card. The implementation reuses the original route in that case, and a test checks its identity. Matching the Django model also meant entering years rather than inventing exact calendar dates. These are concrete checks on the generated draft; tests do not establish that a physical phone was used or that a commit was submitted.


For Tutorial 10, Codex helped implement the Flutter and Django patches and test them together. The test database was temporary; no account credentials or deployed student data are included. The GitHub APK job must be checked on the submitted commit.
