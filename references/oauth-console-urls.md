# Google Cloud Console deep links

Replace `PROJECT_ID` with your GCP project id.

| Step | URL |
|------|-----|
| Welcome / ToS | https://console.cloud.google.com/welcome |
| Cloud terms | https://console.cloud.google.com/terms/cloud |
| Project create | https://console.cloud.google.com/projectcreate |
| Auth platform overview | https://console.cloud.google.com/auth/overview?project=PROJECT_ID |
| **Data Access (scopes)** | https://console.cloud.google.com/auth/scopes?project=PROJECT_ID |
| Audience / test users | https://console.cloud.google.com/auth/audience?project=PROJECT_ID |
| Create OAuth client | https://console.cloud.google.com/auth/clients/create?project=PROJECT_ID |
| Clients list | https://console.cloud.google.com/auth/clients?project=PROJECT_ID |
| Classic credentials | https://console.cloud.google.com/apis/credentials?project=PROJECT_ID |
| Enable Drive API | https://console.cloud.google.com/apis/library/drive.googleapis.com?project=PROJECT_ID |
| Enable Slides API | https://console.cloud.google.com/apis/library/slides.googleapis.com?project=PROJECT_ID |

## Required scopes for gws Drive/Slides

Paste into **데이터 액세스 → 직접 범위 추가**:

```
https://www.googleapis.com/auth/drive.file
https://www.googleapis.com/auth/presentations
https://www.googleapis.com/auth/drive
```

Then **테이블에 추가** → **업데이트** → **Save**.

## Consent UI

On Google’s consent summary page always click **모두 선택** (or check every box) before **계속**.  
Otherwise tokens often contain only `openid` / `email` / `profile`.

## Desktop OAuth checklist

1. Application type: **Desktop app**
2. Publishing: Testing is fine for personal use
3. Test users: every Gmail that will `gws auth login`
4. Download JSON once → `~/.config/gws/client_secret.json`
5. Login: `gws auth login -s drive,slides` (not gcloud ADC for Drive)
6. Verify with `scripts/verify-token-scopes.sh`
