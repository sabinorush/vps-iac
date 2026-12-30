# Segredos

Tudo aqui é criptografado com SOPS + age. Para editar: `make secrets` (VPS) ou `make secrets-cloudflare`.

## cloudflare.sops.env — usado pelo OpenTofu no notebook

| Variável | O que é |
|---|---|
| `CLOUDFLARE_API_TOKEN` | Token da API com Zone Read, DNS Edit, Zone Settings Edit, Access: Apps and Policies Edit e Workers R2 Storage Edit |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | Chave S3 do R2 com leitura e escrita nos buckets `lab-tofu-state` e `lab-backup` |
| `AWS_ENDPOINT_URL_S3` | `https://<account_id>.r2.cloudflarestorage.com` |
| `TF_VAR_state_passphrase` | Senha que criptografa o state (16 caracteres ou mais) |

## vps.sops.yml — usado pelo Ansible e entregue à VPS

| Chave | O que é |
|---|---|
| `postgres_password` | Senha do administrador do Postgres |
| `db_passwords.<stack>` | Senha de cada Banco da stack |
| `redis_password` | Senha do Redis, a mesma para todas as stacks |
| `evolution_api_key` | Chave global da API do Evolution: entra no Manager e em quem chama a API |
| `umami_app_secret` | Chave que o Umami usa para assinar sessões. Trocar desloga todo mundo |
| `umami_two_factor_key` | Chave que cifra o segundo fator das contas do Umami. Se perder, quem usa 2FA precisa configurar de novo |
| `caddy_cloudflare_token` | Token só com DNS Edit na zona, para o Caddy tirar certificados |
| `discord_webhook_url` | Webhook do canal de alertas |
| `gatus_backup_token` | Token que o backup usa para avisar o Gatus |
| `restic_password` | Senha do repositório de backup. Sem ela o backup não abre |
| `r2_access_key_id` / `r2_secret_access_key` / `r2_endpoint` | A mesma chave S3 do R2, para o restic |
