# Overture for iOS

Overture is a dating app built around slower, more intentional matching. This repository is the native iOS client, written in SwiftUI. The API lives in [kehindeBankole/overture-server](https://github.com/kehindeBankole/overture-server).

## Walkthrough

Sign-up and onboarding with a new account, then Discover, a full profile, Matches and My Profile.

<img src="docs/screenshots/walkthrough.gif" width="300" alt="Walkthrough from sign-up to using the app">

[Watch the walkthrough as an MP4](docs/screenshots/walkthrough.mp4)

### iPhone Duo

The same app on iPhone Duo: Home and Profile on the folded cover screen, then again after unfolding to the large inner screen.

<img src="docs/screenshots/iphone-duo.gif" width="600" alt="Overture on iPhone Duo, folded and then unfolded">

[Watch the iPhone Duo recording as an MP4](docs/screenshots/iphone-duo.mp4)

## Screens

<table>
  <tr>
    <td><img src="docs/screenshots/welcome.png" width="200" alt="Welcome"></td>
    <td><img src="docs/screenshots/home.png" width="200" alt="Home"></td>
    <td><img src="docs/screenshots/discover.png" width="200" alt="Discover"></td>
    <td><img src="docs/screenshots/matches.png" width="200" alt="Matches"></td>
  </tr>
  <tr>
    <td align="center">Welcome</td>
    <td align="center">Home</td>
    <td align="center">Discover</td>
    <td align="center">Matches</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/chat.png" width="200" alt="Chat"></td>
    <td><img src="docs/screenshots/profile.png" width="200" alt="My profile"></td>
    <td><img src="docs/screenshots/notifications.png" width="200" alt="Notifications"></td>
    <td></td>
  </tr>
  <tr>
    <td align="center">Chat</td>
    <td align="center">My profile</td>
    <td align="center">Notifications</td>
    <td></td>
  </tr>
</table>

### Profile page

The full profile you see when you tap a card in Discover.

<table>
  <tr>
    <td><img src="docs/screenshots/profile-detail.png" width="200" alt="Profile"></td>
    <td><img src="docs/screenshots/profile-detail-more.png" width="200" alt="Prompts and details"></td>
    <td></td>
    <td></td>
  </tr>
  <tr>
    <td align="center">Profile</td>
    <td align="center">Prompts and details</td>
    <td></td>
    <td></td>
  </tr>
</table>

### Sheets

<table>
  <tr>
    <td><img src="docs/screenshots/sheet-birthday.png" width="200" alt="Confirm date of birth"></td>
    <td><img src="docs/screenshots/sheet-community-rules.png" width="200" alt="Community Rules"></td>
    <td><img src="docs/screenshots/sheet-edit-profile.png" width="200" alt="Edit profile"></td>
    <td></td>
  </tr>
  <tr>
    <td align="center">Confirm date of birth</td>
    <td align="center">Community Rules</td>
    <td align="center">Edit profile</td>
    <td></td>
  </tr>
</table>

The people in the screenshots and the walkthrough are sample profiles from the server's seed script.

## Features

- **Onboarding:** email sign-up and log in, password reset by emailed code, date of birth with an age check, gender and who you want to meet, community rules, and a first photo.
- **Discover:** one profile at a time. Swipe or tap to like, pass or save. A mutual like opens a match screen.
- **Matches and chat:** new matches and conversations in one list. Chat has message grouping, replies, tapback reactions, a typing indicator and read state, all live over a WebSocket.
- **Home:** a daily summary with who likes you, new matches and a nudge to finish your profile.
- **Profile:** up to 6 photos, prompts, interests and personal details, shown the way other people see them.
- **Notifications** and **Settings** (dating mode, password, log out).

## Requirements

- Xcode 26 or later (the project is developed with Xcode 27)
- iOS 18.0 or later. On iOS 26 the app uses Liquid Glass for bars and buttons, and falls back to solid materials on older versions.
- No third-party dependencies

## Run it

1. Open `AIDating.xcodeproj`.
2. Pick the **AIDating** scheme and an iPhone simulator, then run.

The Debug build talks to the staging API (`https://staging.overture.kennybanks.dev`), so you don't need a backend running.

To run on a physical iPhone, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (git ignores it) and set `DEVELOPMENT_TEAM` to your Apple team ID.

### Against a local backend

1. Start the server. Follow the "Run locally" steps in [overture-server](https://github.com/kehindeBankole/overture-server), then run `bun run db:seed` to get sample profiles to swipe on.
2. In `Config/Local.xcconfig`, set `DEBUG_API_BASE_URL` to `http:/$()/localhost:3000` for the simulator, or to your Mac's local name (for example `http:/$()/your-mac.local:3000`) for a phone on the same Wi-Fi. iOS asks for Local Network access the first time.

## Build configurations

| Configuration | Scheme | API | Label in Settings |
| --- | --- | --- | --- |
| Debug | AIDating | `https://staging.overture.kennybanks.dev` (or your `Local.xcconfig` value) | Staging |
| Staging | AIDating Staging | `https://staging.overture.kennybanks.dev` | Staging |
| Release | AIDating (Archive) | Production URL, not live yet | none |

Each configuration reads its values from `Config/<Name>.xcconfig`. The app gets the API address from the `APIBaseURL` key in `Info.plist`, which Xcode fills in from the `API_BASE_URL` build setting.

## Project layout

```
AIDating/
  App/            App entry point, root view, dependency container
  DesignSystem/   Tokens (colors, type, spacing, motion), shared components and modifiers
  Features/       One folder per feature: model, service, views
  Networking/     API client, errors, token storage and refresh
AIDatingTests/    Swift Testing unit tests and test doubles
Config/           Info.plist, entitlements and per-configuration xcconfig files
```

Each feature talks to the server through a protocol (for example `ChatService`) with one live implementation. Tests swap in the doubles from `AIDatingTests/TestDoubles`. State lives in `@Observable` models on the main actor, and the project builds with Swift 6 strict concurrency.

## Tests

Press ⌘U in Xcode, or:

```bash
xcodebuild test -project AIDating.xcodeproj -scheme AIDating \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
