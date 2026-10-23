# Deploying the chat app to the homelab

The chat app ([separate repository](https://github.com/your-github-user/chat-app)) is deployed as a container image:

```
git push ──► GitHub Actions builds image ──► ghcr.io/<user>/chat-app ──► make update STACK=chatapp
```

1. Copy `Dockerfile` into the chat-app repo root and `publish.yml` to `.github/workflows/publish.yml`.
2. Push. The image appears under *Packages* on your GitHub profile.
3. Private package? Either make it public, or log in once on the server:
   `ssh homelab 'docker login ghcr.io -u <user>'` with a token that has `read:packages`.
4. `cp stacks/chatapp/.env.example stacks/chatapp/.env`, set `GITHUB_USER`, `make up STACK=chatapp`.

The backend should read its port from `PORT` and write files only below `DATA_DIR` (`/data`), because the container
runs with a read-only root filesystem as a non-root user.
