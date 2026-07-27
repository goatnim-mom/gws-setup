# gws-setup (Grok skill)

Install, authenticate, and **switch Google accounts** for [Google Workspace CLI (`gws`)](https://github.com/googleworkspace/cli).

Written from a full real-world setup on macOS (Homebrew), including:

- Cloud ToS / project create
- OAuth Desktop client
- **Data Access scopes** (empty scopes → 403 insufficient scopes)
- **Test users** (missing user → Access denied)
- Consent **모두 선택**
- PPTX → Google Slides upload
- Chrome CDP automation notes for agents

## Install into Grok

```bash
# User-level skill
mkdir -p ~/.grok/skills/gws-setup
git clone https://github.com/goatnim-mom/gws-setup.git /tmp/gws-setup
cp -R /tmp/gws-setup/* ~/.grok/skills/gws-setup/
chmod +x ~/.grok/skills/gws-setup/scripts/*.sh
```

Or symlink:

```bash
git clone https://github.com/goatnim-mom/gws-setup.git
ln -sfn "$(pwd)/gws-setup" ~/.grok/skills/gws-setup
```

Triggers: `/gws-setup`, “gws 설치”, “gws 계정 변경”, Access denied, Google Slides CLI upload.

## Quick smoke after login

```bash
~/.grok/skills/gws-setup/scripts/verify-token-scopes.sh
gws drive files list --params '{"pageSize":3}'
```

## Security

Do **not** commit `~/.config/gws/client_secret.json` or tokens. This repo has none.

## License

Apache-2.0 (same spirit as googleworkspace/cli).
