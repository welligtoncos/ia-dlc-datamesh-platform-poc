# Story Generation Plan — Plataforma Data Mesh (Projeto 2)

**Estágio**: INCEPTION — Histórias de Usuário (Parte 1: Planejamento)
**Fonte**: `aidlc-docs/inception/requirements/requirements.md`
**Avaliação**: `aidlc-docs/inception/plans/user-stories-assessment.md` (Execute = Yes)

## Decisões resolvidas (respostas)

| Q | Decisão |
|---|---------|
| 1 | Híbrido: uma história por capability; cada história declara persona + valor |
| 2 | 6–8 histórias (granularidade por capability) |
| 3 | Glue Job **não** é persona; entra só nos critérios de aceite da história do pipeline |
| 4 | Projeto 1 **não** é persona; consumir ARNs / não criar IAM fica como critério |
| 5 | Gherkin para jornadas do job e do analista; checklist para provisionamento Terraform |
| 6 | Duas histórias de dados: seed+schema no `sor`; job materializa `sot`+`spec` |
| 7 | História própria de LF mínimo **e** história própria de isolamento/destroy |

**Personas a gerar:** Engenheiro de dados, Analista/BI. Glue Job e Projeto 1 não são personas.

**Conjunto previsto (7 histórias):**
1. Buckets + workgroup Athena
2. Catálogo IaC + seed no `sor`
3. Glue Job materializa `sot` + `spec`
4. Lake Formation mínimo (register + grants)
5. Consulta Athena pelo analista
6. Outputs do stack (sem reexportar roles)
7. Destroy / isolamento do IAM do Projeto 1

A geração (Parte 2) só começa após a **aprovação explícita** deste plano.

Itens já fechados nos requisitos (não reperguntar): sem IAM neste repo; nomes do contrato; fluxo `sor` → `sot` → `spec`; sem crawler; LF mínimo; schema IaC-owned; script em `sor/scripts/`; SSE-S3; BPA + versioning.

---

## 1. Metodologia

Converter RF1–RF9 e as personas do documento de requisitos em histórias INVEST, sem detalhar implementação Terraform (sem lista de `aws_*` resources, arquivos `.tf` ou sprints).

Artefatos obrigatórios da Parte 2:
- `aidlc-docs/inception/user-stories/personas.md`
- `aidlc-docs/inception/user-stories/stories.md`

---

## 2. Opções de decomposição (trade-offs)

| Abordagem | Benefício | Risco neste projeto |
|-----------|-----------|---------------------|
| Jornada do usuário | Segue apply → job → Athena → destroy | Pode misturar buckets, catalog e LF numa história grande |
| Funcionalidade | Uma história por capability (S3, catalog, job, Athena, LF, isolamento) | Menos ênfase no ator |
| Persona | Agrupa por Engenheiro / Analista / Glue Job | Glue Job é sistema; histórias “Como Glue Job” podem ficar artificiais |
| Domínio | Armazenamento vs catálogo vs compute vs governança | Poucos domínios; pode ficar grosso |
| Epic | Epics por camada (sor/sot/spec) | Overhead alto; o valor é a malha, não cada bucket isolado |
| Híbrido | Capability + persona explícita em cada história | Precisa regra clara (pergunta 1) |

---

## 3. Perguntas de planejamento

## Question 1
Qual abordagem de decomposição deve guiar as histórias?

A) Por funcionalidade: buckets+workgroup, catálogo+seed, Glue Job, Lake Formation, consulta Athena, destroy/isolamento IAM

B) Por persona: um conjunto para o Engenheiro e outro para o Analista (Glue Job só como ator de aceite)

C) Por jornada: provisionar malha → executar pipeline → consultar → destruir sem tocar o Projeto 1

D) Híbrido: organizar por funcionalidade (A), mas cada história declara persona + valor

X) Other (please describe after [Answer]: tag below)

[Answer]: D — híbrido (capability + persona/valor explícitos). Mesmo padrão que fechamos no Projeto 1, mantém consistência.

---

## Question 2
Qual granularidade das histórias?

A) Uma história por capability (cerca de 6–8: buckets/workgroup, catálogo+seed, job da malha, LF mínimo, consulta do analista, outputs, destroy sem IAM)

B) Mais fina (separar cada bucket, cada database, upload do script, seed, cada hop do pipeline)

C) Mais grossa (2–3 histórias: provisionar plataforma, usar plataforma, teardown)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — ~6–8 histórias por capability. Granularidade certa; B fragmenta demais, C agrupa demais.  

---

## Question 3
O Glue Job deve ser persona/ator de história (sistema) ou só aparecer nos critérios de aceite?

A) Persona de sistema: histórias do tipo “Como Glue Job, preciso ler sor e escrever sot/spec…”

B) Não é persona: só Engenheiro e Analista são personas; o Job entra nos critérios de aceite da história do pipeline

X) Other (please describe after [Answer]: tag below)

[Answer]: B — Glue Job não é persona; entra como ator de aceite. Idêntico à decisão do Projeto 1.

---

## Question 4
Como tratar o Projeto 1 (dono das roles)?

A) Persona “Camada de identidade (Projeto 1)” com história própria de consumo dos ARNs

B) Sem persona extra: “não criar IAM / consumir `glue_role_arn` e `analytics_role_arn`” fica como critérios nas histórias de job, consulta e isolamento

X) Other (please describe after [Answer]: tag below)

[Answer]: B — Projeto 1 sem persona; "consumir glue_role_arn/analytics_role_arn, não criar IAM" vira critério nas histórias. Simétrico ao que fizemos lá (Projeto 2 também não virou persona).

---

## Question 5
Formato dos critérios de aceite?

A) Given / When / Then (Gherkin)

B) Checklist testável (apply, job run, query Athena, destroy)

C) Gherkin para jornadas do job e do analista; checklist para provisionamento Terraform

X) Other (please describe after [Answer]: tag below)

[Answer]: C — Gherkin para jornadas (job e analista), checklist para provisionamento. Mesma lógica do Projeto 1: cada natureza com a ferramenta certa.

---

## Question 6
O pipeline `sor` → `sot` → `spec` deve ser quantas histórias?

A) Uma história única do Glue Job cobrindo os três hops (CSV → Parquet → recorte)

B) Três histórias (um hop cada)

C) Duas: seed+schema no `sor` (Engenheiro) e job que materializa `sot`+`spec` (Engenheiro; Job só no aceite)

X) Other (please describe after [Answer]: tag below)

[Answer]: C — duas histórias: seed+schema no sor (Engenheiro) e job que materializa sot+spec (Job só no aceite). Uma história só (A) misturaria provisionamento com execução; três (B) fragmenta hops que não entregam valor isolado.

---

## Question 7
Onde colocar Lake Formation (registrar locations + grants) e o isolamento “destroy não apaga roles”?

A) Duas histórias próprias: LF mínimo (RF6) e isolamento/destroy (RF9 + RNF3)

B) Só critérios dentro das histórias de buckets, job e consulta — sem histórias próprias

C) História própria de isolamento/destroy; LF só como critérios nas histórias de job e consulta

X) Other (please describe after [Answer]: tag below)

[Answer]: A — LF mínimo e isolamento/destroy como histórias próprias. São os dois pontos que provam o projeto (governança + "destroy não apaga as roles do Projeto 1") — merecem crítério de aceite dedicado, não diluído.

---

## 4. Checklist de execução (Parte 2 — após aprovação)

- [x] Carregar `requirements.md` e este plano aprovado
- [x] Gerar `personas.md` com as personas definidas pelas respostas (arquétipo, objetivos, dores, histórias associadas)
- [x] Mapear cada persona às histórias correspondentes
- [x] Gerar `stories.md` com a decomposição e granularidade aprovadas
- [x] Garantir INVEST em cada história (Independent, Negotiable, Valuable, Estimable, Small, Testable)
- [x] Incluir critérios de aceite no formato aprovado, rastreáveis a RF/RNF
- [x] Tratar pipeline, LF e isolamento conforme as perguntas 6 e 7
- [x] Revisar cobertura: RF1–RF9 e RNF relevantes sem vazamento de implementação Terraform
- [x] Atualizar checkboxes deste plano e `aidlc-state.md`

---

## 5. Regras da geração (não negociáveis)

- Idioma: português
- Sem cronograma, sprint ou lista de resources AWS neste estágio
- Histórias descrevem **o que** o ator obtém, não **como** o HCL é escrito
- Extensões Security / Resiliency / PBT: N/A (desabilitadas); menor privilégio via contrato do Projeto 1 + RF6/RF7/RF9
- Nenhuma história pede criação de IAM role/policy neste repositório
