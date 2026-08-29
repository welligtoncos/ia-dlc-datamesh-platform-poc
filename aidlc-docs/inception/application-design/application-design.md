# Application Design — Plataforma Data Mesh (Projeto 2)

Consolidado do design de aplicação (IaC). Detalhe de schema/pipeline/grants → Design Funcional. Mapeamento AWS → Design de Infraestrutura.

## Decisões

| Tema | Decisão |
|------|---------|
| Componentes | `StorageAndQuery`, `CatalogSeed`, `GlueJob`, `LakeFormationGov`, `OutputContract` |
| Bootstrap | Suporte do root, não componente |
| Serviço | `DataPlatform` = um `apply` coeso; rótulo, não fachada |
| Composição | Plana no root (`s3.tf`, `catalog.tf`, `glue.tf`, `athena.tf` + LF no domínio que o Construction escolher sem módulo) |
| Acoplamento | Catalog/Job/LF leem locations; Job e LF consomem ARNs existentes; ninguém cria role |
| Outputs | Nomes deste stack apenas; sem `glue_role_arn` / `analytics_role_arn` |
| US-4 deny / US-5 / US-7 | Build and Test, não componente |
| Interfaces | Ciclo Terraform + configure/saídas por componente |

## Componentes

Ver `components.md`. Cinco blocos; sem IAM; bootstrap fora.

## Interfaces

Ver `component-methods.md`. `DataPlatform`: `plan` / `apply` / `output` / `destroy`. Componentes: `configure(...)` → nomes/locations/`job_name`. Contrato: `bind(...)` → outputs da malha.

## Serviço

Ver `services.md`. Orquestração em um apply; runtime job/Athena não é serviço.

## Dependências

Ver `component-dependency.md`. Storage alimenta catalog, job e LF. Contrato lê nomes. Projeto 1 entra só como variável.

## Rastreio histórias

| História | Onde no design |
|----------|----------------|
| US-1 | StorageAndQuery |
| US-2 | CatalogSeed |
| US-3 | GlueJob |
| US-4 | LakeFormationGov (positivo); Não-consumidor → Build and Test |
| US-5 | Fora — Build and Test (jornada Athena + Não-escritor) |
| US-6 | OutputContract |
| US-7 | `DataPlatform.destroy` + Build and Test (roles vivas) |

## Conformidade com extensões

| Extensão | Status | Justificativa |
|----------|--------|---------------|
| Security Baseline | N/A | Desabilitada |
| Resiliency Baseline | N/A | Desabilitada |
| Property-Based Testing | N/A | Desabilitada |
