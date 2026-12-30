# O Evolution acessa o Banco do Chatwoot

> Revogada em 09/12/2026: o Chatwoot foi desinstalado, e com ele saíram o usuário `evolution_chatwoot` e o `grants` das stacks. Fica como registro; nenhuma stack acessa o Banco de outra.

Uma stack só usa o próprio Banco (ADR 0002), com uma exceção: o Evolution tem um usuário próprio, `evolution_chatwoot`, no Banco do Chatwoot. Quando um atendente manda um anexo, o Evolution grava na mensagem do Chatwoot o ID dela no WhatsApp, e a API do Chatwoot não deixa fazer isso. Sem esse ID, o Chatwoot não acompanha a entrega nem a leitura do anexo, e uma resposta que cite essa mensagem não chega ao WhatsApp. O usuário só lê e atualiza as colunas de `messages` que o Evolution usa, para não entregar ao Evolution a senha do Chatwoot.

## Consequências

Uma versão nova do Evolution que use outras colunas ou tabelas falha com erro de permissão no log até o `grants` do Chatwoot em `ansible/group_vars/all.yml` ser ampliado. A importação do histórico do celular, que precisaria de escrita em várias tabelas, continua desligada.
