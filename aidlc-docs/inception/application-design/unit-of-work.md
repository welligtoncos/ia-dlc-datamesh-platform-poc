# Unit of Work — Plataforma Data Mesh (Projeto 2)

## Visão

Uma unidade de trabalho (monólito IaC / serviço único). O loop de Construction executa uma vez.

| Campo | Valor |
|-------|--------|
| ID | `u1-data-platform` |
| Tipo | Serviço implantável único (`DataPlatform`) |
| Contexto | Plataforma de Dados da malha (POC) |
| Dono | P1 Engenheiro de dados |
| Apply | Um state local, um `apply`, um `destroy` |
| Histórias | US-1, US-2, US-3, US-4, US-5, US-6, US-7 |
| IAM | **Não cria** roles/policies; consome `glue_role_arn` e `analytics_role_arn` |

**Não é** `u1-identity-iam`. Essa unidade pertence ao Projeto 1 (`ia-dlc-infra-role-datamesh-poc`) e não é gerada neste repositório.

## Responsabilidades

- Provisionar `StorageAndQuery`, `CatalogSeed`, `GlueJob`, `LakeFormationGov` e `OutputContract` no mesmo apply
- Publicar outputs de **nomes** deste stack (buckets, job, workgroup, databases) — sem reexportar role ARNs
- Consumir ARNs do Projeto 1 já provisionado (conta `082846230365`)
- Permitir validação US-4 (Não-consumidor), US-5 (Não-escritor / Athena) e US-7 (destroy isolado) no Build and Test desta unidade
- Destruir só os recursos desta unidade (roles do Projeto 1 permanecem)

## Módulos lógicos (dentro da unidade, não unidades)

| Módulo | Papel |
|--------|--------|
| StorageAndQuery | 4 buckets + workgroup Athena |
| CatalogSeed | Databases/tabelas IaC + seed CSV no `sor` |
| GlueJob | Script em `sor/scripts/` + job com `glue_role_arn` |
| LakeFormationGov | Register locations + grants nas roles existentes |
| OutputContract | Outputs de nomes deste stack |
| Bootstrap | Suporte: versions, provider, variables, tags, backend local |

## Organização de código (greenfield IaC)

O padrão genérico `src/` / `tests/` / `config/` **não** se aplica. Código na **raiz do workspace**:

```
<workspace-root>/
  versions.tf
  provider.tf
  variables.tf
  s3.tf
  catalog.tf
  glue.tf
  athena.tf
  outputs.tf
  example.tfvars
  .gitignore
  scripts/                  # Glue job .py (publicado em sor/scripts/)
  tests/                    # opcional: validate / checks
  aidlc-docs/               # documentacao AI-DLC somente
```

Lake Formation no **mesmo** root (seção em `catalog.tf` ou arquivo de domínio no Construction — não é outra unidade). Sem `modules/`. Sem `aws_iam_role` / `aws_iam_policy`. Sem pasta `terraform/` ou `src/`.

## Construction desta unidade

Ordem no execution-plan: Functional Design → NFR Requirements → NFR Design → Infrastructure Design → Code Generation → Build and Test.

## Conformidade com extensões

| Extensão | Status |
|----------|--------|
| Security Baseline | N/A |
| Resiliency Baseline | N/A |
| Property-Based Testing | N/A |
