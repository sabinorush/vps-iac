# Infra Laboratório

O código que monta e mantém o servidor das ferramentas do Laboratório, do DNS aos apps, para que ele possa ser recriado do zero em qualquer fornecedor.

## Língua

### Máquinas

**Host**:
Uma máquina com Debian onde as stacks rodam. É descartável: o código a remonta a partir de uma instalação limpa.
_Evitar_: servidor, VM, máquina

**Laboratório**:
O host das ferramentas do próprio dono. Não guarda dados de clientes.
_Evitar_: produção, servidor principal

**Ambiente de cliente**:
Um host dedicado a um único cliente, montado com o mesmo código do Laboratório.
_Evitar_: VPS do cliente, tenant

**Bootstrap**:
O pouco que é criado à mão, uma única vez, fora do código: o host, o bucket do state e a chave de criptografia.
_Evitar_: setup manual, pré-requisitos

**Reconstrução**:
Recriar o host do zero, a partir de um Debian limpo, do código e do backup. Só conta como aprovada se o restore do backup funcionar.
_Evitar_: reinstalação, redeploy

**Chave de recuperação**:
A segunda chave que decifra todos os segredos, guardada no gerenciador de senhas e não no notebook.
_Evitar_: chave reserva, backup da chave

### Stacks

**Stack**:
Um conjunto de containers que sobem e caem juntos; é a unidade de deploy.
_Evitar_: serviço, projeto, app

**App**:
O que uma pessoa abre por uma URL. Uma stack pode expor nenhum, um ou vários apps.
_Evitar_: sistema, site, stack

**Bancos compartilhados**:
A stack `db`, com o Postgres e o Redis que as outras stacks usam mas não controlam.
_Evitar_: banco central, banco geral

**Banco da stack**:
O banco e o usuário que pertencem a uma única stack dentro dos Bancos compartilhados.
_Evitar_: schema, base

### Acesso

**Painel**:
Um app de administração, que só abre depois do login no Cloudflare Access.
_Evitar_: dashboard, admin

**Webhook**:
Um endereço público que outro sistema chama, fora do Cloudflare Access.
_Evitar_: callback, endpoint
