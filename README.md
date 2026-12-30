# VPS como código

Um servidor inteiro descrito em código: DNS, acesso, firewall, bancos, aplicações, monitoramento e backup. Nada é configurado à mão, e ele pode ser recriado do zero em qualquer fornecedor.

A reconstrução foi testada de verdade: a máquina foi reinstalada, remontada em cerca de 13 minutos, e os dados voltaram do backup.

> Esta é a versão pública de um repositório privado que está em uso. Domínio, IP, e-mails, chaves e segredos foram trocados por exemplos.

```mermaid
flowchart LR
  PR[Pull request] -->|tofu plan + ansible --check| C[Plano comentado no PR]
  C --> M[Merge] -->|tofu apply + playbook| V
  U[Navegador] --> CF[Cloudflare · DNS e Access] --> CA
  subgraph V[VPS Debian · Docker Compose]
    CA[Caddy · HTTPS] --> APPS[Umami · Evolution API · Gatus]
    APPS --> DB[(PostgreSQL + Redis)]
  end
  DB -->|restic, toda noite| R2[(Cloudflare R2)]
  V -->|alertas| D[Discord]
```

## O que ele resolve

- **Mudança revisada antes de aplicar:** cada PR recebe um comentário com o que mudaria na Cloudflare e no servidor. O merge faz o deploy.
- **Portas fechadas:** o firewall só aceita tráfego web vindo da Cloudflare, e os painéis exigem login no Cloudflare Access.
- **Segredos no Git, mas criptografados:** SOPS + age, com chaves separadas para o notebook, a recuperação e o CI. O state do OpenTofu também é criptografado.
- **Monitoramento que percebe o silêncio:** o Gatus vigia bancos e aplicações e avisa no Discord. Se o backup não der sinal em 25 horas, também alerta.
- **Backup que restaura:** o restic guarda cópias criptografadas fora do servidor, e a restauração faz parte do código.
- **Atualizações por PR:** o Renovate propõe versões novas, que passam pelo mesmo plano.

## Stack

OpenTofu · Ansible · Docker Compose · GitHub Actions · Cloudflare (DNS, Access, R2) · Caddy · PostgreSQL · Redis · Gatus · restic · SOPS + age · Renovate

## Decisões

- [O host fica fora do OpenTofu](docs/adr/0001-host-fora-do-opentofu.md)
- [As stacks usam bancos compartilhados](docs/adr/0002-bancos-compartilhados.md)
- [Sem dados de clientes no servidor](docs/adr/0003-sem-dados-de-clientes-no-laboratorio.md)
- [Acesso entre bancos de stacks (revogada)](docs/adr/0004-evolution-no-banco-do-chatwoot.md)

O vocabulário do projeto está no [glossário](GLOSSARY.md).

## Como está organizado

| Pasta | O que tem |
|---|---|
| `apps.yml` | Os apps publicados (subdomínio, porta, se é Painel, caminhos públicos). Lido pelo OpenTofu e pelo Ansible |
| `tofu/` | Cloudflare: DNS, configurações da zona, Cloudflare Access e o bucket de backup no R2 |
| `ansible/` | A VPS: usuário, SSH, firewall, swap, atualizações, Docker, stacks e backup |
| `stacks/` | Uma pasta por stack, com o `compose.yml` e os arquivos dela (`*.j2` recebem variáveis) |
| `secrets/` | Onde ficam os segredos criptografados. Nesta versão há só [a lista do que é preciso](secrets/README.md) |
| `scripts/bootstrap.sh` | Passo a passo do que é feito à mão, uma vez |
| `scripts/ci-keys.sh` | Cria (ou troca) as chaves do GitHub Actions |
| `.github/workflows/` | `plan.yml` nos PRs, `deploy.yml` no merge e `validate.yml`, que confere a sintaxe sem servidor |

## Primeira vez

1. Instale as ferramentas: `sudo pacman -S opentofu sops age ansible`
2. Rode o Bootstrap e siga as telas: `./scripts/bootstrap.sh`
   Ele reinstala a VPS, cria as chaves age, os tokens da Cloudflare, a chave do R2 e o webhook do Discord, e preenche os arquivos do repositório.
3. Aplique, nesta ordem:
   ```sh
   make deps          # coleções do Ansible
   make init          # liga o OpenTofu ao state no R2
   make tofu-apply    # DNS, Access, zona e bucket de backup
   make primeira-vez  # monta a VPS entrando como root; depois disso o root não entra mais
   ```
4. Faça commit dos arquivos preenchidos e de `secrets/*.sops.*`.
5. Abra `https://status.example.com`, entre pelo Access com o seu email e confira se os monitores do Gatus estão verdes.

## Dia a dia

O caminho normal é por PR:

1. Abra um PR. O GitHub Actions comenta o que mudaria na Cloudflare (`tofu plan`) e na VPS (`ansible --check`).
2. Faça o merge. O Actions aplica as duas (`tofu apply` + playbook), um deploy de cada vez.

Do notebook também funciona, para testar antes do PR:

```sh
make plan    # mostra o que mudaria na Cloudflare e na VPS, sem mudar nada
make apply   # aplica tudo
make secrets # edita os segredos da VPS
```

`make ansible` aplica só a VPS. Para uma parte só: `cd ansible && ansible-playbook site.yml --tags stacks`.

### Subir um app novo

1. Crie `stacks/<app>/compose.yml` publicando a porta em `127.0.0.1`. Se precisar de banco, adicione `database: <app>` na lista `stacks` de `ansible/group_vars/all.yml` e a senha em `make secrets` (`db_passwords.<app>`). Se precisar de Redis, dê a ela um `redis_db` que nenhuma outra stack use e leia a senha de `redis_password`.
2. Adicione o app em `apps.yml`: isso cria o DNS, a rota no Caddy e, se for Painel, a regra do Access.
3. Adicione um monitor em `stacks/gatus/config.yaml.j2`.
4. Abra o PR, confira o plano que o Actions comenta e faça o merge.

### Desinstalar uma stack

1. Apague `stacks/<stack>/` e tire a stack da lista `stacks`, os apps dela de `apps.yml` e os monitores dela de `stacks/gatus/config.yaml.j2`.
2. Adicione a stack em `removed_stacks`, em `ansible/group_vars/all.yml`, com o Banco dela se tiver. No deploy, o playbook derruba os containers e apaga as imagens, os arquivos, `/srv/data/<stack>/` e o Banco da stack.
3. Tire os segredos dela com `make secrets` e de `secrets/README.md`.
4. Abra o PR, confira o plano e faça o merge. O que foi apagado só volta pelo backup, que ainda guarda a stack por até 3 meses.

## Backup e Reconstrução

Toda noite às 3h o restic manda para o R2 um dump do Postgres e `/srv/data`, mantendo 7 diários, 4 semanais e 3 mensais. Se o aviso de backup não chegar ao Gatus em 25h, ele alerta no Discord. Para rodar na hora: `ssh <vps> sudo systemctl start backup`.

Reconstrução, em qualquer fornecedor:

1. Crie um Debian 13 com a sua chave SSH e troque o IP em `tofu/terraform.tfvars` e `ansible/inventory.yml`.
2. `make tofu-apply` (o DNS passa a apontar para a máquina nova).
3. `make primeira-vez` (monta tudo vazio).
4. `make restore` (traz os dados do último backup).
5. Confira o Gatus e abra um app que guarda dados, como o Umami. A Reconstrução só conta se os dados voltaram.

## CI

O plano e o deploy só rodam com a variável `DEPLOY_ENABLED=true` no repositório.

O Actions usa chaves só dele, que podem ser trocadas sem mexer nas suas: uma chave SSH (entra na VPS como o administrador) e uma chave age (abre os segredos). As privadas ficam nos secrets do repositório (`SSH_PRIVATE_KEY`, `SOPS_AGE_KEY`), e a identidade da VPS na variável `SSH_KNOWN_HOSTS`.

Para criar ou trocar: `./scripts/ci-keys.sh`, depois `cd ansible && ansible-playbook site.yml --tags base` e commit. Depois de uma Reconstrução, rode o script de novo: a identidade da VPS muda.

## Atualizações (Renovate)

Toda segunda de manhã o [Renovate](https://github.com/apps/renovate) abre PRs com versões novas das imagens (Gatus, Caddy, pgvector e os apps), do provider da Cloudflare, das ações do GitHub e das ferramentas do CI. Cada PR recebe o plano do Actions; o merge faz o deploy. A lista do que ele acompanha fica na issue "Dependency Dashboard". Regras em `renovate.json`:

- O Postgres não troca de major sozinho (pg18 → pg19 exige migração).
- A imagem base do Caddy e a tag da imagem local mudam no mesmo PR.
