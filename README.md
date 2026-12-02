<p align="center"><img src="assets/icon.png" width="132" alt="Kickstarter"></p>
<h2 align="center"><b>Kickstarter</b></h2>
<h4 align="center">Kickstarter's open-source iOS app, rebuilt natively for HarmonyOS.</h4>

<p align="center"><img src="assets/badges.svg" width="739" alt="HarmonyOS &#183; ArkTS / ArkUI, API 24 &#183; zero runtime dependencies &#183; Apache-2.0 &#183; unofficial port"></p>

> ### Please read this first
>
> This is an unofficial community port. It is not affiliated with, endorsed by, or supported by
> Kickstarter, PBC. If something here is broken, it is broken here. Do not open an issue upstream
> or contact Kickstarter support about it.
>
> The name Kickstarter, the logo and the wordmark are trademarks of Kickstarter, PBC. The Apache
> License covers the source code, not the name and not the artwork. Both are used here only to say
> what this is a port of, and both will change if Kickstarter would rather we did not use them.

<p align="center"><a href="#screenshots">Screenshots</a> &bull; <a href="#install">Install</a> &bull; <a href="#known-limits">Known limits</a> &bull; <a href="#function-list">Function list</a> &bull; <a href="#license">License</a></p>

<hr>

Kickstarter for iOS is the app for discovering and backing creative projects on Kickstarter. Kickstarter
published its source as [kickstarter/ios-oss](https://github.com/kickstarter/ios-oss). This repository is
that app rewritten for HarmonyOS in ArkTS, against ArkUI. It has the same onboarding, Explore with its sorts
and filters, search with the category, status, location, amount and goal filters, the project page with its
Overview, Campaign, FAQ and Risks tabs, comments and updates, the video feed, the rewards and add-ons screens
of the pledge flow, Activity, Profile, messages and settings, and it talks to the same Kickstarter GraphQL API.
It ships in English, German, Spanish, French and Japanese.

This port is based on Kickstarter for iOS 5.38.0 (upstream tag
[`5.38.0`](https://github.com/kickstarter/ios-oss/tree/5.38.0)).
If you are on an iPhone, use the official app instead. This port exists for people whose phone runs
HarmonyOS and who want to read the source of the same app on it.

## Screenshots

<p align="center">
<img src="assets/screenshots/1.jpeg" width="150">
<img src="assets/screenshots/2.jpeg" width="150">
<img src="assets/screenshots/3.jpeg" width="150">
<img src="assets/screenshots/4.jpeg" width="150">
<img src="assets/screenshots/5.jpeg" width="150">
</p>

The projects in these screenshots were live on Kickstarter when they were taken. Their names, images and
campaign text belong to their creators.

## Install

There is no prebuilt package here. You build it and sign it yourself, which also means the package
carries your certificate and your device list rather than someone else's.

You need DevEco Studio 6.x with the HarmonyOS SDK 6.1.1 (API 24), a Huawei developer account,
and a phone running HarmonyOS.

1. Clone this repository and open the folder in DevEco Studio.
2. Go to **File > Project Structure > Signing Configs**. Sign in, connect the device, and let
   DevEco generate a signature. The bundle name is `com.etspworks.Kickstarter.hmos`.
3. Build it: **Build > Build Hap(s)/APP(s) > Build Hap(s)**. The package lands in
   `entry/build/default/outputs/default/`.
4. Install and launch it:

```bash
hdc install -r entry-default-signed.hap
hdc shell aa start -a EntryAbility -b com.etspworks.Kickstarter.hmos
```

A generated debug signature only installs on the devices registered to it, and it expires. When it
does, open the same dialog and generate it again.

The debug build also has upstream's **Beta tools** screen (feature flags, test push notifications,
design system pages). The release build leaves it out, as upstream's release build does.

## Known limits

- **You cannot log in, so you cannot back a project.** The open-source iOS app ships placeholder keys
  for Kickstarter's v1 API (`api.com`, client id `deadbeef`), and this port keeps them in
  `entry/src/main/ets/api/Config.ets`. Logging in, pledging, saving, Activity, Profile, messages and
  settings all need that API and a real client id, which only Kickstarter can give out. The screens are
  there and open; what they load from the API stays empty or fails.
- **Explore's project list stays empty** for the same reason: it comes from the v1 API. Search, project
  pages, campaigns, FAQ, risks, comments, the video feed and the rewards list use the GraphQL API and work
  without keys. To find projects, use the **Search** tab.
- Sign in with Apple has no HarmonyOS counterpart that Kickstarter accepts. Its place holds a "Continue with
  HUAWEI ID" button that says HUAWEI ID sign-in is not supported, because Kickstarter's backend only accepts
  Apple authorization codes.
- No push notifications. Braze and Apple push have no HarmonyOS service here, so nothing arrives while the
  app is closed. Statsig and Firebase feature flags fall back to their defaults without keys.
- Apple Pay does not exist on HarmonyOS.
- HarmonyOS has no per-app language setting; the app follows the phone language.
- It was built and tried on a phone. Tablets are declared but have not been tried.

## Function list

The function list was built from the upstream source of Kickstarter for iOS 5.38.0: 13 main features (what the app's store text promises), then one row for each thing a person can
check on a phone. Every row was then run on a HarmonyOS phone next to the iOS app in the Simulator: ✅ the two
behave the same, ⚠️ they differ because HarmonyOS works differently, 🔒 it could not be checked. Almost every
🔒 row needs a logged-in Kickstarter account or the v1 API keys that the open-source app withholds, so it
cannot be checked on the iOS build either.

| Category | Rows | ✅ | ⚠️ | 🔒 |
|---|---:|---:|---:|---:|
| Main features | 13 | 3 | 0 | 10 |
| App shell and onboarding | 29 | 20 | 1 | 8 |
| Explore | 23 | 5 | 0 | 18 |
| Activity | 13 | 1 | 0 | 12 |
| Project page | 28 | 11 | 0 | 17 |
| Comments and updates | 11 | 1 | 0 | 10 |
| Search and filters | 17 | 15 | 0 | 2 |
| Video feed | 11 | 7 | 0 | 4 |
| Log in and sign up | 19 | 3 | 0 | 16 |
| Pledging and managing a pledge | 44 | 15 | 0 | 29 |
| Profile, messages and settings | 39 | 0 | 0 | 39 |
| Beta tools (debug build only) | 9 | 8 | 1 | 0 |
| **Total** | **256** | **89 (35%)** | **2** | **165** |

Of the 13 main features, 3 are ✅ (open a project page, search, read updates) and 10 are 🔒. Of the 165 🔒
rows, 146 need a login or the v1 API keys; the other 19 need something that could not be set up on both
phones (no network, a failed server request, a vibration to observe, a kind of project that was not live).
None of the rows that could be checked failed.
The full list, one row per function with a note wherever the port differs, is in
[docs/FUNCTION_LIST.md](docs/FUNCTION_LIST.md), and with each row's steps and source places in
[docs/FUNCTION_LIST.xlsx](docs/FUNCTION_LIST.xlsx).

## License

Apache-2.0, the same as upstream. `LICENSE` is the upstream file, unchanged:

```
Copyright 2016-present Kickstarter, PBC.
```

Everything written for HarmonyOS is released under those same terms. `NOTICE` lists what came over from
upstream (strings, animations, GraphQL queries, design-system colors and images), the Inter typeface that
ships inside the app (SIL Open Font License 1.1), and which upstream libraries are not part of this port.

More about the upstream app: [github.com/kickstarter/ios-oss](https://github.com/kickstarter/ios-oss)
