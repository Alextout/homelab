#!/usr/bin/env bash
# Static checks for the whole repository. Runs locally (`make lint`) and in CI.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

echo "==> shellcheck"
shellcheck scripts/*.sh ansible/roles/power/files/homelab-idle-check ansible/roles/backup/files/homelab-backup ansible/roles/backup/files/homelab-backup-export

echo "==> yamllint"
yamllint --strict .

echo "==> docker compose config"
for dir in stacks/*/; do
  # Validate against .env.example so CI never needs real secrets.
  docker compose \
    --project-directory "$dir" \
    --env-file "$dir/.env.example" \
    -f "$dir/compose.yaml" \
    config --quiet
  echo "    $(basename "$dir") ok"
done

echo "==> ansible"
(
  cd ansible
  for playbook in site.yml gateway.yml; do
    ansible-playbook -i inventory.example.ini "$playbook" --syntax-check
  done
  ansible-lint
)

echo "All checks passed."
