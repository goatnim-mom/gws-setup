---
name: gws-setup
description: >
  Install and authenticate Google Workspace CLI (gws) for Drive/Slides/Docs workflows,
  switch Google accounts, fix OAuth "blocked app" and ToS errors, and upload PPTX as
  Google Slides. Use when the user mentions gws, Google Workspace CLI, gws auth,
  Google Slides upload via CLI, "gws 설치", "구글 슬라이드 연결", "gws 계정 변경",
  or runs /gws-setup.
---

# gws-setup — Google Workspace CLI (macOS)

Agent skill for installing `gws`, first-time OAuth, account switching, and common
Drive/Slides upload patterns. **Never commit** `client_secret.json`, `credentials.enc`,
or service-account keys to git.

## When to use

- First-time `gws` install on a Mac
- "Blocked app" / Drive scope failures with gcloud default client
- Switching to a different Google account
- Upload local `.pptx` → Google Slides for browser editing

## End state

```bash
gws --version          # e.g. 0.22.5+
gws auth status        # auth_method oauth2, credentials present
gws drive files list --params '{"pageSize":3}'
```

---

## 1. Install (macOS)

Preferred:

```bash
brew install googleworkspace-cli
# binary: gws
```

Also useful (project create / APIs):

```bash
brew install --cask google-cloud-sdk
# ensure on PATH
export PATH="/opt/homebrew/bin:$PATH"
```

Check:

```bash
which gws && gws --version
which gcloud && gcloud --version
```

---

## 2. First-time auth (the long path we hit)

`gws` is not magic alone. It needs:

| Piece | Why |
|-------|-----|
| GCP project | Hosts OAuth client + enables APIs |
| Cloud ToS accepted | Project create fails without it |
| OAuth **Desktop** client | `client_id` + `client_secret` |
| Test user (if Testing mode) | Personal Gmail must be listed |
| `gws auth login` | User token for Drive/Slides |

### 2.1 gcloud user login (for project setup only)

```bash
# Prefer existing Chrome, not a second Chrome profile
mkdir -p /tmp/gws-auth
cat > /tmp/gws-auth/open-chrome.sh << 'EOF'
#!/bin/bash
exec /usr/bin/open -a "Google Chrome" "$1"
EOF
chmod +x /tmp/gws-auth/open-chrome.sh
export BROWSER=/tmp/gws-auth/open-chrome.sh

gcloud auth login --brief
gcloud auth list
```

If the wrong browser opens: free port `8085` if stuck, set `BROWSER` as above, re-run.

### 2.2 GCP project + Terms of Service

If `gcloud projects create` fails with **Callers must accept Terms of Service**:

1. In the **already-open** Chrome (same Google account), open:
   - `https://console.cloud.google.com/welcome`
   - or `https://console.cloud.google.com/terms/cloud`
2. Accept ToS / create any project once in the UI if needed.
3. Then CLI:

```bash
PROJECT_ID="gws-wec-$(date +%s | tail -c 6)"   # globally unique
gcloud projects create "$PROJECT_ID" --name="GWS Workspace"
gcloud config set project "$PROJECT_ID"
gcloud services enable \
  drive.googleapis.com \
  slides.googleapis.com \
  docs.googleapis.com \
  sheets.googleapis.com \
  --project="$PROJECT_ID"
```

### 2.3 OAuth consent + Desktop client (manual — required)

`gws auth setup` often **cannot** create the OAuth client automatically for consumer accounts
(no org / console-only). Do this in Console for `$PROJECT_ID`:

1. **Consent / Auth platform**  
   `https://console.cloud.google.com/auth/overview?project=PROJECT_ID`  
   - Get started → App name e.g. `gws CLI`  
   - Support email = your account  
   - Audience: **External**  
   - Developer contact email  
   - Accept policy → Create  

2. **Test users** (while Publishing status is Testing)  
   `https://console.cloud.google.com/auth/audience?project=PROJECT_ID`  
   - Add **every** Gmail that will run `gws auth login`  

3. **OAuth client**  
   `https://console.cloud.google.com/auth/clients/create?project=PROJECT_ID`  
   - Type: **Desktop app**  
   - Name: `gws CLI`  
   - Create → download JSON **immediately** (secret shown once)

4. Save client config (do not commit):

```bash
mkdir -p ~/.config/gws
# Option A: downloaded JSON (installed or web key at top level)
cp ~/Downloads/client_secret_*.json ~/.config/gws/client_secret.json
chmod 600 ~/.config/gws/client_secret.json

# Option B: env vars
# export GOOGLE_WORKSPACE_CLI_CLIENT_ID="....apps.googleusercontent.com"
# export GOOGLE_WORKSPACE_CLI_CLIENT_SECRET="GOCSPX-..."
```

`installed` shape example (placeholders only):

```json
{
  "installed": {
    "client_id": "PROJECT_NUMBER-xxxx.apps.googleusercontent.com",
    "project_id": "your-project-id",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_secret": "GOCSPX-xxxx",
    "redirect_uris": ["http://localhost"]
  }
}
```

### 2.4 gws login (user token)

**Do not** use `gcloud auth application-default login` with Drive scopes for this —
Google's default gcloud client is often **blocked** for sensitive Drive/Slides scopes
("차단된 앱"). Always use **your** Desktop client via `gws`:

```bash
export BROWSER=/tmp/gws-auth/open-chrome.sh   # or omit to print URL

# Limit scopes (unverified apps: ~25 scope cap)
gws auth login -s drive,slides

gws auth status
```

Browser flow:

1. Choose the correct Google account  
2. If "Google hasn't verified this app" → Advanced → Continue (expected in Testing)  
3. Allow Drive + Slides  

Success: `credentials.enc` (or plain credentials) under `~/.config/gws/`, `auth_method: oauth2`.

---

## 3. Switch Google account

User wants a **different** Google identity than the one currently in `gws auth status`.

### 3.1 Clear current gws session

```bash
gws auth logout
# optional hard clean (keeps client_secret so you don't recreate OAuth client)
rm -f ~/.config/gws/credentials.enc \
      ~/.config/gws/credentials.json \
      ~/.config/gws/token_cache.json
```

### 3.2 Add new account as OAuth test user

If the OAuth app is still in **Testing**, the **new Gmail must be a test user**:

`https://console.cloud.google.com/auth/audience?project=PROJECT_ID`

Log into Console as the **project owner** (who created the OAuth client), add the new email, Save.

### 3.3 Login as the new account

```bash
export BROWSER=/tmp/gws-auth/open-chrome.sh
gws auth login -s drive,slides
# In Chrome: pick the NEW account, not the old one
gws auth status   # confirm email / that list/create works under new user
gws drive files list --params '{"pageSize":3}'
```

### 3.4 When you need a full new GCP project

If the new account should own everything (not just be a test user on old project):

1. `gcloud auth login` as the **new** account  
2. Accept Cloud ToS under that account  
3. Create project + enable APIs  
4. New OAuth Desktop client + consent + test users  
5. Replace `~/.config/gws/client_secret.json`  
6. `gws auth login -s drive,slides`

### 3.5 gcloud account vs gws account

These are independent:

| Tool | Identity store |
|------|----------------|
| `gcloud` | `gcloud auth list` / ADC |
| `gws` | `~/.config/gws/credentials.enc` + `client_secret.json` |

Switching `gws` does not require switching `gcloud` unless you are creating new GCP resources.

---

## 4. Upload PPTX → Google Slides

`gws` blocks uploads outside the process cwd. Copy first:

```bash
mkdir -p /tmp/gws_upload
cp "/path/to/file.pptx" /tmp/gws_upload/
cd /tmp/gws_upload

gws drive files create \
  --json '{
    "name": "My Deck",
    "mimeType": "application/vnd.google-apps.presentation"
  }' \
  --upload "./file.pptx" \
  --upload-content-type "application/vnd.openxmlformats-officedocument.presentationml.presentation"
```

Open:

`https://docs.google.com/presentation/d/FILE_ID/edit`

Parse JSON carefully — stdout may include `Using keyring backend: keyring` before JSON:

```python
import json
from pathlib import Path
raw = Path("/tmp/out.json").read_text()
d, _ = json.JSONDecoder().raw_decode(raw[raw.find("{"):])
print(d["id"])
```

### Images for createImage

```bash
cd /tmp/gws_upload   # file must be under cwd
gws drive files create \
  --json '{"name":"slide.png","mimeType":"image/png"}' \
  --upload "./slide.png"
# allow Slides API to fetch URL
gws drive permissions create \
  --params '{"fileId":"FILE_ID"}' \
  --json '{"role":"reader","type":"anyone"}'
```

Slides `createImage` needs a fetchable URL (e.g. `https://drive.google.com/uc?export=download&id=FILE_ID`).  
Object IDs in batchUpdate must be **≥ 5 characters**.

---

## 5. Pitfalls (from real setup)

| Symptom | Fix |
|---------|-----|
| `Callers must accept Terms of Service` | Accept Cloud ToS in Console as that Google account, then create project |
| `OAuth client creation requires manual setup` | Console Desktop OAuth client → `client_secret.json` |
| "차단된 앱" with gcloud ADC + Drive scopes | Expected; use `gws auth login` with **your** client |
| Unverified app / too many scopes | `gws auth login -s drive,slides` only |
| Access blocked / not a test user | Add email under Auth platform → Audience → Test users |
| `--upload ... outside the current directory` | `cd` into file's directory or copy into `/tmp/gws_upload` |
| 502 on Drive upload | Retry with backoff |
| Wrong browser / focus | `BROWSER` wrapper with `open -a "Google Chrome"`; re-open printed URL |
| Service account + personal Gmail Slides | Often 403; prefer user OAuth for consumer Gmail |
| Rate limit / "excessive automated requests" in Console | Slow down browser automation; complete OAuth steps manually if needed |

---

## 6. Agent checklist (copy-paste order)

**Install**

1. `brew install googleworkspace-cli`  
2. Optional: `brew install --cask google-cloud-sdk`  

**First account**

3. `gcloud auth login` (project owner)  
4. Accept Cloud ToS in Console  
5. Create project + enable Drive/Slides APIs  
6. OAuth consent External + test user  
7. Desktop OAuth client → `~/.config/gws/client_secret.json`  
8. `gws auth login -s drive,slides`  
9. Smoke: `gws drive files list --params '{"pageSize":1}'`  

**Switch account**

10. `gws auth logout` (+ clear token files if needed)  
11. Add new email as test user **or** new project/client  
12. `gws auth login -s drive,slides` with new account selected  

**Upload deck**

13. Copy pptx into cwd → `drive files create` with `mimeType` presentation  

---

## 7. Helper scripts

- `scripts/open-chrome-browser.sh` — force OAuth URL into existing Google Chrome  
- `scripts/gws-logout.sh` — clear user tokens, keep client_secret  
- `scripts/upload-pptx-as-slides.sh` — cwd-safe PPTX → Google Slides  

See `references/oauth-console-urls.md` for Console deep links.

---

## 8. Security

- Never paste client secrets into chat logs or commit them.  
- Prefer OS keyring-backed `credentials.enc` (`gws` default).  
- If a secret was exposed in chat, rotate the OAuth client secret in Console.  
- "Anyone with link" image permissions are convenient for `createImage` but are public — tighten after production if needed.
