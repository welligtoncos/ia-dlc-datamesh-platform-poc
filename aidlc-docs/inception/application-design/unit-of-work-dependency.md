# Unit of Work Dependency — Plataforma Data Mesh (Projeto 2)

## Matriz entre unidades

Uma unidade apenas. Sem dependência de outra unidade **neste** repositório.

| Unidade | Depende de | Bloqueia |
|---------|------------|----------|
| `u1-data-platform` | Projeto 1 (externo; roles já aplicadas) | — (último projeto da sequência) |

## Dependências internas (módulos lógicos)

Mesmo grafo do design da aplicação; **não** são unidades de Construction.

| De | Para | Tipo |
|----|------|------|
| CatalogSeed | StorageAndQuery | lê locations |
| GlueJob | StorageAndQuery | lê locations / `sor/scripts/` |
| GlueJob | CatalogSeed | lê table_refs (não altera schema) |
| LakeFormationGov | StorageAndQuery | lê locations |
| LakeFormationGov | Bootstrap | consome `glue_role_arn`, `analytics_role_arn` |
| GlueJob | Bootstrap | consome `glue_role_arn` |
| OutputContract | StorageAndQuery, CatalogSeed, GlueJob | lê nomes |
| Todos | Bootstrap | variáveis compartilhadas |

## Integração

- **Runtime entre unidades deste repo:** não há.
- **State:** um arquivo local (fora do git).
- **Contrato externo de entrada:** Projeto 1 → variáveis `glue_role_arn`, `analytics_role_arn`.
- **Contrato externo de saída:** nomes da malha (não ARNs de role).
- **US-4 / US-5 / US-7:** verificação na própria unidade (Build and Test), não unidade separada.

## Diagrama (Mermaid)

```mermaid
flowchart LR
    P1["Projeto 1 externo"]
    U1["u1-data-platform"]
    P1 -->|glue_role_arn analytics_role_arn| U1
```

## Alternativa em texto

```
Projeto 1 (externo, ja provisionado, nao e unidade deste repo)
    |
    | glue_role_arn, analytics_role_arn
    v
u1-data-platform (unica unidade deste repo)
    |
    | outputs: buckets, job, workgroup, databases
    v
P1 opera a POC / P2 consulta Athena
```
