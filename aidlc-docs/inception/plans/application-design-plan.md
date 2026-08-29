# Application Design Plan — Plataforma Data Mesh (Projeto 2)

**Estágio**: INCEPTION — Design da Aplicação (planejamento)
**Fontes**: `requirements.md`, `stories.md`, `personas.md`, `execution-plan.md`
**Adaptação**: IaC Terraform + script Glue (sem API HTTP). Componentes = blocos lógicos da malha; “métodos” = interfaces (entradas/saídas), não classes. **Nenhum componente cria IAM.**

## Decisões resolvidas (respostas)

| Q | Decisão |
|---|---------|
| 1 | Cinco componentes; bootstrap é suporte |
| 2 | Híbrido: ciclo Terraform + entradas/saídas por componente |
| 3 | Serviço lógico `DataPlatform` = um apply |
| 4 | Acoplamento por locations + ARNs consumidos; ninguém cria role |
| 5 | OutputContract só nomes deste stack |
| 6 | US-4 deny / US-5 / US-7 = Build and Test |
| 7 | Composição plana; `DataPlatform` é rótulo |

Preencha cada `[Answer]:`. A geração dos artefatos em `aidlc-docs/inception/application-design/` só começa após as respostas (e esclarecimentos, se houver).

---

## Contexto já fechado (não perguntar de novo)

- Root module plano; arquivos por domínio (`s3.tf`, `catalog.tf`, `glue.tf`, `athena.tf`); sem `modules/`
- Sem `aws_iam_role` / `aws_iam_policy`; consome `glue_role_arn` e `analytics_role_arn`
- Sem crawler; schema IaC-owned; script em `sor/scripts/`
- LF mínimo (register + grants); US-4 = allow + deny sem grant (Não-consumidor)
- Outputs **não** reexportam as roles como recurso deste stack
- Glue Job, Projeto 1, Não-consumidor e Não-escritor são atores de aceite, não componentes de software
- Conta `082846230365` (confirmada no Projeto 1)

---

## Perguntas de design

## Question 1
Quais limites de componentes lógicos devem aparecer em `components.md`?

A) Cinco: `StorageAndQuery` (4 buckets + workgroup), `CatalogSeed` (databases/tabelas + CSV), `GlueJob` (script + job), `LakeFormationGov` (register + grants), `OutputContract` — bootstrap (versions/provider/vars) é só suporte do root

B) Quatro: `StorageAndQuery`, `CatalogAndJob` (schema + compute juntos), `LakeFormationGov`, `OutputContract`

C) Três: `DataMeshCore` (S3 + catalog + job + Athena), `LakeFormationGov`, `OutputContract`

X) Other (please describe after [Answer]: tag below)

[Answer]: A — cinco componentes (StorageAndQuery, CatalogSeed, GlueJob, LakeFormationGov, OutputContract). Cada um tem responsabilidade e contrato próprios; juntar catalog+job (B) ou tudo num core (C) esconderia a fronteira governança↔dados que é justamente o que a POC prova. Bootstrap fica como suporte, igual ao Projeto 1 (Q1-B lá).

---

## Question 2
Como representar “métodos” / interfaces em `component-methods.md` (não há classes de aplicação)?

A) Interface por componente = variáveis de entrada + atributos de saída (ex.: `GlueJob` entra `glue_role_arn` + path do script; sai `job_name`)

B) Interface = só operações do root (`plan`, `apply`, `output`, `destroy`); componentes não declaram métodos

C) Híbrido: root expõe o ciclo Terraform; cada componente declara entradas (vars/ARNs/paths) e saídas (nomes de bucket, database, job, workgroup)

X) Other (please describe after [Answer]: tag below)

[Answer]: C — híbrido: root expõe o ciclo Terraform, cada componente declara entradas/saídas. Mesma escolha e mesmo racional do Projeto 1.

---

## Question 3
O que é a “camada de serviço” em `services.md`?

A) Um serviço `DataPlatform`: um único `terraform apply` orquestra storage, catalog, job, Athena, LF e outputs

B) Sem serviço: só componentes; o root Terraform é orquestrador implícito, documentado em uma frase em `services.md`

C) Dois serviços lógicos: `Provisioning` (apply) e `Runtime` (job + Athena) — mesmo com um único apply

X) Other (please describe after [Answer]: tag below)

[Answer]: A — serviço lógico DataPlatform (um apply coeso). Simétrico ao IdentityPlatform. Descarto o C (Provisioning vs Runtime): o "runtime" do job/Athena não é provisionado por este stack, então virar serviço criaria fronteira que o apply único não tem.

---

## Question 4
Qual o acoplamento permitido entre os componentes de dados (sem criar IAM)?

A) `CatalogSeed` depende das locations de `StorageAndQuery`; `GlueJob` depende do schema/locations e de `glue_role_arn` (var); `LakeFormationGov` depende das locations + ARNs das roles existentes; nenhum componente cria role

B) `GlueJob` pode criar/alterar tabelas (job dono do schema)

C) `LakeFormationGov` independe do storage (grants sem registrar as locations deste projeto)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — acoplamento por dependência de dados: catalog→locations, job→schema+glue_role_arn, LF→locations+ARNs existentes; ninguém cria role. B e C contrariam decisões fechadas (schema IaC-owned; LF precisa registrar as locations pra fazer sentido).

---

## Question 5
O `OutputContract` depende de quê?

A) Agrega nomes deste stack (4 buckets, job, workgroup, 3 databases). **Não** emite `glue_role_arn` / `analytics_role_arn` como output de recurso

B) Também reexporta os ARNs das roles “por conveniência” (quebra RF8)

C) Não é componente; cada arquivo `.tf` publica output solto, sem dono lógico

X) Other (please describe after [Answer]: tag below)

[Answer]: A — OutputContract agrega só os nomes deste stack (buckets, job, workgroup, databases). Não reexporta os ARNs das roles — isso é do Projeto 1; reexportar (B) quebraria RF8 e embaralharia a fronteira entre os repos.

---

## Question 6
Onde ficam US-4 (Não-consumidor), US-5 (Não-escritor / Athena) e US-7 (destroy isolado) neste design?

A) Fora dos componentes de runtime — preocupação de Build and Test / verificação; só mencionadas como dependência de qualidade

B) Componente lógico `PlatformVerification` (não vira resource AWS; descreve o contrato de teste)

C) Métodos `assertGrant` / `assertDestroyIsolation` anexados a `LakeFormationGov` e `OutputContract`

X) Other (please describe after [Answer]: tag below)

[Answer]: A — US-4/US-5/US-7 são Build and Test, não componentes. Idêntico ao Projeto 1 (Q6-A): simulate, query negada e "destroy não apaga roles" são verificações pós-apply, não recursos. Modelá-las como componente/método fingiria que o stack provisiona algo de teste.

---

## Question 7
Padrão de composição do root (arquivos por domínio já fechados — isto fecha o diagrama)?

A) Composição plana: root referencia os componentes da Q1 sem camada extra; `DataPlatform` é só o rótulo do apply

B) Fachada `DataPlatform` na frente dos componentes, mesmo sem submódulo Terraform

X) Other (please describe after [Answer]: tag below)

[Answer]: A — composição plana; DataPlatform é rótulo, não camada. Mesma costura de coerência do Projeto 1: o serviço lógico existe como vocabulário, mas não vira nó intermediário no diagrama.

---

## Checklist de execução (após respostas + aprovação do plano, se pedida)

- [x] Carregar requirements, stories e este plano
- [x] Gerar `aidlc-docs/inception/application-design/components.md`
- [x] Gerar `aidlc-docs/inception/application-design/component-methods.md` (interfaces, sem regras de schema/grants detalhadas)
- [x] Gerar `aidlc-docs/inception/application-design/services.md`
- [x] Gerar `aidlc-docs/inception/application-design/component-dependency.md` (matriz + mermaid + alternativa texto)
- [x] Gerar `aidlc-docs/inception/application-design/application-design.md` (consolidado)
- [x] Validar: US-1..US-7 cobertas; sem IAM; outputs sem role_arn; LF e job como componentes ou agrupamento da Q1
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras da geração

- Idioma: português
- Sem lista de `aws_s3_bucket` / `aws_glue_*` resources (isso é Construction)
- Nenhuma interface “cria role IAM”
- Extensões Security / Resiliency / PBT: N/A
