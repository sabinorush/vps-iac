# As stacks usam bancos compartilhados

As stacks usam um único Postgres (com pgvector) e um único Redis, na stack `db`, em vez de cada uma subir o próprio banco, para caber em 8 GB. Cada stack recebe o seu Banco da stack, criado pelo Ansible antes de ela subir, com a senha no SOPS; nenhuma stack tem acesso de administrador ao Postgres.

## Consequências

Atualizar a versão do Postgres afeta todas as stacks de uma vez, e uma stack que exija outra versão precisa de exceção registrada em nova ADR.

O Redis não tem usuário por stack: as stacks dividem uma senha e cada uma usa o próprio banco numerado (`redis_db` em `ansible/group_vars/all.yml`). O Sidekiq (Chatwoot) grava chaves sem prefixo e usa comandos administrativos como INFO, então uma ACL por stack não teria como restringir as chaves dele. A separação no Redis é por convenção; como ele só guarda cache e filas, o risco é perder jobs, não vazar dados.
