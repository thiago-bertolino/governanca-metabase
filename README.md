# Governança do Metabase com Airflow

Três DAGs no Apache Airflow que mantêm o Metabase organizado. Todo mês, elas arquivam as questions e os dashboards que ninguém usa mais e desativam os usuários que pararam de acessar.

Criei essas rotinas como analista de dados numa empresa de turismo. Defini as regras, escrevi as consultas SQL e montei as DAGs, que rodam direto no banco de aplicação do Metabase.

**Sobre o código:** a URL do Metabase, o ID da collection de arquivados e os IDs dos usuários protegidos foram trocados por parâmetros. As regras são as mesmas usadas na empresa.

## O problema

Com o tempo, o Metabase acumula questions e dashboards feitos para uma análise pontual, para teste ou que perderam o sentido quando o negócio mudou. Eles continuam aparecendo nas buscas e nas collections, e o ambiente fica cada vez mais difícil de navegar.

O risco maior é outro: alguém abrir um dashboard abandonado e usar um número que não corresponde mais à realidade, porque a regra de negócio mudou, a tabela de origem mudou ou o filtro deixou de fazer sentido. Ninguém mantém o que ninguém usa, mas o que ninguém usa continua disponível para consulta.

Com os usuários acontece o mesmo. Quem saiu da empresa ou mudou de área continua com acesso, às vezes como administrador.

Sem uma rotina, essa limpeza depende de alguém lembrar de fazer e decidir caso a caso.

## A solução

Três DAGs mensais, que rodam todo dia 1 à meia-noite:

| DAG | O que faz | Regra |
|---|---|---|
| `arquivar_questions_inativas_metabase` | Arquiva questions | Nenhuma execução nos últimos 3 meses |
| `arquivar_dashboards_inativos_metabase` | Arquiva dashboards e move para a collection de arquivados | Sem visualização nos últimos 3 meses, até 1 card ou "teste" no nome |
| `desativar_usuarios_inativos_metabase` | Desativa usuários e tira o acesso de administrador dos inativos | Sem login nos últimos 3 meses |

Nada criado nos últimos 3 meses é arquivado ou desativado, para a rotina não pegar algo que acabou de ser feito.

## Como funciona

### Questions

1. A DAG monta a tabela `limpeza_questions_metabase`, com uma linha por question ativa: nome, link, data de criação, data da última alteração, execuções nos últimos meses, execuções no total e se ela será arquivada.
2. As questions marcadas são arquivadas e ganham a data no início do nome, como `Desativado em: 2026-12-01 Vendas por canal`. Quem encontrar a question na lixeira sabe quando ela saiu.

As execuções vêm da tabela `query_execution`, que registra cada vez que uma question roda, sozinha ou dentro de um dashboard. Uma question usada num dashboard aberto todo dia continua ativa.

A tabela de auditoria fica no banco depois da execução. Dá para consultar o que foi arquivado no mês e por quê.

### Dashboards

Um dashboard é arquivado quando cumpre pelo menos uma destas condições:

| Regra | De onde vem |
|---|---|
| Ninguém abriu nos últimos 3 meses | Última visualização em `view_log` |
| Tem no máximo 1 card | Contagem em `report_dashboardcard` |
| Tem "teste" no nome | Nome em `report_dashboard` |

Os dashboards arquivados vão para uma collection criada só para eles. Assim, eles saem das collections das áreas, mas ficam juntos num lugar conhecido caso alguém precise recuperar um.

### Usuários

1. Usuários sem login nos últimos 3 meses são desativados. Quem nunca fez login conta a partir da data de cadastro.
2. Usuários desativados perdem o acesso de administrador. Se a conta for reativada, ela volta como usuário comum.

Alguns usuários ficam de fora, como o usuário de serviço do time de dados, que roda integrações e não faz login pela tela. Os IDs desses usuários ficam no parâmetro `usuarios_protegidos`.

## Decisões de projeto

**Arquivar em vez de excluir.** Questions e dashboards vão para a lixeira do Metabase e podem ser restaurados com um clique. Usuários são desativados, não apagados, então o histórico de quem criou cada item continua.

**Prazo para itens novos.** Uma question recém-criada ainda não teve tempo de ser usada. Sem esse prazo, ela seria arquivada no mês seguinte à criação.

**Nunca usado conta pela data de criação.** Um dashboard que nunca foi aberto não tem registro em `view_log`. Sem tratar esse caso, ele nunca seria arquivado, justamente o caso mais claro de item sem uso.

**Tabela de auditoria para as questions.** Em vez de arquivar direto, a rotina primeiro grava as candidatas numa tabela. Isso permite conferir o resultado e responder quando alguém pergunta onde foi parar uma question.

**SQL direto no banco do Metabase.** Para regras em lote, é mais simples que a API, e cada regra fica legível numa consulta. O custo é depender das tabelas internas do Metabase, que podem mudar entre versões. Vale rodar as consultas de leitura e conferir o resultado depois de cada atualização do Metabase.

**Parâmetros no topo de cada DAG.** Prazo de inatividade, número mínimo de cards, collection de arquivados e usuários protegidos ficam em `params`, sem precisar mexer no SQL.

**Rodar de novo dá o mesmo resultado.** A tabela de auditoria é limpa a cada execução, e cada `UPDATE` só age sobre o que ainda está ativo.

## Como usar

Pré-requisitos: Apache Airflow 2.x e o banco de aplicação do Metabase em PostgreSQL.

1. Copie a pasta `dags/` para a pasta de DAGs do Airflow.
2. Crie a conexão `metabase_postgres` apontando para o banco do Metabase, com permissão de escrita:

```bash
airflow connections add metabase_postgres \
    --conn-type postgres \
    --conn-host SEU_HOST \
    --conn-port 5432 \
    --conn-schema metabase \
    --conn-login SEU_USUARIO \
    --conn-password SUA_SENHA
```

3. No Metabase, crie a collection que vai receber os dashboards arquivados e coloque o ID dela em `collection_arquivados`.
4. Ajuste os parâmetros de cada DAG: `meses_inatividade`, `url_metabase`, `maximo_cards` e `usuarios_protegidos`.
5. Antes da primeira execução, faça um backup do banco do Metabase e rode as DAGs manualmente uma vez para conferir o resultado.

## Estrutura

```
governanca-metabase/
├── dags/
│   ├── arquivar_questions_inativas.py   # DAG das questions
│   ├── arquivar_dashboards_inativos.py  # DAG dos dashboards
│   ├── desativar_usuarios_inativos.py   # DAG dos usuários
│   └── sql/
│       ├── criar_tabela_auditoria.sql
│       ├── arquivar_questions_inativas.sql
│       ├── arquivar_dashboards_inativos.sql
│       └── desativar_usuarios_inativos.sql
├── requirements.txt
└── README.md
```

## Ferramentas

Apache Airflow, SQL (PostgreSQL) e Metabase.

## Autor

Thiago Bertolino, analista de dados · [github.com/thiago-bertolino](https://github.com/thiago-bertolino)
