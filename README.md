# gws-setup (Grok skill)

Install, authenticate, and switch Google accounts for **Google Workspace CLI (`gws`)**.

Designed for agents (Grok Build) and humans who hit the long first-time OAuth path:
GCP ToS → project → Desktop OAuth client → test users → `gws auth login -s drive,slides`.

## Install into Grok

```bash
# User-level skill
mkdir -p ~/.grok/skills/gws-setup
cp -R ./* ~/.grok/skills/gws-setup/
```

Or clone and symlink:

```bash
git clone https://github.com/goatnim-mom/gws-setup.git
ln -s "$(pwd)/gws-setup" ~/.grok/skills/gws-setup
```

Triggers: `/gws-setup`, “gws 설치”, “gws 계정 변경”, Google Slides CLI upload.

## Security

Do **not** commit `~/.config/gws/client_secret.json` or tokens. This repo has none.

## License

Apache-2.0 (same spirit as googleworkspace/cli).
