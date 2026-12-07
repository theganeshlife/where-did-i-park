<p align="center"><img src="docs/icon.png" width="96" alt="Where Did I Park? icon"></p>

<h1 align="center">Where Did I Park?</h1>

<p align="center">Save exactly where I parked, then find my way back to it, on foot, by car, bike, bus, train or tram.<br>Free and open source. No account, no ads, no tracking. Android.</p>

<p align="center">
  <a href="https://github.com/theganeshlife/where-did-i-park/releases/latest"><b>Download the Android app</b></a> ·
  <a href="https://theganeshlife.github.io/where-did-i-park/"><b>Use it in the browser</b></a> ·
  <a href="#features">Features</a> ·
  <a href="#how-to-use-it">How to use it</a> ·
  <a href="#privacy-and-permissions">Privacy</a> ·
  <a href="#disclaimer">Disclaimer</a>
</p>

<p align="center">
  <img src="docs/screenshots/02-map.png" width="200" alt="Map with my parked vehicle and my location">
  <img src="docs/screenshots/03-directions.png" width="200" alt="Find my way back with Google Maps">
  <img src="docs/screenshots/04-details.png" width="200" alt="Photo, time limit dial and note">
</p>
<p align="center">
  <img src="docs/screenshots/05-history.png" width="200" alt="My history with date filters">
  <img src="docs/screenshots/06-history-detail.png" width="200" alt="Details of a past parking">
  <img src="docs/screenshots/08-vehicle-editor.png" width="200" alt="Add my vehicle: type, colour and plate">
</p>
<p align="center">
  <img src="docs/screenshots/07-vehicles.png" width="200" alt="My vehicles">
  <img src="docs/screenshots/09-about.png" width="200" alt="About, version, build and updates">
</p>

## Why

Car parks, airports, stadiums, unfamiliar streets: it's easy to forget where the car is. Where Did I Park? saves the exact spot with one tap, reminds me before my parking time runs out, and gets me back to the vehicle, even when I've left by bus, train or tram and come back hours later.

## Features

**Saving a spot**
- **Locate me**: finds my exact position and shows it as a blinking blue dot. Accuracy (± metres) is shown before saving.
- **I parked here**: saves the precise coordinates, the time and the street address (looked up by the phone itself), linked to the vehicle I was driving.
- **Photo of the spot**: take a picture of the bay number, level or a landmark straight after parking.
- **Note**: a short note such as "Level 3, bay B12".
- **Time limit**: *No limit*, *Duration* (an hours and minutes dial), *Full day* (until 11:59 pm), or *Custom* (pick the end time on a clock dial).

**While parked**
- **Reminder** 15 minutes before the time limit runs out, even if the app is closed.
- **15 m alerts**: a short ting and a vibration when I go more than 15 m away from my vehicle, and again when I come back within 15 m.
- **End parking**: when I'm back at the vehicle the app asks whether to end the parking and save it to my history. It can also be ended any time with ✓.
- **Map** with my vehicle's own icon, my position, a dashed line between them, the distance and the direction.

**Find my way back**
- Shows how far away and in which direction the vehicle is, then **Navigate with Google Maps** opens turn-by-turn directions to the saved spot. In Google Maps I choose walking, public transport (bus, train, tram, metro, ferry), driving, cycling or motorbike.

**My history**
- Every parking with date, start and end time, duration, address, coordinates and accuracy, vehicle, time limit, note and photo.
- Filters: today, this week, this month, this year, all, or a custom date range.
- Total time parked for the selected period. Swipe left to delete an entry.

**My vehicles**
- Sedan, hatchback, SUV, pickup, van, truck, motorbike or scooter, in 11 colours, with a name and number plate.
- One vehicle can be the default. The map pin and lists show the vehicle's own shape and colour.

**Look and feel**
- Liquid Glass style: translucent, blurred panels, floating capsule controls, smooth continuous corners and gentle animations. Light and dark mode follow the phone.
- 1.5 second loading screen.

**Updates**
- The app checks GitHub for a newer version when it opens and from **About → Updates**. Tap **Update**, open the downloaded APK, and Android installs it over the current version. Spots, photos and vehicles stay.

## How to use it

1. **Install** the APK (see below), open the app and allow location. Allow notifications too if you want the reminders and the 15 m alerts.
2. *(Optional)* Tap the car icon at the top → **Add my vehicle**: choose the type and colour, and add a name and plate.
3. When I park: tap **I parked here**. Add a photo, a time limit and a note if I need them, then **Save**.
4. Walk away. My phone tings once I'm 15 m from the vehicle. A small notification stays while the vehicle is parked; that's Android showing that location is in use.
5. To go back: open the app and tap **Find my way back** → **Navigate with Google Maps**.
6. Back at the vehicle, the phone tings again and the app asks to end the parking. The spot moves to **My history** (clock icon).

## Install

1. Download the latest `WhereDidIPark-<version>-<build>.apk` from [Releases](https://github.com/theganeshlife/where-did-i-park/releases/latest).
2. Open it on the Android phone. If asked, allow installing apps from the browser or file manager.
3. Open **Where Did I Park?**

Requirements: Android 6.0 or newer, GPS. Internet is needed for map tiles, addresses, Google Maps directions and update checks; saving a spot works offline.

## Use it in the browser

No install needed: open **[theganeshlife.github.io/where-did-i-park](https://theganeshlife.github.io/where-did-i-park/)** on any phone (Android or iPhone) or computer and allow location. To keep it on the home screen, use the browser's **Add to Home Screen** (Safari: Share → Add to Home Screen; Chrome: ⋮ → Add to Home screen).

The browser version saves spots, photos, notes, time limits, vehicles and history the same way, with these differences, because browsers don't allow more:

| | Android app | Browser |
|---|---|---|
| Save spot, photo, note, vehicles, history | ✓ | ✓ (stored in that browser on that device) |
| Distance, direction, Navigate with Google Maps | ✓ | ✓ |
| 15 m ting and vibration | ✓ also with the screen off | Only while the page is open; no sound or vibration |
| "Back at my vehicle, end parking?" | ✓ | While the page is open |
| Reminder 15 min before the time limit | ✓ notification, even when closed | In-page message, only while the page is open |
| In-app updates | ✓ | Always the latest version |

Clearing the browser's site data deletes the spots saved in the browser.

## Privacy and permissions

- No account, no ads, no analytics, no tracking, no servers of my own.
- Spots, photos, notes and vehicles are stored only on the phone. Uninstalling the app deletes them.
- The app talks only to: OpenStreetMap (map tiles), Android's built-in geocoder (street address), GitHub (update check), and Google Maps when I tap **Navigate with Google Maps**.

| Permission | Why |
|---|---|
| Location (precise, while using the app) | Save the exact spot, show my position, distance and direction |
| Foreground service (location) | Keep the 15 m alerts working with the screen off while a vehicle is parked; Android shows a notification while it runs |
| Notifications | Time-limit reminder and 15 m alerts |
| Alarms and reminders | Deliver the time-limit reminder on time |
| Run at startup | Restore a scheduled reminder after the phone restarts |
| Vibrate, wake lock | Alert vibration; keep location updates running while parked |
| Internet | Map tiles, addresses, update check |

The camera is opened through Android's own camera app; Where Did I Park? doesn't ask for camera permission. It never asks for background ("all the time") location.

## Tips and troubleshooting

- **Alerts or reminders are late or missing**: some phones stop apps in the background to save battery. Settings → Apps → Where Did I Park? → Battery → *Unrestricted*. Also allow notifications and *Alarms and reminders*.
- **Position looks off**: GPS is weaker indoors and in multi-level car parks. Save the spot where the sky is visible if possible, and add a photo or note with the level and bay.
- **"App not installed" when updating**: the new APK must be signed with the same key as the installed one. Builds made before the first release used a temporary key; uninstall that build once, then install the release.
- **Map is blank**: map tiles need an internet connection. Saved spots and history still work.

## Disclaimer

Where Did I Park? is provided free, "as is", without warranty of any kind (see the [MIT licence](LICENSE)).

- Locations come from the phone's GPS and can be off by several metres or more, especially indoors, underground or between tall buildings.
- Reminders and alerts depend on the phone's settings, battery saving, connectivity and Android itself, and may arrive late or not at all. **Always check parking signs, meters and permits yourself.** The app's time limit is a personal reminder, not a parking permit or ticket.
- The authors are not responsible for parking fines, towing, damage, theft, lost vehicles, missed transport or any other loss.
- Don't use the app while driving. Follow road rules and stay aware of your surroundings while walking in car parks and on roads.
- Directions are provided by Google Maps and map data by OpenStreetMap; their accuracy and availability are outside this project's control.
- Not affiliated with, endorsed by or sponsored by Google, Apple, OpenStreetMap or any parking operator. "Liquid Glass" describes the visual style only.

## Version and build

The version follows `MAJOR.MINOR.PATCH` (for example `1.0.0`). The build number is the build time in Melbourne as `HHMMDDMMYYYY`: `060005122026` means 06:00 on 5 December 2026. Both are shown on the About screen. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Build from source

Needs Flutter (stable) and the Android SDK.

```bash
flutter create --platforms=android --org com.gacharya --project-name where_did_i_park .
rm -f test/widget_test.dart
python3 tool/patch_platforms.py
flutter run
```

`tool/patch_platforms.py` adds the permissions, app id, icons, splash colour and alert sound to the generated `android/` folder. Release APKs are built by GitHub Actions ([`.github/workflows/build.yml`](.github/workflows/build.yml)) and signed with the project key from repository secrets; a new version in `pubspec.yaml` publishes a GitHub Release with the APK and `version.json` for the in-app update check.

| Folder | Contents |
|---|---|
| `lib/screens` | Home map, parking details, My history, My vehicles, About, loading screen |
| `lib/widgets` | Liquid Glass components, map layers, vehicle drawings |
| `lib/store.dart` | On-device storage of spots and vehicles |
| `lib/location_hub.dart` | Location and 15 m alerts |
| `lib/notifications.dart` | Reminders and alerts |
| `lib/updater.dart` | Update check |
| `tool/` | Android project setup, icons and sound |

## Contributors

- **[Ganesh Acharya](https://github.com/theganeshlife)**: creator and owner; idea, design direction, testing and maintenance ([gacharya.com](https://gacharya.com))
- **[Claude](https://www.anthropic.com/claude)** (Anthropic): co-developer; wrote much of the code, scripts and documentation using Claude Code

## Licence

[MIT](LICENSE) © 2026 Ganesh Acharya

The bundled Inter font is licensed under the SIL Open Font License 1.1 ([assets/fonts/OFL.txt](assets/fonts/OFL.txt)). Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).

## Support

If the app saves you a search around the car park, [buy me a plate of momo](https://buymemomo.com/gacharya).
