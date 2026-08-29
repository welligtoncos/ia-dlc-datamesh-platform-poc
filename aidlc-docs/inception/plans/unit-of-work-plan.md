# Unit of Work Plan — Plataforma Data Mesh (Projeto 2)

**Estágio**: INCEPTION — Geração de Unidades (Parte 1: Planejamento)
**Fontes**: design (`DataPlatform` = um apply), US-1 a US-7, execution-plan (rascunho U1 data-platform)

## Decisões resolvidas (respostas)

| Q | Decisão |
|---|---------|
| 1 | Uma unidade `u1-data-platform` (US-1 a US-7) |
| 2 | Não se aplica split de state — uma unidade, um `apply` |
| 3 | Um dono (P1), uma unidade |
| 4 | Um `apply` / um `destroy` para a malha inteira |
| 5 | Um bounded context: Plataforma de Dados |
| 6 | Arquivos `.tf` na raiz; script Glue em `scripts/`; `tests/` se houver |

**Unidade a gerar:** `u1-data-platform` = Serviço `DataPlatform`. Módulos lógicos internos: StorageAndQuery, CatalogSeed, GlueJob, LakeFormationGov, OutputContract. Bootstrap = suporte. Construction: um loop. Código na raiz do workspace. Sem IAM.

Preencha cada `[Answer]:`. A Parte 2 (gerar `unit-of-work.md`, dependências e story-map) só começa após as respostas **e** a aprovação explícita deste plano.

---

## Contexto já fechado

- Um root Terraform; arquivos por domínio (`s3.tf`, `catalog.tf`, `glue.tf`, `athena.tf`); sem `modules/`
- Cinco componentes lógicos num único serviço `DataPlatform`
- Sem IAM neste repo; ARNs do Projeto 1 entram como variáveis
- US-4 deny / US-5 / US-7 = Build and Test, não componentes
- POC pessoal (P1 opera o apply)
- Código da aplicação na raiz do workspace (nunca em `aidlc-docs/`)

**Terminologia:** Unidade de Trabalho = agrupamento de histórias para o loop de Construction. Serviço = `DataPlatform` (um apply). Módulos lógicos = os cinco componentes **dentro** da unidade, se a unidade for única.

---

## Question 1
Como agrupar as histórias em unidades de trabalho? (afinidade US-1..US-7 vs um apply só)

A) Uma unidade `u1-data-platform`: US-1 a US-7 no mesmo loop de Construction (alinhado ao `DataPlatform`)

B) Duas unidades sequenciais: `u1-storage-catalog` (US-1, US-2, parte de US-6/US-7) e `u2-job-lf-athena` (US-3, US-4, US-5, resto)

C) Cinco unidades espelhando componentes (Storage, Catalog, Job, LF, Outputs) — US-5/US-7 numa sexta de verificação

X) Other (please describe after [Answer]: tag below)

[Answer]: A — uma unidade u1-data-platform (US-1..US-7). Um apply, um serviço DataPlatform, um dono → uma unidade. Dividir criaria fronteiras que o grafo único não tem.

---

## Question 2
Se houver mais de uma unidade, como tratar o estado Terraform e as variáveis compartilhadas?

A) Não se aplica — uma unidade, um state, um `apply`

B) Duas unidades, **mesmo** state/root (só fatia o loop de design/código; o apply continua único)

C) Duas unidades com states separados (dois `apply`) — não recomendado: LF e job dependem das locations no mesmo grafo

X) Other (please describe after [Answer]: tag below)

[Answer]: A — um state, um apply (consequência do Q1).

---

## Question 3
Ownership das unidades (equipe)?

A) Uma pessoa (P1): uma unidade, um dono

B) Uma pessoa, mas loops de Construction separados por fatia (mesmo dono, duas unidades de trabalho)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — um dono (P1), uma unidade.

---

## Question 4
Implantação / ciclo de vida: storage, catalog, job e LF precisam de `apply` ou escala independentes nesta POC?

A) Não — um `apply` / um `destroy` para a malha inteira (US-7 único)

B) Sim — poder aplicar só buckets ou só o job (exigiria `-target` ou split de state; foge do contrato de um stack)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — um apply/destroy para a malha inteira. Aliás, aqui a razão é mais forte que no Projeto 1: LF e job dependem das locations no mesmo grafo, então split de state quebraria a ordem de dependência.

---

## Question 5
Bounded context de negócio?

A) Um contexto: Plataforma de Dados da malha (todas as histórias)

B) Dois contextos: persistência/catálogo vs compute/governança (job + LF + Athena)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — um bounded context (Plataforma de Dados). O B (persistência vs compute/governança) é tentador, mas — igual à Q5 do Projeto 1 — essa é uma divisão interna de responsabilidades, não de linguagem/modelo. Storage, catálogo, job e LF falam a mesma linguagem ubíqua da malha e vivem num apply só. Persistência vs compute são camadas, não contextos.

---

## Question 6
Onde colocar o código Terraform na raiz do workspace? (greenfield; o padrão genérico `src/`/`tests/`/`config/` não é idiomático para IaC)

A) Arquivos `.tf` na raiz do repositório (`versions.tf`, `variables.tf`, `s3.tf`, `catalog.tf`, `glue.tf`, `athena.tf`, `outputs.tf`, `.gitignore`) — script Glue em `scripts/` na raiz; testes de validação em `tests/` se existirem

B) Tudo sob `terraform/` (`terraform/s3.tf`, `terraform/scripts/`, etc.)

C) Seguir `src/` + `tests/` + `config/` mesmo sendo Terraform

X) Other (please describe after [Answer]: tag below)

[Answer]: A — .tf na raiz, script Glue em scripts/, tests/ se houver. Idiomático de root module e alinhado ao Projeto 1. terraform/ (B) só faria sentido com app+infra no mesmo repo; src/ (C) o próprio plano reconhece como não-idiomático.

---

## Checklist de execução (Parte 2 — após aprovação)

- [x] Carregar design, stories e este plano aprovado
- [x] Gerar `aidlc-docs/inception/application-design/unit-of-work.md` (unidades, responsabilidades, organização de código greenfield)
- [x] Gerar `aidlc-docs/inception/application-design/unit-of-work-dependency.md`
- [x] Gerar `aidlc-docs/inception/application-design/unit-of-work-story-map.md` (todas as US-1..US-7 atribuídas)
- [x] Validar limites: um vs N applies; sem IAM; US-5/US-7 na unidade que fará Build and Test
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras da geração

- Idioma: português
- Unidade única ⇒ Serviço DataPlatform; componentes = módulos lógicos internos
- Multi-unidade ⇒ declarar dependências de state/variáveis explicitamente
- Nenhuma unidade cria `aws_iam_role` / `aws_iam_policy`
- Extensões Security / Resiliency / PBT: N/A
