# DecideMate Pro

A decision-helper app: write down your options, spin the dial, and see which one comes up.

Made by Solidev Electrosoft, a small product studio in India: https://solidevelectrosoft.com

> This repository is a showcase. The product code is private. Here you will find what the product does,
> how it is built, how our team works, and one small open-source sample module.

## Get the app

- App Store (iPhone and iPad): https://apps.apple.com/app/id6738579894

## What it does

Based on the product source, November 2026. Features that are built for the next release but may not be in the
current App Store version yet are listed separately under "Coming in the next version".

**Make a decision**

- **Your own lists.** A list is a question and two or more options. Add or remove options; the app refuses a list with fewer than two options and a list name you already used. Tag each list with a category such as Health, Finance, Travel or Food.
- **Manage your lists.** Search them by name, edit them, delete one after a confirmation, or clear everything.
- **Spin the dial.** An animated dial spins and lands on the result.
- **Quick Spin.** One tap on the dashboard opens your most recent list.

**Look back**

- **Dashboard.** Total spins and your most-used list at a glance, with shortcuts to All Choices, Quick Spin, Insights and History.
- **Insights screen.** Total spins, most-used list and most frequent outcome.
- **History.** Every spin with its outcome and time, searchable, and filterable by time range (Today, This Week, Last Month) and by category.

**Look and feel**

- **Cupertino style on iPhone and iPad**, with light and dark themes that follow the system.

## Coming in the next version

Built in the development version for the next release. These may not be in the current App Store version yet.

- **Smart Spin, weighted by your own history.** With no history every option is equally likely. After that the pick is nudged by how often each option has come up on that list, what came up at similar times (morning, afternoon, evening or night; weekday or weekend) and the most recent spins. The nudge is mild by design, so any option can still win.
- **Scratch to reveal.** The result is covered until you scratch it away, and the dial gives a short vibration when it locks in.
- **A confidence label.** Low, Medium or High, with a one-line explanation, based on how closely the pick matches your past choices on that list.
- **Insights for each list.** How often each option was picked, and plain-language notes such as a time-of-day or weekday pattern, a clear favorite, an option you rarely pick, or one you have not picked in a while. They stay hidden until you reveal the result, so they never spoil it. You can clear a list's results and start again.
- **Use it without an account.** A four-page intro with a Skip button, then "Continue without account". The choice is remembered, and you can sign in later from Profile.
- **Sign in with Apple, Google, or email and password,** and a **Profile** where you change your display name and photo.
- **Delete your account** from inside the app.
- **Updating keeps your lists and history** from the current version.

## Architecture

The diagram and the design rules below describe the development version of the app.

```mermaid
flowchart LR
    subgraph Phone["Phone"]
        UI["Mobile app<br/>Flutter, Cupertino style"]
        ENGINE["On-device decision logic<br/>history-weighted pick,<br/>confidence label, insights"]
        DB[("Local database<br/>lists, options, spin history")]
        PREFS[("Preferences<br/>intro done, guest choice")]
        OLD[("Previous version's database<br/>if present")]
    end

    subgraph Cloud["Cloud backend (only for accounts)"]
        AUTH["Authentication<br/>Apple, Google, email and password"]
        PROFILE[("Document database<br/>one profile record per user")]
        FILES["File storage<br/>profile photos"]
    end

    UI --> ENGINE
    ENGINE <--> DB
    UI <--> DB
    UI <--> PREFS
    OLD -- "one-time import" --> DB
    UI -- "sign in, sign out, delete account" --> AUTH
    UI <--> PROFILE
    UI -- "profile photo" --> FILES
```

Design rules that run through the code:

- **Decisions are stored on the device.** Lists, options and spin history are read and written in an on-device database. The cloud holds an account's profile record and photo.
- **No account is required.** The app gate sends a signed-in user to the dashboard, a first-time user to the intro, and a user who chose "Continue without account" straight back to the dashboard.
- **The "smart" part is plain, readable logic.** The weighted pick, the confidence label and the insights are small on-device functions over the spin history. No model or AI service is called.
- **Chance first, history second.** The history only nudges the odds. With no history, or one option, nothing is skewed.
- **The result is never spoiled.** The result stays covered until you scratch it, and the insights are refreshed only after the reveal.
- **An update never loses data and never blocks the app.** Importing the previous version's data runs once inside one database transaction, so an interrupted import leaves nothing behind and runs again next launch.

## Tech stack

| Layer | Technology | Version |
|---|---|---|
| Mobile | Flutter | 3.44 |
| Mobile | Dart SDK | ^3.5.4 |
| Mobile | sqflite (on-device SQLite), path, path_provider | 2.0 / 1.8 / 2.1 |
| Mobile | shared_preferences | 2.3 |
| Mobile | FlutterFire: core, auth, Firestore, storage | 3.3 / 5.1 / 5.2 / 12.1 |
| Mobile | google_sign_in, sign_in_with_apple | 6.2 / 6.1 |
| Mobile | image_picker, image_cropper | 1.0 / 7.1 |
| Mobile | intl, uuid | 0.17 / 4.5 |
| Mobile | font_awesome_flutter, cupertino_icons | 11.0 / 1.0 |
| iOS | Minimum iOS, iPhone and iPad | 12.0 |
| Cloud | Firebase Authentication, Cloud Firestore (profile records), Cloud Storage for Firebase (profile photos) | - |
| Tests | flutter_test, integration_test; sqflite_common_ffi for database tests | - |
| Lints | flutter_lints | 5.0 |
| Builds | Xcode | - |

## How we build

DecideMate Pro is built by Solidev Electrosoft with an AI-assisted team. Each team member is an AI with one role:

- **Asha**, AI project manager
- **Arjun**, AI developer: picks up a ticket and opens a draft pull request
- **Kabir**, AI pull request reviewer
- **Meera**, AI tester
- **Naina**, AI growth lead

A person, Davinder, approves and merges every change. Nothing reaches production without that approval.

Team activity: https://github.com/erdavinder2307/ai-team-stats

## Sample module

[`sample/`](sample/) holds one small, self-contained Dart module: a **decision matrix**, a weighted pros-and-cons scorer.
Rate each option on each criterion, say how much each criterion matters, and it returns a 0 to 100 score for every
option, a ranking where ties are shown as ties (1, 1, 3) and not hidden, and a split of each score by criterion. It also
tells you how fragile the win is: the exact weight changes, easiest first, that would make the winner lose. A tie is
broken with a seeded, unbiased pick, so the same inputs and seed give the same answer on every device. It is a pure
function of its inputs, with no storage, no network and no clock, and it refuses bad input with a clear error.
71 unit tests. Written fresh for this showcase; it is generic and is not product code.

```bash
cd sample
dart pub get
dart test
```

## License

The code in `sample/` is released under the [MIT License](LICENSE).
DecideMate Pro itself, its name, design and source code, is proprietary to Solidev Electrosoft and is not covered by this license.
