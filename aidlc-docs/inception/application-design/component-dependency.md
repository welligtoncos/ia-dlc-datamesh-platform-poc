# Component Dependency — Plataforma Data Mesh (Projeto 2)

## Matriz

| De \\ Para | StorageAndQuery | CatalogSeed | GlueJob | LakeFormationGov | OutputContract |
|------------|-----------------|-------------|---------|------------------|----------------|
| StorageAndQuery | — | fornece locations | fornece locations (`sor/scripts`, camadas) | fornece locations | fornece nomes buckets + workgroup |
| CatalogSeed | lê locations | — | fornece table_refs | — | fornece database_names |
| GlueJob | lê locations | lê table_refs | — | — | fornece job_name |
| LakeFormationGov | lê locations | — | — | — | — (LF não entra no output de nomes) |
| OutputContract | lê nomes | lê DBs | lê job | nenhuma | — |
| Bootstrap (suporte) | vars + ARNs | vars | `glue_role_arn` | ambos ARNs | — |

**Acoplamento:** só dados/configuração (locations, nomes, ARNs **consumidos**). **Zero** criação de IAM (Q4-A).

**Padrão de comunicação:** composição declarativa no root (mesmo estado Terraform). Sem chamadas runtime entre componentes. `DataPlatform` não é nó intermediário (Q7-A).

## Diagrama (Mermaid)

```mermaid
flowchart TD
    subgraph Platform["DataPlatform root apply"]
        Boot["Bootstrap suporte"]
        Store["StorageAndQuery"]
        Catalog["CatalogSeed"]
        Job["GlueJob"]
        LF["LakeFormationGov"]
        Contract["OutputContract"]
        Boot -->|vars naming| Store
        Boot -->|glue_role_arn| Job
        Boot -->|role ARNs| LF
        Store -->|locations| Catalog
        Store -->|locations| Job
        Store -->|locations| LF
        Catalog -->|table_refs| Job
        Store -->|bucket and workgroup names| Contract
        Catalog -->|database_names| Contract
        Job -->|job_name| Contract
    end
    P1["P1 Engenheiro"] -->|plan apply output destroy| Platform
    P1proj["Projeto 1"] -->|glue_role_arn analytics_role_arn| Boot
    Contract -->|names only no role ARNs| Operator["P1 opera a POC"]
    GlueActor["Glue Job ator"] -.->|assume apos apply| Job
    Analyst["P2 Analista"] -.->|Athena apos apply| Store
```

## Alternativa em texto

```
P1 Engenheiro --plan/apply/output/destroy--> DataPlatform (rotulo do root)
Projeto 1 --glue_role_arn, analytics_role_arn--> Bootstrap (entrada)

DataPlatform contem:
  - Bootstrap (suporte): vars, provider, tags, ARNs consumidos
  - StorageAndQuery     --> locations, workgroup
  - CatalogSeed         <-- locations; --> databases, seed
  - GlueJob             <-- locations, table_refs, glue_role_arn
  - LakeFormationGov    <-- locations, role ARNs existentes
  - OutputContract      <-- nomes deste stack (sem role ARNs)

Apos apply: Glue Job assume glue_role_arn; P2 consulta o workgroup.
US-4 Nao-consumidor, US-5 Nao-escritor, US-7 destroy isolado:
  Build and Test, fora deste grafo.
```

## Fluxo de dados (resumo)

1. Variáveis e ARNs do Projeto 1 entram no root (bootstrap).
2. Storage materializa buckets e workgroup.
3. Catalog declara schema/seed nas locations; Job publica script e define o job; LF registra e concede.
4. O contrato agrega **somente** nomes deste stack.
5. Runtime (job run / Athena) e verificações negativas ficam fora do apply.
