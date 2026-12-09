# Wireless Deck

Native Objective-C/UIKit control surface for rootful iOS 9 / ARMv7 (iPad 2). Independent of other Ryvor apps. Phase 1 development preview, not a production release.

## Using the deck
- Edit mode: tap any slot to set a title, text icon, six-digit background/foreground hex colours, action, endpoint and optional JSON payload. Blank slots are editable. Move swaps slots within a page; Clear removes a slot and its secret.
- Grid: configure 1–8 rows and columns per page. Resizing changes the visible area; hidden slots are retained by coordinates and recover on expansion.
- Add, rename and remove pages. Previous/next and page-jump actions navigate locally. Run mode never edits a key. Config is saved locally.
- Actions: page jump, Home Assistant service POST, Bitfocus Companion POST, general JSON GET/POST, explicit app URL scheme. Credentials are entered separately and saved in the app-specific Keychain, never in page preferences.
- For HA use https://YOUR_HOST/api/services/light/toggle and {"entity_id":"light.kitchen"} as JSON; enter a HA token without the Bearer prefix. HTTPS with system trust is required for secrets. A trusted local TLS gateway may be necessary for iOS 9.
- For Bitfocus Companion use http://192.168.x.x:8000/api/location/1/0/2/press (substitute your private IPv4 address and port). HTTP is restricted to private IPv4 and requires a confirmation for every command; no tokens, URL query, or fragment over HTTP. HTTPS also works. A 2xx response confirms HTTP acceptance, not device state.
- Smart/Kitchen Assistant and custom desktop integrations can use configurable JSON endpoints or registered app URL schemes when those apps actually expose them. No invented integration protocol or arbitrary shell execution. Elgato desktop integration is not yet implemented.
- No automatic retries; commands are not queued offline. A timeout may mean the command executed but its reply was lost.

## Build
Pinned source-linked Legacy iOS Kit submodule. Set up access to the private kit, run git submodule update --init, use Theos with iOS 9.3 SDK, then:
```sh
make package FINALPACKAGE=1 THEOS_PACKAGE_FORMAT=deb THEOS_PACKAGE_COMPRESSION=gzip
python3 vendor/Legacy-iOS-Kit/scripts/verify_package.py packages/*.deb --package uk.co.ryvor.wirelessdeck --app WirelessDeck
```
CI uses self-hosted macOS for Foundation tests and Linux for ARMv7 packaging. Configure repository secret LEGACY_KIT_TOKEN with read-only access to both repos for checkout. No automatic Zebra publication. Verify on iPad before distribution.

## Next phases
1. Native deck, per-page layouts, editable buttons, manual endpoints (this PR).
2. Named connections, HA entity discovery/state feedback, Companion feedback and discovery.
3. Desktop bridge (Windows/macOS/Linux), approved hotkeys/media/OBS actions, Elgato SDK plugin feasibility and integration.
4. Versioned Smart/Kitchen Assistant contracts, multi-actions, press/hold, icon image import, drag and drop, profiles and backup.
5. Real iPad install/upgrade, Wi-Fi reconnect and latency validation, Zebra publishing.
