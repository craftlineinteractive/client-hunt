# clienthunt

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Integration tests

`integration_test/` holds eight on-device smoke flows over the real app: cold
start and tab state, a free search through the rewarded test ad, Lead Detail
edits, Saved list/tag/filter/delete, the Filters Pro gate, export, Settings
(theme, defaults, clears), and the badge/caption filter count parity.

```bash
# Every flow, on one connected device or emulator.
flutter test integration_test -d <device-id>

# A single flow by its description prefix.
flutter test integration_test -d <device-id> --plain-name "4. Saved"
```

`flutter test integration_test` builds and installs a debug APK first, so it
needs a running emulator or device and takes a few minutes per run.

Each flow starts from `pumpApp` in `integration_test/support/app_harness.dart`,
which pumps `ClientHuntApp` inside its own `ProviderScope` with:

- fresh in-memory fakes for leads, lists, settings, quota, subscriptions,
  history, share, contact launching and store actions, so flows never share
  state;
- zero-latency fakes and a fixed clock (`kTestNow`);
- rewarded ads through the labelled test ad page with a zero countdown
  (`kInstantAds`), so a flow never waits on an ad;
- `debugToolsEnabledProvider` enabled, so the debug tool entry points exist.

No network call, purchase or real ad request is made. Flows keep to the same
store and UI the widget tests use, and every step goes through the public
widgets, not the controllers directly (the harness only reads state to assert).

### Keys added for the suite

- `home-niche-suggestion-<label>` and `home-city-suggestion-<label>`: the Home
  typeahead rows, so `enterSearch` picks a suggestion instead of the raw text.
