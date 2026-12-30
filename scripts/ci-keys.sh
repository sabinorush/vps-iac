#!/usr/bin/env bash
# Cria as chaves do GitHub Actions e guarda as privadas nos secrets do repositório.
# As públicas entram no repositório: a SSH em group_vars, a age em .sops.yaml.
# Rodar de novo troca as chaves (revoga as anteriores no próximo apply).
set -euo pipefail
cd "$(dirname "$0")/.."

host=$(awk '/ansible_host:/ {print $2}' ansible/inventory.yml)
known=$(ssh-keygen -F "$host" | grep -v '^#' || true)
if [[ -z "$known" ]]; then
  echo "Entre uma vez na VPS por SSH (ssh admin@$host) para guardar a identidade dela e rode de novo."
  exit 1
fi

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
ssh-keygen -q -t ed25519 -N "" -C github-actions -f "$dir/ci"
age-keygen -o "$dir/age.txt" 2>/dev/null

gh secret set SSH_PRIVATE_KEY < "$dir/ci"
gh secret set SOPS_AGE_KEY < "$dir/age.txt"
gh variable set SSH_KNOWN_HOSTS --body "$known"
echo "✓ Secrets SSH_PRIVATE_KEY e SOPS_AGE_KEY e variável SSH_KNOWN_HOSTS gravados no GitHub."

CI_SSH_PUB=$(cat "$dir/ci.pub") CI_AGE_PUB=$(age-keygen -y "$dir/age.txt") python3 - <<'PY'
import os, re
ssh, age = os.environ["CI_SSH_PUB"], os.environ["CI_AGE_PUB"]

p = "ansible/group_vars/all.yml"
s = re.sub(r'^  - "[^"]+" # github-actions\n', "", open(p).read(), flags=re.M)
s = re.sub(r'^(  - "[^"]+" # notebook\n)', lambda m: m.group(1) + f'  - "{ssh}" # github-actions\n', s, flags=re.M)
open(p, "w").write(s)

p = ".sops.yaml"
s = open(p).read()
keys = re.findall(r"age1[a-z0-9]+", s)[:2] + [age]  # notebook, recuperação, CI
s = re.sub(r"(age: >-\n)(      age1[a-z0-9]+,?\n)+", lambda m: m.group(1) + ",\n".join(f"      {k}" for k in keys) + "\n", s)
s = s.replace("# Duas chaves age abrem todos os segredos:", "# Três chaves age abrem todos os segredos:")
if "#   3. a do GitHub Actions" not in s:
    s = s.replace("#   2. a Chave de recuperação, guardada no gerenciador de senhas\n", "#   2. a Chave de recuperação, guardada no gerenciador de senhas\n#   3. a do GitHub Actions (secret SOPS_AGE_KEY), criada por scripts/ci-keys.sh\n")
open(p, "w").write(s)
PY

sops updatekeys -y secrets/cloudflare.sops.env
sops updatekeys -y secrets/vps.sops.yml
echo "✓ Chaves públicas no repositório e segredos recriptografados para o CI."
echo "Agora instale a chave SSH do CI na VPS: cd ansible && ansible-playbook site.yml --tags base"
