"""Monta o comentário do PR a partir das saídas do tofu plan e do ansible --check."""
import os
import re
import sys
from pathlib import Path

LIMIT = 50_000


def read(path):
    p = Path(path)
    return p.read_text(errors="replace") if p.exists() else ""


tofu, ansible = read(sys.argv[1]), read(sys.argv[2])

if not tofu:
    tofu_summary = "❌ não rodou"
elif "No changes." in tofu:
    tofu_summary = "✅ nada a mudar"
else:
    m = re.search(r"^Plan: .*$", tofu, flags=re.M)
    tofu_summary = f"📝 {m.group(0)}" if m else "❌ erro (veja o log)"
resources = re.findall(r"^  # (.+)$", tofu, flags=re.M)

recap = re.search(r"^\S+\s+: (ok=.*)$", ansible, flags=re.M)
changed, task = [], None
for line in ansible.splitlines():
    if line.startswith("TASK ["):
        task = line[6:line.rfind("]")]
    elif line.startswith("changed:") and task and task not in changed:
        changed.append(task)
if not ansible:
    ansible_summary = "❌ não rodou"
elif not recap:
    ansible_summary = "❌ erro (veja o log)"
elif "failed=0" not in recap.group(1):
    ansible_summary = f"❌ {recap.group(1)}"
elif "changed=0" in recap.group(1):
    ansible_summary = "✅ nada a mudar"
else:
    ansible_summary = f"📝 {recap.group(1)}"

lines = [
    "## Plano da infra",
    "",
    "| | |",
    "|---|---|",
    f"| Cloudflare (`tofu plan`) | {tofu_summary} |",
    f"| VPS (`ansible --check`) | {ansible_summary} |",
    "",
]
if resources:
    lines += ["**Cloudflare:**", ""] + [f"- `{r}`" for r in resources] + [""]
if changed:
    lines += ["**VPS, tarefas que mudariam:**", ""] + [f"- {t}" for t in changed] + [""]
if tofu and "No changes." not in tofu:
    body = tofu[-LIMIT:]
    lines += ["<details><summary>Saída do tofu plan</summary>", "", "```", body, "```", "</details>", ""]
lines.append(f"[Log completo]({os.environ.get('RUN_URL', '')})")
print("\n".join(lines))
