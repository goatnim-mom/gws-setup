---
name: gws-setup
description: >
  Install and authenticate Google Workspace CLI (gws) for Drive/Slides/Docs workflows,
  switch Google accounts, fix Access denied / insufficient scopes / blocked app / ToS
  errors, configure OAuth Data Access scopes, and upload PPTX as Google Slides.
  Use when the user mentions gws, Google Workspace CLI, gws auth, Google Slides upload
  via CLI, "gws 설치", "구글 슬라이드 연결", "gws 계정 변경", Access denied, or runs /gws-setup.
---

# gws-setup — Google Workspace CLI (macOS)

Agent skill for installing `gws`, first-time OAuth, **multi-account switch**, and
Drive/Slides uploads. **Never commit** `client_secret.json`, `credentials.enc`, or
service-account keys.

## End state

```bash
gws --version
gws auth status                    # auth_method: oauth2
# token must include drive.file and/or presentations (not only openid/email)
gws drive files list --params '{"pageSize":3}'
gws slides presentations create --json '{"title":"gws-smoke"}'
```

Verify token scopes after login (critical):

```bash
gws auth export --unmasked > /tmp/gws_creds.json
# then exchange refresh_token and print `scope` — must contain
# https://www.googleapis.com/auth/drive.file and/or presentations
# (full .../auth/drive is restricted; drive.file is usually enough for create/upload)
```

---

## 1. Install (macOS)

```bash
brew install googleworkspace-cli
brew install --cask google-cloud-sdk   # for project create / enable APIs
export PATH="/opt/homebrew/bin:$PATH"
which gws && gws --version
```

Optional helper browser for OAuth:

```bash
mkdir -p /tmp/gws-auth
cp ~/.grok/skills/gws-setup/scripts/open-chrome-browser.sh /tmp/gws-auth/open-chrome.sh
# or: exec /usr/bin/open -a "Google Chrome" "$1"
export BROWSER=/tmp/gws-auth/open-chrome.sh
```

---

## 2. What gws alone cannot do

`gws` is a client. Google still requires a **GCP OAuth app** owned by some project:

| Piece | Why |
|-------|-----|
| GCP project | Hosts OAuth client + API enablement |
| Cloud ToS accepted | Otherwise project create fails |
| OAuth **Desktop** client | `client_id` + `client_secret` → `~/.config/gws/client_secret.json` |
| **Data Access scopes** | If empty, login “succeeds” but token has only openid/email → **403 insufficient scopes** |
| **Test users** (Testing mode) | New Gmail not listed → **Access denied** |
| Consent UI **모두 선택** | Unchecked sensitive scopes → token missing Drive/Slides |
| `gws auth login` | Stores user refresh token in `credentials.enc` |

---

## 3. First-time setup (project owner)

### 3.1 gcloud + project

```bash
gcloud auth login --brief
# If ToS error: open https://console.cloud.google.com/welcome and accept as THAT Google account

PROJECT_ID="gws-$(whoami)-$(date +%s | tail -c 5)"
gcloud projects create "$PROJECT_ID" --name="GWS CLI"
gcloud config set project "$PROJECT_ID"
gcloud services enable \
  drive.googleapis.com slides.googleapis.com docs.googleapis.com sheets.googleapis.com \
  --project="$PROJECT_ID"
```

### 3.2 OAuth branding (Console)

`https://console.cloud.google.com/auth/overview?project=PROJECT_ID`

1. 시작하기 → App name `gws CLI`  
2. Support email = owner Gmail  
3. Audience: **External**  
4. Contact email → accept policy → Create  

### 3.3 Data Access scopes (Console) — **do not skip**

`https://console.cloud.google.com/auth/scopes?project=PROJECT_ID`

1. **범위 추가 또는 삭제**  
2. **직접 범위 추가** paste (one per line):

```
https://www.googleapis.com/auth/drive.file
https://www.googleapis.com/auth/presentations
https://www.googleapis.com/auth/drive
```

3. **테이블에 추가** → **업데이트** → page **Save**  
4. Confirm they appear under 민감하지 않음 / 민감 / 제한된 범위 sections  

Without this step, consent UI may look fine but **refresh tokens only get openid/email/profile**.

### 3.4 Test users

`https://console.cloud.google.com/auth/audience?project=PROJECT_ID`

- Status: **테스트 중** → Add **every** Gmail that will call `gws auth login`  
- Owner alone is not enough if another person/account uses gws  

### 3.5 Desktop OAuth client

`https://console.cloud.google.com/auth/clients/create?project=PROJECT_ID`

- Type: **데스크톱 앱**  
- Create → **JSON 다운로드 immediately** (secret may only appear once / via download)  
- Save as `~/.config/gws/client_secret.json` (mode 600)  

Automation note: Google may rate-limit console automation (“과도한 자동 요청”) and block programmatic JSON download. Prefer one human download or CDP automation with a **copied Chrome profile** (see §6).

### 3.6 gws login

```bash
gws auth login -s drive,slides
# Prefer: gws auth login --scopes "https://www.googleapis.com/auth/presentations,https://www.googleapis.com/auth/drive.file"
```

Browser steps the agent must ensure:

1. Correct Google account  
2. Unverified app → **계속** (테스트 앱)  
3. Consent page with scopes → click **모두 선택** (or check every box) → **계속/허용**  
4. Localhost “You may now close this window”  

Then **verify token scopes** (section End state). If only openid/email → re-login after fixing §3.3 and re-consent with **모두 선택**.

---

## 4. Switch to another Google account (proven path)

Do **not** assume a second Gmail can use the first project’s OAuth app without setup.

### Path A — Same OAuth app (fastest)

Keep existing `client_secret.json` (project owner’s client).

1. As **project owner** in Console (or CDP Chrome profile for that account):  
   Audience → Add users → `new@gmail.com` → Save  
2. Confirm **Data Access** has drive.file + presentations (and Save)  
3. Clear gws user session:

```bash
gws auth logout
rm -f ~/.config/gws/credentials.enc \
      ~/.config/gws/credentials.json \
      ~/.config/gws/token_cache.json
```

4. Login and pick the **new** account in the browser  
5. On consent: **모두 선택** → 계속  
6. Verify scopes + `gws drive files list` / `gws slides presentations create`

### Path B — New project owned by the new account

1. `gcloud auth login` as the **new** Gmail  
2. Accept Cloud ToS under that account  
3. Create project + enable APIs  
4. Branding + **Data Access scopes** + test user (self) + Desktop client  
5. Replace `~/.config/gws/client_secret.json`  
6. `gws auth login` as new account  

IAM note: granting `roles/owner` to another user on a solo project may fail with  
`SOLO_MUST_INVITE_OWNERS`. Use `roles/editor` or Console invite instead.

### gcloud vs gws identities

| Tool | Identity |
|------|----------|
| `gcloud` | `gcloud auth list` |
| `gws` | `credentials.enc` + `client_secret.json` |

They are independent. Switching gws does not require switching gcloud unless creating GCP resources.

---

## 5. Diagnosing failures

| Symptom | Root cause | Fix |
|---------|------------|-----|
| Access denied / not a test user | Gmail missing from Audience | Add test user as project owner |
| Login success but 403 insufficient scopes | Token only has openid/email | Add Data Access scopes + re-consent with **모두 선택**; verify via tokeninfo |
| 차단된 앱 | gcloud default client + Drive scopes | Use `gws auth login` + own Desktop client |
| ToS on project create | Cloud ToS not accepted | Console welcome/terms as that account |
| OAuth client create requires manual setup | No org automation | Console Desktop client |
| JSON download fails under automation | Rate limit / untrusted click | Human click once, or CDP with real profile + slow steps |
| `--upload outside current directory` | gws cwd sandbox | `cd` to file dir or `/tmp/gws_upload` |
| Service account + consumer Gmail Slides | SA Drive limitations | Prefer user OAuth |
| Chrome AppleScript JS disabled | Dev setting | View → Developer → Allow JavaScript from Apple Events |
| Accessibility / cliclick fails | macOS privacy | Enable Accessibility for Terminal/Grok or use CDP |

Verify token:

```bash
# after gws auth export --unmasked
python3 - <<'PY'
import json, urllib.parse, urllib.request
from pathlib import Path
d=json.loads(Path("/tmp/gws_creds.json").read_text()[Path("/tmp/gws_creds.json").read_text().find("{"):])
data=urllib.parse.urlencode({
  "client_id": d["client_id"], "client_secret": d["client_secret"],
  "refresh_token": d["refresh_token"], "grant_type": "refresh_token"}).encode()
tok=json.loads(urllib.request.urlopen(
  urllib.request.Request("https://oauth2.googleapis.com/token", data=data, method="POST")).read())
print(tok.get("scope"))
PY
```

Good scopes include at least:

- `https://www.googleapis.com/auth/presentations`  
- `https://www.googleapis.com/auth/drive.file` (enough for create/upload by the app)  

Full `.../auth/drive` is **restricted**; may be harder without verification. Prefer `drive.file` + `presentations` for upload/create workflows.

---

## 6. Agent automation tips (Chrome)

### Prefer CDP + profile copy over AppleScript clicks

1. List profiles: `~/Library/Application Support/Google/Chrome/Local State` → `profile.info_cache`  
2. Copy target profile to `/tmp/chrome-auto` (exclude Cache/GPUCache)  
3. Launch:

```bash
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --user-data-dir=/tmp/chrome-auto \
  --profile-directory=Default \
  --remote-debugging-port=9333 \
  --no-first-run "https://console.cloud.google.com/..."
```

4. Playwright: `chromium.connect_over_cdp("http://127.0.0.1:9333")`  
5. Automate Audience / Scopes / OAuth consent  

### OAuth consent automation checklist

- Account chooser → target email  
- Unverified / testing app → **계속**  
- Consent summary → **모두 선택** + all checkboxes → **계속**  
- Wait for `localhost/?code=`  

### Console rate limits

If “과도한 자동 요청” or gstatic scripts fail to load: wait 30–60s, reduce automation, avoid creating many OAuth clients in a loop.

---

## 7. Upload PPTX → Google Slides

```bash
mkdir -p /tmp/gws_upload
cp "/path/to/file.pptx" /tmp/gws_upload/
cd /tmp/gws_upload

gws drive files create \
  --json '{"name":"My Deck","mimeType":"application/vnd.google-apps.presentation"}' \
  --upload "./file.pptx" \
  --upload-content-type "application/vnd.openxmlformats-officedocument.presentationml.presentation"
```

Parse JSON (strip keyring noise):

```python
import json
from pathlib import Path
raw = Path("/tmp/out.json").read_text()
d, _ = json.JSONDecoder().raw_decode(raw[raw.find("{"):])
print(d["id"])  # → https://docs.google.com/presentation/d/{id}/edit
```

Images for `slides.presentations.batchUpdate` `createImage`:

- Upload PNG from cwd  
- `permissions.create` anyone reader (or use a share that Slides can fetch)  
- URL: `https://drive.google.com/uc?export=download&id=FILE_ID`  
- batchUpdate objectIds length **≥ 5**  

---

## 8. Agent checklist

**Install**

1. `brew install googleworkspace-cli` (+ gcloud optional)  

**First account**

2. gcloud login + ToS + project + enable Drive/Slides APIs  
3. OAuth branding External  
4. **Data Access scopes** (drive.file, presentations, optionally drive) → Save  
5. Test user = self  
6. Desktop client → `client_secret.json`  
7. `gws auth login` → **모두 선택**  
8. Verify token scopes + smoke Drive/Slides  

**Switch account**

9. Owner adds new Gmail as test user (Path A)  
10. Confirm scopes still present  
11. `gws auth logout` + clear tokens  
12. Login as new account → **모두 선택**  
13. Verify token scopes + smoke  

**Upload**

14. cwd-safe pptx upload as `application/vnd.google-apps.presentation`  

---

## 9. Helper scripts

| Script | Purpose |
|--------|---------|
| `scripts/open-chrome-browser.sh` | `BROWSER` helper for OAuth URLs |
| `scripts/gws-logout.sh` | Clear user tokens, keep client_secret |
| `scripts/upload-pptx-as-slides.sh` | Cwd-safe PPTX → Slides |
| `scripts/verify-token-scopes.sh` | Export refresh token and print live scopes |

See `references/oauth-console-urls.md`.

---

## 10. Security

- Never commit secrets or paste live `GOCSPX-` / refresh tokens into git or public issues.  
- Rotate client secret if exposed.  
- Prefer `credentials.enc` (keyring).  
- Anyone-with-link Drive permissions for `createImage` are public — restrict after use when possible.
