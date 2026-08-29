# Functional Design Plan — u1-data-platform

**Estágio**: CONSTRUCTION — Design Funcional (planejamento)
**Unidade**: `u1-data-platform` (não `u1-identity-iam`)
**Workspace**: `D:\projetos-ia-aws\ia-dlc-datamesh-platform-poc`
**Agnóstico a tecnologia**: schema, pipeline, grants e validações; sem resources AWS concretos (isso é Infrastructure Design / Code)

## Decisões resolvidas

| Q | Decisão |
|---|---------|
| 1 | Atributos: `id`, `event_ts`, `customer_id`, `amount`, `currency`, `status` |
| 2 | Partição `dt` nas três camadas, valores no catálogo |
| 3 | Recorte `status = CONFIRMED`, mesmo grain, Parquet |
| 4 | CSV no repo (~10–20 linhas) no apply |
| 5 | Tabela `transactions`; database separa a camada |
| 6 | Falha se `sor` vazio ou schema divergente; `spec` vazio = sucesso |
| 7 | Grants location + database + tabela |
| 8 | ARN de role + account-id `082846230365` |

Preencha cada `[Answer]:`. Os artefatos em `aidlc-docs/construction/u1-data-platform/functional-design/` só são gerados depois das respostas.

Frontend/UI: **N/A** (sem interface). Sem pergunta de UI.

---

## Já fechado (não reperguntar)

- Conta `082846230365`, `sa-east-1`, `dev`, `datamesh-poc`
- Camadas `sor` → `sot` → `spec`; sem crawler; schema IaC-owned
- Script em `s3://datamesh-poc-dev-sor/scripts/`
- SSE-S3; BPA + versioning; LF mínimo; sem IAM neste repo
- Cinco módulos lógicos; um apply; US-4 deny / US-5 / US-7 = Build and Test

---

## Question 1
Quais atributos da tabela de transações (mesmo conceito nas três camadas; tipos físicos no FD após a resposta)?

A) Mínimo: `id`, `event_ts`, `amount`, `status`

B) Completo o bastante para recorte: `id`, `event_ts`, `customer_id`, `amount`, `currency`, `status`

C) Igual a B, mais `channel` (origem da transação)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — id, event_ts, customer_id, amount, currency, status. É o mínimo que ainda permite um recorte com significado (precisa de status e customer_id); A é pobre demais para provar o hop, C (channel) adiciona coluna sem uso na POC.

---

## Question 2
Partições das tabelas (declaradas no catálogo IaC; o job **não** cria partição nova)?

A) Sem partição — uma location plana por tabela (POC mais simples)

B) Uma partição `dt` (data do evento, `yyyy-mm-dd`) nas três camadas, valores do seed/job alinhados ao que o catálogo já declara

C) Partição só em `sot` e `spec`; `sor` (CSV) sem partição

X) Other (please describe after [Answer]: tag below)

[Answer]: B — uma partição dt (yyyy-mm-dd) nas três camadas, valores do seed alinhados ao que o catálogo já declara. Particionar é parte do que a arquitetura demonstra; deixar sor sem partição (C) criaria assimetria de schema entre camadas sem ganho.

---

## Question 3
O que o hop `sot` → `spec` faz (o “recorte/agregação simples”)?

A) Recorte: grava em `spec` só linhas com `status` = valor canônico (ex.: `CONFIRMED`), mesmo grain da transação, em Parquet

B) Agregação: uma linha por `dt` (e/ou `customer_id`) com soma de `amount` e contagem

C) Recorte **e** agregação (filtra status e depois agrega)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — recorte por status = CONFIRMED, mesmo grain, em Parquet. Mantém o pipeline simples e legível. Agregação (B/C) muda o grain e complica a validação sem agregar valor à prova de conceito — o objetivo é mostrar o fluxo governado, não ETL sofisticado.

---

## Question 4
Como é o seed no `sor`?

A) CSV versionado no repo (cerca de 10–20 linhas), publicado no apply no prefixo da tabela `sor`

B) CSV mínimo (3 linhas) só para provar o job

C) Sem arquivo no repo: o apply gera um CSV inline de exemplo

X) Other (please describe after [Answer]: tag below)

[Answer]: A — CSV versionado no repo (~10–20 linhas), publicado no apply. 3 linhas (B) é pouco para o recorte mostrar filtragem real (você quer alguns CONFIRMED e alguns não); CSV inline (C) esconde o dado numa string de HCL, pior de manter.

---

## Question 5
Nomes lógicos das tabelas nos três databases?

A) Mesmo nome em todas as camadas: `transactions`

B) Prefixo de camada: `transactions` em todos, database já separa a camada (`…-sor` / `…-sot` / `…-spec`)

C) Nomes distintos: `transactions_raw`, `transactions_std`, `transactions_curated`

X) Other (please describe after [Answer]: tag below)

[Answer]: B — transactions em todas as camadas; o database já separa (…-sor/-sot/-spec). Consistente com a nomenclatura por database que fechamos na Q4 dos requisitos. Nomes distintos (C) seriam redundantes já que o database carrega a camada.

---

## Question 6
Quando o job da malha deve **falhar** (regra de negócio de execução)?

A) Falha se o `sor` estiver vazio, se o schema do CSV não bater com o catálogo, ou se não conseguir escrever `sot`/`spec`

B) Falha só em erro de escrita; `sor` vazio gera `sot`/`spec` vazios e sucesso

C) Falha se `sor` vazio ou schema divergente; `spec` vazio após recorte (zero linhas CONFIRMED) ainda é sucesso

X) Other (please describe after [Answer]: tag below)

[Answer]: C — falha se sor vazio ou schema divergente; spec vazio após recorte (zero CONFIRMED) é sucesso. É a regra correta: entrada quebrada é erro real, mas "nenhuma linha passou no filtro" é resultado legítimo, não falha. A confundiria recorte vazio com erro; B deixaria passar entrada corrompida.

---

## Question 7
Granularidade lógica dos grants Lake Formation (positivo; deny sem grant = Build and Test)?

A) Location das quatro areas + permissão de database e de tabela em cada camada (Glue: dados R/W; Analytics: só leitura)

B) Só location + database (tabelas herdam)

C) Só location + tabela (database sem grant explícito)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — grants em location + database + tabela por camada (Glue R/W dados, Analytics só leitura). Explícito nos três níveis é o que torna o teste de deny (US-4) inequívoco. "Herdam do database" (B) e "database sem grant" (C) deixam o comportamento de herança do LF ambíguo — ruim justamente na história que precisa provar allow vs deny.

---

## Question 8
Validação de entrada do Projeto 1 (ARNs) **antes** de considerar o provisionamento válido?

A) Falha se `glue_role_arn` ou `analytics_role_arn` estiver vazio ou não for ARN de IAM role

B) Não validar formato; a API da nuvem falha se o ARN for inválido

C) Validar formato de ARN **e** que o account-id do ARN é `082846230365`

X) Other (please describe after [Answer]: tag below)

[Answer]:C — validar formato de ARN e que o account-id é 082846230365. Mesma escolha de fail-fast do Projeto 1 (Q5 do FD lá), e aqui reforça diretamente o risco que você mesmo levantou: garante que os ARNs são da conta certa antes do apply, evitando plugar roles de conta errada.

Padrão: quase tudo é "simples mas suficiente para provar a governança". As duas escolhas mais importantes são a Q7-A (grants explícitos nos três níveis, para o deny da US-4 ser limpo) e a Q8-C (validar a conta dos ARNs, que fecha o risco de descasamento entre os dois projetos que a gente vinha rastreando).

---

## Checklist de execução (após respostas)

- [x] Carregar unit-of-work, stories e este plano
- [x] Gerar `aidlc-docs/construction/u1-data-platform/functional-design/business-logic-model.md`
- [x] Gerar `aidlc-docs/construction/u1-data-platform/functional-design/business-rules.md`
- [x] Gerar `aidlc-docs/construction/u1-data-platform/functional-design/domain-entities.md`
- [x] Não criar `frontend-components.md` (N/A)
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras da geração

- Idioma: português
- Unidade só `u1-data-platform`
- Sem lista de `aws_*` resources
- Nenhuma regra cria IAM
- Extensões Security / Resiliency / PBT: N/A
