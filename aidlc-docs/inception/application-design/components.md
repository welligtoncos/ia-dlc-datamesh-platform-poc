# Components — Plataforma Data Mesh (Projeto 2)

Limites aprovados (Q1-A): **cinco componentes**. Bootstrap (versions, provider, variáveis, tags, backend local) é **suporte do root**, não componente. **Nenhum componente cria IAM.**

---

## StorageAndQuery

| Campo | Valor |
|-------|--------|
| Propósito | Armazenamento das camadas e workgroup Athena da POC |
| Responsabilidades | Quatro buckets (`sor`, `sot`, `spec`, `athena-results`) com nomes do contrato; workgroup com output enforce no bucket de results; SSE-S3, BPA, versioning, tags |
| Fora | Criar IAM; catálogo Glue; job; grants LF |
| Interface | Entrada: prefixo, environment, nomes dos buckets e do workgroup. Saída: nomes/locations dos 4 buckets, nome do workgroup |
| Histórias | US-1 |

---

## CatalogSeed

| Campo | Valor |
|-------|--------|
| Propósito | Catálogo IaC-owned e seed na origem |
| Responsabilidades | Três databases (prefix+env+camada); tabelas de transações com schema no código; location em cada bucket; seed CSV no `sor` no apply |
| Fora | Crawler; job dono do schema; criar buckets |
| Interface | Entrada: locations de `StorageAndQuery`, prefixo, environment. Saída: nomes dos 3 databases e das tabelas |
| Histórias | US-2 |

---

## GlueJob

| Campo | Valor |
|-------|--------|
| Propósito | Compute da malha: materializar `sot` e `spec` a partir do `sor` |
| Responsabilidades | Publicar o script em `sor/scripts/`; job que **usa** `glue_role_arn` (variável); fluxo CSV → Parquet → recorte; sem crawler; sem alterar schema |
| Fora | Criar a execution role; DROP/delete de objetos; criar databases/tabelas |
| Interface | Entrada: `glue_role_arn`, path do script, locations/schema de `CatalogSeed`/`StorageAndQuery`. Saída: `job_name` |
| Histórias | US-3 (persona-dona P1; Glue Job só em aceite) |

---

## LakeFormationGov

| Campo | Valor |
|-------|--------|
| Propósito | Governança mínima: registrar locations e conceder às roles **já existentes** |
| Responsabilidades | Register das locations das camadas + results; grants Glue (execução) e Analytics (leitura); sem criar IAM |
| Fora | IAM roles/policies; LF-tags / hybrid completo; verificação Não-consumidor (Build and Test) |
| Interface | Entrada: locations de `StorageAndQuery`; `glue_role_arn` e `analytics_role_arn` (vars). Saída: locations registradas + grants aplicados (estado LF) |
| Histórias | US-4 (caminho positivo no componente; deny sem grant = Build and Test) |

---

## OutputContract

| Campo | Valor |
|-------|--------|
| Propósito | Inventário estável **deste** stack |
| Responsabilidades | Expor nomes dos 4 buckets, job, workgroup e 3 databases |
| Fora | Reexportar `glue_role_arn` / `analytics_role_arn`; criar recursos |
| Interface | Entrada: nomes produzidos pelos outros quatro componentes. Saída: outputs Terraform da malha |
| Histórias | US-6 |

---

## Não-componentes (explícito)

| Item | Tratamento |
|------|------------|
| Terraform bootstrap | Suporte do serviço `DataPlatform` |
| PlatformVerification | Não existe; US-4 (Não-consumidor), US-5, US-7 são Build and Test (Q6-A) |
| IAM roles/policies | Fora; consumidas como variáveis |
| Glue Job, Projeto 1, Não-consumidor, Não-escritor | Atores de aceite, não componentes |
