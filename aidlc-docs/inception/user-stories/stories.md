# Histórias de Usuário — Plataforma Data Mesh (Projeto 2)

**Decomposição:** híbrida (capability + persona). **Granularidade:** 7 histórias. **Idioma:** português.

Critérios: Gherkin para jornadas do job e do analista; checklist para provisionamento Terraform. Sem detalhe de resources HCL.

INVEST: Independent (podem ser negociadas em ordem), Negotiable, Valuable, Estimable, Small, Testable.

Nenhuma história pede criação de IAM role/policy neste repositório.

**Premissa de conta:** o contrato e o `terraform.tfvars` local do Projeto 1 usam a conta `082846230365` (não `773683090477`). Os ARNs que a P2 assume e que o job referencia devem ser dessa mesma conta.

---

## US-1 — Buckets das camadas e workgroup Athena

**Persona-dona:** P1 Engenheiro de dados  
**Ator de aceite (não-persona):** —  
**Valor:** A malha tem armazenamento e um workgroup cujo output não vaza para outro bucket.  
**Rastreio:** RF1, RF2, RNF5, RNF8, RNF10, O3

**História**  
Como engenheiro de dados, quero os quatro buckets da POC e o workgroup Athena com os nomes do contrato, para a identidade do Projeto 1 casar com a plataforma sem eu recriar IAM.

### Aceite — provisionamento (checklist)

- [ ] Após `terraform apply`, existem buckets `sor`, `sot`, `spec` e `athena-results` com os nomes do contrato (defaults `datamesh-poc-dev-*`)
- [ ] Cada bucket tem Block Public Access completo, versioning e criptografia SSE-S3
- [ ] Existe o workgroup `datamesh-poc-dev` (parametrizado) com output no bucket de results
- [ ] O workgroup impede o cliente de apontar outro local de resultados
- [ ] Tags mínimas `Project`, `Environment`, `ManagedBy=terraform`
- [ ] Nenhum IAM role/policy é criado para entregar estes recursos

---

## US-2 — Catálogo IaC e seed no `sor`

**Persona-dona:** P1 Engenheiro de dados  
**Ator de aceite (não-persona):** —  
**Valor:** Schema versionado e um CSV de exemplo no `sor` sem depender de crawler ou do job.  
**Rastreio:** RF3, RF4

**História**  
Como engenheiro de dados, quero databases e tabelas de transações criados pelo Terraform, mais um seed CSV no `sor`, para o catálogo ser dono do schema e a POC já ter dado na origem.

### Aceite — provisionamento (checklist)

- [ ] Existem três databases derivados de `project_prefix` + `environment` + camada (`…-sor`, `…-sot`, `…-spec`)
- [ ] Cada database tem a tabela de exemplo (transações) com schema fixo no código e location no bucket da camada
- [ ] Partições, se houver, estão declaradas no Terraform — não há crawler
- [ ] No apply, um CSV pequeno de transações é publicado no prefixo de dados do `sor`, alinhado à location da tabela
- [ ] O Glue Job não cria nem altera databases, tabelas ou colunas

---

## US-3 — Glue Job materializa `sot` e `spec`

**Persona-dona:** P1 Engenheiro de dados (cria e dispara o job)  
**Ator de aceite (não-persona):** Glue Job — assume `glue_role_arn`; **não** é persona  
**Valor:** A malha deixa de ser só storage: o fluxo CSV → Parquet → recorte prova `sor` → `sot` → `spec`.  
**Rastreio:** RF5, O2

**História**  
Como engenheiro de dados, quero um Glue Job de POC que usa a execution role já existente, para materializar `sot` e `spec` a partir do seed no `sor` sem o job ser dono do schema.

### Aceite — provisionamento (checklist)

- [ ] Existe um Glue Job cujo `role` é `glue_role_arn` (variável; role **não** é criada aqui)
- [ ] O script está versionado no repositório e publicado em `s3://{sor_bucket}/scripts/`
- [ ] Não existe crawler neste projeto
- [ ] O job não tem permissão de desenho para apagar objetos das camadas (contrato do Projeto 1)

### Aceite — uso (Gherkin)

O sujeito dos cenários abaixo é o **Glue Job**. A persona-dona continua sendo o engenheiro.

```
Dado o seed CSV no sor e o catálogo IaC
Quando o Glue Job assume glue_role_arn e é executado
Então o assume é permitido
E o job lê o CSV em sor
E o job grava Parquet em sot
E o job grava o recorte ou agregação simples em spec
E o job não cria nem altera databases, tabelas ou colunas
E o job não apaga objetos das camadas

Dado o mesmo job
Quando se tenta apontar uma role criada neste repositório
Então isso não ocorre — só existe referência a glue_role_arn do Projeto 1
```

---

## US-4 — Lake Formation mínimo

**Persona-dona:** P1 Engenheiro de dados  
**Ator de aceite (não-persona):** Glue Job (grant de execução); P2 via role Analytics (grant de leitura); **Não-consumidor** (sem grant LF — controle negativo)  
**Valor:** `GetDataAccess` das roles do Projeto 1 deixa de ser ocioso; a POC prova governança mínima no **nível LF** (allow com grant e deny sem grant).  
**Rastreio:** RF6

**Fronteira com a US-5:** esta história prova governança **no Lake Formation** (register + grant + negação sem grant). A US-5 prova a **jornada Athena** da P2 e o **Não-escritor** (role Analytics *com* grant de leitura, escrita nas camadas negada). Os dois controles negativos não se substituem.

**História**  
Como engenheiro de dados, quero registrar as locations da malha no Lake Formation e conceder permissões às roles já existentes, para Glue e Analytics acessarem dados com governança sem eu criar IAM neste repo.

### Aceite — provisionamento (checklist)

- [ ] As locations S3 das camadas e do bucket de results estão registradas no Lake Formation
- [ ] A role Glue recebe `DATA_LOCATION_ACCESS` nas camadas e permissões de catálogo compatíveis com execução (sem DROP de schema)
- [ ] A role Analytics recebe `DATA_LOCATION_ACCESS` nas camadas e no results, mais SELECT/DESCRIBE; sem INSERT/DELETE nas camadas
- [ ] Nenhum IAM role/policy é criado para esses grants
- [ ] O principal do apply é Data Lake Admin (ou equivalente), o que permite registrar locations e gravar o seed
- [ ] Existe um controle Não-consumidor **sem** grant LF sobre as locations/tabelas da POC

### Aceite — uso (Gherkin)

```
Dado as locations registradas e os grants aplicados
Quando o Glue Job pede data access nas camadas
Então o acesso é permitido para leitura/escrita de dados (sem dropar schema)

Dado os mesmos grants
Quando a role Analytics pede data access para leitura
Então a leitura é permitida
E a escrita nas camadas sor, sot e spec é negada

Dado o Não-consumidor (identidade da mesma conta sem grant LF nas locations/tabelas da POC)
Quando o Não-consumidor pede GetDataAccess ou leitura de catálogo/dados das camadas
Então a ação é negada
```

---

## US-5 — Consulta Athena pelo analista

**Persona-dona:** P2 Analista / BI  
**Ator de aceite (não-persona):** Não-escritor (role Analytics *com* grant de leitura tenta escrever nas camadas); Projeto 1 (role já existente)  
**Valor:** Consumir a malha sem editar IaC e sem alterar as camadas.  
**Rastreio:** RF7, O3

**Fronteira com a US-4:** negação **sem grant LF** é da US-4 (Não-consumidor). Aqui o sujeito negativo é o **Não-escritor**: a P2/Analytics já tem grant de leitura; o que se prova é escrita nas camadas e query fora do workgroup.

**História**  
Como analista/BI, quero assumir a role Analytics já criada e consultar as camadas no workgroup da POC, para ler `sor`/`sot`/`spec` e gravar resultados só no bucket de results.

### Aceite — uso (Gherkin)

```
Dado que a P2 pode assumir analytics_role_arn (trust do Projeto 1)
E o job já materializou sot e spec
Quando a P2 inicia uma query no workgroup da POC
Então StartQueryExecution e o acompanhamento são permitidos
E a P2 lê dados de sor, sot e spec
E os resultados caem somente no bucket athena-results
E a P2 não escreve objetos nas camadas sor, sot e spec

Dado a mesma role Analytics
Quando a P2 tenta StartQueryExecution em outro workgroup
Então a ação é negada

Dado o controle Não-escritor (escrita nas camadas com a role Analytics)
Quando se tenta Put/Delete em sor, sot ou spec
Então a ação é negada
```

Esta história assume US-1, US-3 e US-4 aplicadas; permanece testável após apply + run do job.

---

## US-6 — Outputs da plataforma (sem reexportar roles)

**Persona-dona:** P1 Engenheiro de dados  
**Ator de aceite (não-persona):** —  
**Valor:** Inventário estável da malha sem fingir que as roles são deste stack.  
**Rastreio:** RF8, RNF4, RNF5, RNF9

**História**  
Como engenheiro de dados, quero outputs com buckets, job, workgroup e databases, para operar a POC sem publicar `glue_role_arn` / `analytics_role_arn` como se este projeto os tivesse criado.

### Aceite — provisionamento (checklist)

- [ ] Outputs incluem os nomes dos 4 buckets, o nome do Glue Job, o workgroup e os 3 databases
- [ ] Não há output que apresente `glue_role_arn` ou `analytics_role_arn` como recurso criado aqui
- [ ] Variáveis de entrada incluem `glue_role_arn` e `analytics_role_arn`; `example.tfvars` documenta os ARNs do contrato
- [ ] `terraform.tfvars` real e state local não entram no git
- [ ] `terraform plan` / `apply` no PowerShell funcionam sem `-var-file=` (`terraform.tfvars` automático)
- [ ] Nomes derivam de `project_prefix` + `environment`; defaults iguais ao contrato

---

## US-7 — Destroy isolado do IAM do Projeto 1

**Persona-dona:** P1 Engenheiro de dados  
**Ator de aceite (não-persona):** Projeto 1 (roles devem permanecer)  
**Valor:** A plataforma pode ser apagada e recriada sem destruir a identidade.  
**Rastreio:** RF9, RNF3, RNF6, O4

**História**  
Como engenheiro de dados, quero destruir só os recursos deste repositório, para o destroy da malha não apagar as roles do Projeto 1 e o destroy do Projeto 1 não depender de apagar buckets.

### Aceite — provisionamento (checklist)

- [ ] Este repositório não declara IAM role nem IAM policy
- [ ] `terraform destroy` deste estado remove buckets (e versões, conforme o design de empty), job, catálogo, workgroup e grants/registros LF criados aqui
- [ ] Após o destroy, `datamesh-poc-dev-glue-role` e `datamesh-poc-dev-analytics-role` **ainda existem**
- [ ] Nenhum recurso órfão **deste** projeto permanece (exceto limitações conhecidas de objetos versionados, documentadas no design)
- [ ] Este destroy **não** é o destroy do Projeto 1; buckets não são responsabilidade daquele estado

---

## Cobertura requisitos → histórias

| Requisito | História |
|-----------|----------|
| RF1, RF2 | US-1 |
| RF3, RF4 | US-2 |
| RF5, O2 | US-3 |
| RF6 | US-4 (allow com grant + deny sem grant / Não-consumidor) |
| RF7, O3 | US-5 (jornada Athena + Não-escritor; enforce de results em US-1) |
| RF8 | US-6 |
| RF9, RNF3, O4 | US-7 |
| RNF5, RNF8, RNF10 | US-1, US-6 |
| RNF4, RNF9 | US-6 |
| RNF6 | US-7 |

## Conformidade INVEST (resumo)

| ID | I | N | V | E | S | T |
|----|---|---|---|---|---|---|
| US-1 | x | x | x | x | x | x |
| US-2 | x | x | x | x | x | x |
| US-3 | x | x | x | x | x | x |
| US-4 | x | x | x | x | x | x |
| US-5 | x | x | x | x | x | x |
| US-6 | x | x | x | x | x | x |
| US-7 | x | x | x | x | x | x |

US-5 assume US-1/US-3/US-4; US-3 assume US-2. Cada uma permanece testável após o apply correspondente.

## Conformidade com extensões

| Extensão | Status | Justificativa |
|----------|--------|---------------|
| Security Baseline | N/A | Desabilitada; governança via US-4, US-5, US-7 |
| Resiliency Baseline | N/A | Desabilitada |
| Property-Based Testing | N/A | Desabilitada |
