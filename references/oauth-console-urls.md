# Google Cloud Console deep links

Replace `PROJECT_ID` with your GCP project id.

| Step | URL |
|------|-----|
| Welcome / ToS | https://console.cloud.google.com/welcome |
| Cloud terms | https://console.cloud.google.com/terms/cloud |
| Auth platform overview | https://console.cloud.google.com/auth/overview?project=PROJECT_ID |
| Audience / test users | https://console.cloud.google.com/auth/audience?project=PROJECT_ID |
| Create OAuth client | https://console.cloud.google.com/auth/clients/create?project=PROJECT_ID |
| Credentials list | https://console.cloud.google.com/apis/credentials?project=PROJECT_ID |
| Enable Drive API | https://console.cloud.google.com/apis/library/drive.googleapis.com?project=PROJECT_ID |
| Enable slides API | https://console.cloud.google.com/apis/library/slides.googleapis.com?project=PROJECT_ID |

## Desktop OAuth checklist

1. Application type: **Desktop app** (not Web)
2. Publishing: Testing is fine for personal use
3. Test users: every Gmail that will `gws auth login`
4. Download JSON once → `~/.config/gws/client_secret.json`
5. Login: `gws auth login -s drive,slides` (not gcloud ADC for Drive)
