# Unit of Work Story Map — Plataforma Data Mesh (Projeto 2)

Todas as histórias atribuídas. Nenhuma história órfã. Unidade = **`u1-data-platform`** (não `u1-identity-iam`).

## Mapa unidade → histórias

| Unidade | Histórias | Notas |
|---------|-----------|--------|
| `u1-data-platform` | US-1, US-2, US-3, US-4, US-5, US-6, US-7 | Loop único de Construction |

## Mapa história → unidade / módulo lógico

| História | Unidade | Módulo lógico / operação | Persona-dona |
|----------|---------|--------------------------|--------------|
| US-1 Buckets + workgroup | `u1-data-platform` | StorageAndQuery | P1 |
| US-2 Catálogo + seed | `u1-data-platform` | CatalogSeed | P1 |
| US-3 Glue Job sot/spec | `u1-data-platform` | GlueJob | P1 |
| US-4 Lake Formation (positivo) | `u1-data-platform` | LakeFormationGov | P1 |
| US-4 Não-consumidor (deny LF) | `u1-data-platform` | Build and Test da unidade | P1 |
| US-5 Consulta Athena + Não-escritor | `u1-data-platform` | Build and Test da unidade | P2 |
| US-6 Outputs (sem role ARNs) | `u1-data-platform` | OutputContract | P1 |
| US-7 Destroy isolado | `u1-data-platform` | `DataPlatform.destroy` + Build and Test | P1 |

## Cobertura

| ID | Atribuída | Unidade |
|----|-----------|---------|
| US-1 | sim | u1-data-platform |
| US-2 | sim | u1-data-platform |
| US-3 | sim | u1-data-platform |
| US-4 | sim | u1-data-platform |
| US-5 | sim | u1-data-platform |
| US-6 | sim | u1-data-platform |
| US-7 | sim | u1-data-platform |

Atores de aceite (Glue Job, Projeto 1, Não-consumidor, Não-escritor) não geram unidades.
