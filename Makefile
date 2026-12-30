# Use "make <alvo>". Os alvos rodam um de cada vez, mesmo com make -j.
.NOTPARALLEL:
.PHONY: deps init plan apply tofu-plan tofu-apply check ansible primeira-vez restore secrets secrets-cloudflare

CLOUDFLARE = sops exec-env secrets/cloudflare.sops.env
PLAYBOOK = cd ansible && ansible-playbook

deps: ## Instala as coleções do Ansible
	ansible-galaxy collection install -r ansible/requirements.yml

init: ## Conecta o OpenTofu ao state no R2
	$(CLOUDFLARE) 'tofu -chdir=tofu init'

plan: tofu-plan check ## Mostra o que vai mudar, sem mudar nada

apply: tofu-apply ansible ## Aplica tudo: Cloudflare e VPS

tofu-plan:
	$(CLOUDFLARE) 'tofu -chdir=tofu plan'

tofu-apply:
	$(CLOUDFLARE) 'tofu -chdir=tofu apply'

check:
	$(PLAYBOOK) site.yml --check --diff

ansible:
	$(PLAYBOOK) site.yml

primeira-vez: ## Primeira execução num Debian limpo, entrando como root
	$(PLAYBOOK) site.yml -e ansible_user=root

restore: ## Restaura o último backup na VPS
	$(PLAYBOOK) restore.yml

secrets:
	sops secrets/vps.sops.yml

secrets-cloudflare:
	sops secrets/cloudflare.sops.env
