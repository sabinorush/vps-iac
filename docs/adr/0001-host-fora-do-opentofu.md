# O host fica fora do OpenTofu

O host é criado à mão no fornecedor e não é declarado no OpenTofu, mesmo existindo provider da Contabo. Ele é descartável: o Ansible o monta a partir de um Debian limpo, e os dados voltam pelo backup. Assim, trocar de fornecedor é criar a máquina em outro lugar, mudar o IP no inventory e na variável do OpenTofu, e rodar o playbook. Não compensa gerenciar por código a criação de um único servidor pago.
