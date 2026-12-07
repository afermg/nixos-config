# Home Assistant

## Current setup: ix

The home controller runs **Home Assistant Core on ix**. The system imports
`nixosModules.ix` from the separate `home-assistant-config` repository. Nix manages services,
integration dependencies and lighting rules; HA keeps accounts, device identities,
editable scenes, dashboards and preferences in `/var/lib/hass`. This is not HA OS:
there is no Supervisor/add-on store. Preserve existing state; do not re-onboard or
re-pair devices when rebuilding.

- **Access:** home Wi-Fi uses `http://192.168.1.162:8124` (DHCP address). A narrowly
  scoped IPv4 LAN proxy forwards to `127.0.0.1:8123`; remote access uses a pinned
  SSH tunnel to ix. Keep HA authentication; do not expose these ports publicly.
- **Matter/Thread:** one ZBT-2 radio, native OTBR and Matter Server, with private
  runtime state and loopback management APIs. `thread.nix` in the Home Assistant repository
  also provides the matching Matter OTA helper and Ethernet-scoped mDNS.
- **Lighting:** six white-spectrum bulbs. BILRESA **1/2 control bedroom only**;
  **3/4 control living+kitchen**, with equal brightness for lit lamps. Bathroom is
  independent. Double-click cycles **Off / Medium / Full** within the group;
  the cross-group legacy scene is retired and living/kitchen has a100% Full scene.
  Manual adjustments automatically latch persistent **Manual** mode. Motion and
  clock changes cannot override it; top-long toggles living/kitchen's mode
  (bedroom has no motion mode). Global All off rearms both motion zones in Automatic after **two minutes**.
  Repeated presses restart both timers; later manual input still wins. Living/kitchen
  presets cycle all Mid → all High → living-only Mid → living-only High → Off,
  with kitchen off in the living-only scenes. White controls and
  Kelvin favourites remain; the redundant Rooms dashboard stays removed.
- **Motion:** living/kitchen turns on below **40 lux**, then off after **10 clear
  minutes**. Bathroom uses **20% midnight–07:00 / 80% otherwise**, at 2700 K in
  `America/New_York`, with a **five-minute** vacancy timer. Activation requires
  occupancy and a valid lamp-off sample below **50 lux**. When the manual-off
  pause expires, the lamp can relight without a new motion edge if the sensor
  still reports occupancy. Select **Manual** to stop automatic relighting.
- **History:** records all current appliance power/energy meters (fridge,
  TV/setup and Moby) plus every ALPSTUGA environmental measurement: **temperature,
  humidity, CO₂, PM2.5 and air-quality status**. Numeric measurements support
  long-term statistics; categorical air quality uses ordinary state history.
  New sensors accumulate history from inclusion onward, with no backfill.
  Earlier meter catch-up spikes do not represent instantaneous power surges.
- **Cleaning:** the **Cleaning** dashboard offers user-started whole-home
  vacuum-then-mop and cancel/dock. A fresh successful completion record—not merely
  docking—is required before mopping. No automatic start or restart resumption.
- **Sonos:** callbacks use TCP1400, restricted to the IPv4 home LAN on `end0`.

See `LIGHTING.md`, `ROBOROCK.md`, and `HOME_ASSISTANT_BACKUP.md` in the
Home Assistant repository, and [ix access](../machines/ix/README.md) here.
The backup proposal is **not a verified consistent, off-device backup**. Protect HA, Matter and Thread state together;
Git alone is insufficient. Mocked lighting tests are not physical button
validation. A physical owned vacuum-then-mop run has not been validated.

## Building the split configuration

The system flake pins `afermg/home-assistant-config` in `flake.lock`. Build ix
normally; the split does not require moving any live state. To test local edits
before updating the pin, use:

```sh
nix build .#nixosConfigurations.ix.config.system.build.toplevel \
  --override-input home-assistant-config git+file:///absolute/path/to/home-assistant-config
```

## Moby retirement

Moby no longer imports or enables Home Assistant; ix is the home controller.
The former standalone Moby module and its setup instructions have been removed.
This is a repository configuration change only: it does not stop a running Moby
service or delete `/var/lib/hass`. Applying the change to Moby requires a
separately approved system deployment; any retained application data remains
untouched. No ix deployment, state migration, onboarding or re-pairing is needed.
