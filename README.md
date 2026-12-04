<p align="center">
  <img src="docs/media/banner.jpg" alt="DecideMate Pro: write down your options, spin the dial, and let it decide" width="100%">
</p>

# DecideMate Pro

<p>
  <a href="https://apps.apple.com/app/id6738579894"><img alt="Download on the App Store" src="https://img.shields.io/badge/App_Store-Download-0D96F6?logo=apple&logoColor=white"></a>
  <img alt="iPhone and iPad" src="https://img.shields.io/badge/iPhone_%2B_iPad-000000?logo=apple&logoColor=white">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white">
</p>

A decision-helper app: write down your options, spin the dial, and see which one comes up.

Made by Solidev Electrosoft, a small product studio in India: https://solidevelectrosoft.com

> This repository is a showcase. The product code is private. Here you will find what the product does,
> how it is built, how our team works, and one small open-source sample module.

## Get the app

- App Store (iPhone and iPad): https://apps.apple.com/app/id6738579894

## Screenshots

Screenshots from the App Store listing (version 1.0.1).

<p align="center">
  <img src="docs/media/screenshots.jpg" alt="App screenshots" width="100%">
</p>

## What it does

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

## Architecture

```mermaid
flowchart LR
    subgraph Phone["Phone"]
        UI["Mobile app<br/>Flutter, Cupertino style"]
        DB[("Local database<br/>lists, options, spin history")]
        PREFS[("Preferences")]
    end

    UI <--> DB
    UI <--> PREFS
```

Design rules that run through the code:

- **Decisions are stored on the device.** Lists, options and spin history are read and written in an on-device database. No account and no server are needed.
- **Look back without a backend.** The dashboard, insights and history are worked out on the device from the stored spin history.

## Tech stack

| Layer | Technology |
|---|---|
| Mobile | Flutter |
| Mobile | Dart SDK |
| Mobile | sqflite (on-device SQLite), path, path_provider |
| Mobile | shared_preferences |
| Mobile | intl, uuid |
| Mobile | font_awesome_flutter, cupertino_icons |
| iOS | iPhone and iPad |
| Tests | flutter_test, integration_test; sqflite_common_ffi for database tests |
| Lints | flutter_lints |
| Builds | Xcode |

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
