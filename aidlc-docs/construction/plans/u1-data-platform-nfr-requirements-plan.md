# NFR Requirements Plan — u1-data-platform

**Estágio**: CONSTRUCTION — Requisitos NFR (planejamento)
**Unidade**: `u1-data-platform` (não `u1-identity-iam`)
**Workspace**: `D:\projetos-ia-aws\ia-dlc-datamesh-platform-poc`
**Já fechado**: Terraform `>= 1.7.5`, AWS Provider `~> 5.0`, `sa-east-1`, state local, SSE-S3, BPA+versioning, sem IAM, PowerShell sem `-var-file=`, extensões Security/Resiliency/PBT desabilitadas.

## Decisões resolvidas

| Q | Decisão |
|---|---------|
| 1 | Escala fixa de POC |
| 2 | Sem SLO numérico |
| 3 | State local + cópia manual |
| 4 | gitignore `*.tfvars`; `example.tfvars` com ARNs do contrato |
| 5 | Glue 4.0 Spark Python, G.1X × 2 |
| 6 | Sem alarme; README das provas US-4/5/7 |
| 7 | fmt/validate + `tests/` sem CI |

Preencha cada `[Answer]:`. Artefatos em `nfr-requirements/` só após as respostas.

Usabilidade de UI: **N/A** (sem frontend).

---

## Question 1
Escalabilidade: a malha precisa de capacidade além desta POC (seed de dezenas de linhas, um job, um workgroup)?

A) Não — escala fixa de POC (4 buckets, 1 job, 3 tabelas, volume de exemplo)

B) Sim — desenhar para crescimento (partições dinâmicas, job elástico, vários workgroups)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — escala fixa de POC (4 buckets, 1 job, 3 tabelas, volume de exemplo). Desenhar para crescimento (B) é otimização prematura; o objetivo é provar o padrão, não escalar.

---

## Question 2
Desempenho: há SLO numérico para apply, job ou query Athena?

A) Nenhum SLO — apply e job em tempo de engenheiro (minutos) são aceitáveis; Athena “responde na prática”

B) Job deve completar o seed em menos de 5 minutos; sem SLO de Athena

C) Apply < 3 min e job < 5 min em conta vazia desta POC

X) Other (please describe after [Answer]: tag below)

[Answer]: A — nenhum SLO numérico. Simétrico ao Projeto 1 (Q2-A). Apply/job em minutos e Athena "responde na prática" bastam; SLO seria métrica para manter sem valor na POC.

---

## Question 3
Disponibilidade / DR: state e região?

A) Sem HA/DR — uma região (`aws_region`), state local no disco do P1, backup informal

B) State local + cópia manual opcional (P1); ainda sem backend remoto

C) Subir para S3+lock nesta unidade (reabre a decisão de requirements)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — state local + cópia manual opcional. Mesma escolha do Projeto 1 (Q3-B): não reabre backend remoto (que C faria), mas guarda a higiene barata de copiar o state — que aqui importa até mais, porque este stack cria buckets/databases reais que você não quer perder de vista.

---

## Question 4
Segurança operacional (além de LF/IAM do Projeto 1 e SSE-S3/BPA já fechados)?

A) Só o já definido: gitignore de state/`*.tfvars` reais, `example.tfvars` commitado, tags, fail-fast de ARNs

B) A + `example.tfvars` com os ARNs do contrato da POC documentados (como o PRD pediu) e `terraform.tfvars` gitignorado

C) A + B + encriptar o state local (incomum para POC)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — o já definido + example.tfvars com os ARNs do contrato documentados e terraform.tfvars gitignorado. É exatamente o que o PRD pediu e o que operacionaliza a conexão com o Projeto 1: o example.tfvars vira o lugar onde você cola os ARNs reais. C (encriptar state) é incomum para POC, como o próprio plano nota.

---

## Question 5
Stack do Glue Job (além de Terraform/AWS provider já fechados)?

A) Glue 4.0, Spark + Python, worker `G.1X`, 2 workers (mínimo suficiente para o seed)

B) Glue 4.0, Spark + Python, 1 worker `G.1X`

C) Python Shell (sem Spark) — job mínimo sem DataFrame

X) Other (please describe after [Answer]: tag below)

[Answer]: A — Glue 4.0, Spark + Python, G.1X, 2 workers. Aqui a escolha é técnica: para um pipeline sor→sot→spec com leitura CSV, escrita Parquet e recorte, Spark é o caminho natural (DataFrame). Python Shell (C) não tem Spark e complicaria o Parquet particionado; 1 worker (B) é o mínimo teórico mas 2× G.1X é o piso prático confortável para o seed sem risco de sub-provisionar.

---

## Question 6
Confiabilidade / observabilidade desta unidade?

A) Sem alarmes CloudWatch — falha no CLI (`apply` / run do job / query); logs nativos do Glue bastam

B) Sem alarme; README documenta apply, start-job, query Athena, destroy isolado e os denies (US-4/US-5/US-7)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — sem alarme, mas README documenta apply, start-job, query, destroy isolado e os denies (US-4/5/7). Igual ao Projeto 1 (Q6-B): nada a monitorar continuamente, mas documentar como rodar as validações negativas transforma os critérios de aceite em algo repetível.

---

## Question 7
Manutenibilidade / verificação no repo?

A) `terraform fmt` + `terraform validate` + README (apply/job/Athena/destroy)

B) A + `tests/` com comandos documentados (sem CI): validate, e checklist da query/deny

C) A + B + GitHub Actions nesta POC (CI/CD estava fora de escopo)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — fmt+validate+README + tests/ com comandos documentados, sem CI. Mesma linha do Projeto 1 (Q7-B): verificação repetível sem a maquinaria de GitHub Actions (C), que é sobre-engenharia para POC pessoal.

---

## Checklist de execução (após respostas)

- [x] Gerar `aidlc-docs/construction/u1-data-platform/nfr-requirements/nfr-requirements.md`
- [x] Gerar `aidlc-docs/construction/u1-data-platform/nfr-requirements/tech-stack-decisions.md`
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras

- Extensões Security / Resiliency / PBT: N/A — não exigir WAF, multi-AZ, PBT
- Não criar IAM; não reabrir KMS
