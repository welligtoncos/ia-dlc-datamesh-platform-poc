# NFR Design Plan — u1-data-platform

**Estágio**: CONSTRUCTION — Design NFR (planejamento)
**Unidade**: `u1-data-platform` (não `u1-identity-iam`)
**Entrada**: `nfr-requirements.md` + `tech-stack-decisions.md` (POC, sem HA/CI/SLO, Glue 4.0 2×G.1X, state local, tests/ + README).

## Decisões resolvidas

| Q | Decisão |
|---|---------|
| 1 | Retry nativo; P1 reexecuta |
| 2 | Workers fixos 2 × G.1X |
| 3 | Reexecução sobrescreve partições `dt` |
| 4 | Privado + BPA + SSE-S3; sem lifecycle extra |
| 5 | `force_destroy` ligado na POC |
| 6 | GitIgnore, ExampleTfvars, Lockfile, README, VerifyScript |

Preencha cada `[Answer]:`. Artefatos em `nfr-design/` só após as respostas.

Sem filas, caches, circuit breakers de aplicação — o único runtime é o Glue Job pontual.

---

## Question 1
Padrão de resiliência para falha de `apply` ou do job (throttling, rede)?

A) Retries padrão do provider Terraform/AWS e do Glue; P1 reexecuta o comando se falhar

B) Wrapper em `tests/` com retry/backoff de `apply` e `start-job`

X) Other (please describe after [Answer]: tag below)

[Answer]: A — retries nativos do provider e do Glue; P1 reexecuta se falhar. Igual ao Projeto 1 (Q1-A): wrapper de retry (B) é complexidade sem retorno numa POC de um operador.

---

## Question 2
Padrão de escala (já fixamos 4 buckets, 1 job, seed pequeno)?

A) Nenhum componente extra de escala; workers do job fixos (2 × G.1X)

B) Auto-scaling de DPU / vários jobs por camada

X) Other (please describe after [Answer]: tag below)

[Answer]: A — sem auto-scaling; workers fixos (2×G.1X). Coerente com escala fixa já fechada; B contraria o Q1/Q5 dos NFR requirements.

---

## Question 3
Padrão de desempenho / reexecução do job nas mesmas partições `dt`?

A) Reexecução **sobrescreve** os objetos das partições já declaradas (job idempotente o bastante para a POC)

B) Só append (nunca sobrescreve) — risco de duplicar linhas no Athena

X) Other (please describe after [Answer]: tag below)

[Answer]: A — reexecução sobrescreve os objetos das partições declaradas (idempotente o bastante). Esta é a escolha importante: append (B) duplicaria linhas no Athena a cada rerun, e "rodar de novo e ver o mesmo resultado" é exatamente o que você quer numa POC que vai reexecutar várias vezes durante os testes. Sobrescrever mantém o resultado determinístico.

---

## Question 4
Padrão de segurança de objetos (além de SSE-S3, BPA e LF já fechados)?

A) Deny by default da plataforma: buckets privados, sem website hosting, sem ACL pública; sem lifecycle extra

B) A + lifecycle que expira versões antigas (reduz custo/lixo do versioning)

C) Object Lock / retenção legal (overkill para POC)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — deny by default (buckets privados, sem website, sem ACL pública), sem lifecycle extra. Para uma POC de seed pequeno, lifecycle de expiração de versões (B) é otimização de custo desnecessária — o volume é irrisório; Object Lock (C) é overkill assumido.

---

## Question 5
Como o `destroy` trata buckets **versionados** (US-7, apply/destroy limpos)?

A) `force_destroy` (ou equivalente) **ligado** na POC para o destroy esvaziar versões e remover os 4 buckets

B) `force_destroy` desligado: P1 esvazia na mão antes do destroy (mais seguro, destroy mais frágil)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — force_destroy ligado. Aqui é decisão pragmática de POC: buckets versionados sem force_destroy fazem o terraform destroy falhar (não remove bucket não-vazio), e a US-7 exige destroy limpo. Ligar force_destroy é o que torna o teardown reproduzível.

---

## Question 6
Quais componentes lógicos NFR existem (não são S3/Glue/Athena/LF)?

A) `GitIgnore` (state + `*.tfvars`), `ExampleTfvars` (ARNs do contrato), `Lockfile`, `Readme` (US-4/5/7), `VerifyScript` em `tests/`

B) A + `Makefile` com alvos fmt/validate/plan

C) Só README; o resto fica implícito no Code Generation

X) Other (please describe after [Answer]: tag below)

[Answer]: A — GitIgnore, ExampleTfvars, Lockfile, README (US-4/5/7), VerifyScript em tests/. Idêntico ao Projeto 1 (Q6-A): o Makefile (B) duplicaria numa terceira superfície comandos que README e tests/ já cobrem.

---

## Checklist de execução (após respostas)

- [x] Gerar `aidlc-docs/construction/u1-data-platform/nfr-design/nfr-design-patterns.md`
- [x] Gerar `aidlc-docs/construction/u1-data-platform/nfr-design/logical-components.md`
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras

- Extensões Security / Resiliency / PBT: N/A
- Sem WAF, multi-AZ, cache, fila, circuit breaker
- Sem criar IAM
