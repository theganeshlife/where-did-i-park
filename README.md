<p align="center"><img src="docs/icon.png" width="96" alt="Where Did I Park icon"></p>

<h1 align="center">Where Did I Park</h1>

<p align="center">Save exactly where you parked, then find your way back by foot, car, bike, bus, train or tram.<br>Free, no account, no ads. Android.</p>

<p align="center">
  <img src="docs/screenshots/02-map.png" width="200" alt="Map with your parked vehicle and your location">
  <img src="docs/screenshots/03-directions.png" width="200" alt="Choose walk, bus, train, tram, drive, cycle or motorbike">
  <img src="docs/screenshots/04-details.png" width="200" alt="Photo, time limit and note">
</p>
<p align="center">
  <img src="docs/screenshots/05-history.png" width="200" alt="History with date filters">
  <img src="docs/screenshots/06-history-detail.png" width="200" alt="Details of a past parking">
  <img src="docs/screenshots/08-vehicle-editor.png" width="200" alt="Add your vehicle: type, colour and plate">
</p>
<p align="center">
  <img src="docs/screenshots/07-vehicles.png" width="200" alt="My vehicles">
  <img src="docs/screenshots/09-about.png" width="200" alt="About, version and build">
</p>

## Features

- **Locate me**: finds your exact position and shows it as a blinking dot on the map.
- **I parked here**: saves the exact coordinates, time, street address and the vehicle you were driving.
- **Photo of the spot**: take a picture of the bay, level or sign right after parking.
- **Time limit**: no limit, a duration on an hours and minutes dial, full day, or a custom end time. You get a notification 15 minutes before the time runs out.
- **15 m alerts**: a short ting and a vibration when you walk more than 15 m away from your vehicle, and again when you get back within 15 m.
- **End parking**: when you're back at the vehicle, the app asks whether to end the parking and saves it to history.
- **Take me to my vehicle**: choose Walk, Bus · Train · Tram, Drive, Cycle or Motorbike and Google Maps opens with directions to your saved spot.
- **History**: date, time, duration and location of every parking. Filter by today, this week, this month, this year or a custom date range.
- **My vehicles**: sedan, hatchback, SUV, pickup, van, truck, motorbike or scooter, in 11 colours, with name and number plate. The map shows your own vehicle.
- Quiet light and dark look, gentle animations, 1.5 second loading screen.

## Install

1. Download the latest APK from [Releases](https://github.com/theganeshlife/where-did-i-park/releases/latest).
2. Open it on your Android phone and allow installing from your browser or file manager if asked.
3. Open **Where Did I Park** and allow location and notifications.

Requires Android 6.0 or newer. Nothing else to set up.

## Updates

The app checks for new versions when it opens and from **About → Check for updates**. Tap **Update**, open the downloaded APK and Android installs it over the current version. Your spots, photos and vehicles stay.

## Privacy

- No account, no ads, no analytics, no tracking.
- Your spots, photos and vehicles are stored only on your phone.
- Location is used to save your spot and for the 15 m alerts. While a vehicle is parked, Android shows a notification so you always know location is in use. End the parking and it stops.
- Map tiles are loaded from OpenStreetMap. Directions open in Google Maps.

## Version and build

The version follows `MAJOR.MINOR.PATCH` (for example `1.0.0`). The build number is the build time in Melbourne as `HHMMDDMMYYYY`; `060005122026` means 06:00 on 5 December 2026. Both are shown on the About screen.

## Build from source

```bash
flutter create --platforms=android --org com.gacharya --project-name where_did_i_park .
rm -f test/widget_test.dart
python3 tool/patch_platforms.py
flutter run
```

Release builds are made by GitHub Actions (`.github/workflows/build.yml`).

## Contributors

- **[Ganesh Acharya](https://github.com/theganeshlife)**: creator and owner; idea, design direction, testing and maintenance ([gacharya.com](https://gacharya.com))
- **[Claude](https://www.anthropic.com/claude)** (Anthropic): co-developer; wrote much of the code, scripts and documentation using Claude Code

## Licence

[MIT](LICENSE) © 2026 Ganesh Acharya

If the app saves you a search around the car park, [buy me a plate of momo](https://buymemomo.com/gacharya).

Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)
