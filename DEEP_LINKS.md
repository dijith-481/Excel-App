# Excel 2026 — Deep Links & Event/Team QR Handoff

This guide is for the **web & release teams** to enable scanning Excel 2026 event and team-invite QR codes so they open:
- **Directly inside the Android app** when installed (no chooser popup).
- **On `excelmec.org`** in the browser when the app is not installed.

---

## 1. QR URL Format

The app generates these canonical URLs:

| Purpose | URL Format |
|---|---|
| Event detail page | `https://excelmec.org/events/<eventId>` |
| Team invite / join | `https://excelmec.org/events/<eventId>?teamCode=<teamId>` |

---

## 2. Host `/.well-known/assetlinks.json` on `excelmec.org`

Serve the JSON below at:

```
https://excelmec.org/.well-known/assetlinks.json
```

**Hosting requirements:**
- HTTP status **`200 OK`**
- **`Content-Type: application/json`**
- **No redirects** (must respond directly at that URL, not `301`/`302`)
- Publicly accessible over HTTPS (no auth)

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "org.excelmec",
      "sha256_cert_fingerprints": [
        "BB:EC:7C:59:95:98:7B:C3:93:F9:65:21:A7:26:DA:DC:49:AA:7A:08:82:7A:40:B4:0E:F8:D4:91:93:F0:DD:73",
        "C1:95:A2:5D:FE:82:B2:38:FA:11:1D:CA:D2:21:64:49:F4:CD:1B:05:F5:D3:41:4D:D4:98:E7:6F:48:62:B4:25",
        "02:9C:0E:92:47:E8:5B:C7:2F:2C:AC:68:70:C5:5F:A6:9D:34:D2:13:40:12:16:5B:F4:A3:24:DF:9E:41:A4:88"
      ]
    }
  }
]
```

> **Fingerprint reference:**
> - `BB:EC:7C:...DD:73` — **Google Play App Signing key** (production Play Store installs)
> - `C1:95:A2:...B4:25` — **Release / Upload keystore** (sideloaded release APKs)
> - `02:9C:0E:...A4:88` — **Debug keystore** (local debug testing; can be removed post-launch if desired)

---

## 3. Required Web Route & Team Registration QR Flow

Handle this route on `excelmec.org`:

- **`GET /events/:eventId`**
  - Optional query parameter: **`teamCode`** (integer team ID).

### A. Opening a Scanned Team Invite QR (`?teamCode=<teamId>`)

1. Parse `:eventId` and optional `?teamCode=<teamId>` from the URL.
2. Load event details via `GET /api/events/:eventId` (with Bearer token if signed in).
3. If `teamCode` is present:
   - **Not signed in**: Prompt sign-in and preserve `teamCode` across the redirect (e.g. `redirect=/events/<eventId>?teamCode=<teamId>`).
   - **Signed in**: Fetch team preview via `GET /api/Team/:teamId` (shows team `name`, `id`, and current `members`).
   - **Open / pre-fill the Join Team modal** with `teamCode` and a clear **Join `<teamName>`** action:
     - Not yet registered → `POST /api/registration` with `{ "eventId": <int>, "teamId": <int> }`.
     - Already registered in a different team → `PUT /api/registration/team` with `{ "eventId": <int>, "teamId": <int> }`.
     - Already in this exact team → show *"You're already in this team"* with the team roster.
     - On `422` → show the backend error message (e.g. registration closed, team full, or invalid team code).
   - Clear `?teamCode=...` from the URL bar only **after** joining or dismissing, so page refreshes keep the invite flow intact.

### B. Generating the Team Invite QR on the Website

Once a user creates or joins a team on the website, display a **Share / Invite QR** using the **exact same canonical URL** the mobile app generates so web and app QRs are 100% interoperable:

```text
https://excelmec.org/events/<eventId>?teamCode=<teamId>
```

- Show the numeric **Team Code (`<teamId>`)** with a **Copy** button right below the QR.
- When another user scans this QR:
  - **App installed** → opens directly inside the Excel 2026 app (verified via `assetlinks.json`).
  - **No app installed** → opens this exact web page with the Join Team modal pre-filled.
- For solo / non-team events, generate `https://excelmec.org/events/<eventId>` (no `teamCode`).

### C. Note on Scope

Because `AndroidManifest.xml` specifies `android:pathPrefix="/events"`, **only** `/events/...` links open in the app. All other `excelmec.org` URLs (homepage, about, sponsors, etc.) continue opening normally in the browser.

---

## 4. Required Backend Endpoints

All authenticated calls send:

```http
Authorization: Bearer <excel_accounts_access_token>
Content-Type: application/json
```

| Action | Method & Endpoint | Request Body | Notes |
|---|---|---|---|
| Fetch event details | `GET /api/events/:eventId` | — | Include `Authorization` header to receive the user's `registration` status. |
| Fetch team details | `GET /api/Team/:teamId` | — | Returns team `name`, `id` (team code), and `members`. |
| Create team | `POST /api/Team` | `{ "name": "<teamName>", "eventId": <int> }` | Returns created team object with `id`. |
| Register / join team | `POST /api/registration` | `{ "eventId": <int>, "teamId": <int> }` | Omit `teamId` for solo events. Returns `422` if registration is closed or team code is invalid. |
| Switch team | `PUT /api/registration/team` | `{ "eventId": <int>, "teamId": <int> }` | Used when already registered and changing teams. |
| Event results / winners | `GET /api/result/:eventId` | — | Used by Results podium card and winner notifications. |

---

## 5. Verification (Android)

After hosting `assetlinks.json`, test on a connected Android 12+ device:

```bash
# Force Android to re-verify domain links
adb shell pm verify-app-links --re-verify org.excelmec

# Check verification status (should show `verified` for excelmec.org)
adb shell pm get-app-links org.excelmec

# Simulate scanning a team invite link
adb shell am start -a android.intent.action.VIEW \
  -d "https://excelmec.org/events/34?teamCode=2246"
```

You can also validate the hosted file with Google's Statement List Tester:
https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://excelmec.org&relation=delegate_permission/common.handle_all_urls

---

## 6. Optional — iOS Universal Links

If shipping on iOS later, host `https://excelmec.org/.well-known/apple-app-site-association` (no `.json` extension, `Content-Type: application/json`):

```json
{
  "applinks": {
    "apps": [],
    "details": [
      {
        "appID": "<APPLE_TEAM_ID>.org.excelmec",
        "paths": ["/events/*"]
      }
    ]
  }
}
```
