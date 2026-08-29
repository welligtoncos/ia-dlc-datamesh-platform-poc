# Services — Plataforma Data Mesh (Projeto 2)

## DataPlatform

| Campo | Valor |
|-------|--------|
| Tipo | Serviço lógico (Q3-A) |
| Implantação | Um único `terraform apply` no root module |
| Camada extra? | Não (Q7-A). É o **rótulo** do apply coeso, não uma fachada na frente dos componentes |

### Responsabilidades

- Orquestrar em um apply: bootstrap + `StorageAndQuery` + `CatalogSeed` + `GlueJob` + `LakeFormationGov` + `OutputContract`
- Expor o ciclo `plan` / `apply` / `output` / `destroy`
- Injetar variáveis compartilhadas (naming, região, ARNs **existentes**) — **sem** criar IAM
- Não criar roles/policies; não reexportar ARNs de role; não criar crawler

### Orquestração

```
DataPlatform.apply
    |
    +-- bootstrap (suporte): provider, versions, vars, tags, backend local
    +-- StorageAndQuery.configure(...)     --> locations, workgroup
    +-- CatalogSeed.configure(locations)   --> databases, tables, seed
    +-- GlueJob.configure(glue_role_arn, script, tables)
    +-- LakeFormationGov.configure(locations, role ARNs)
    +-- OutputContract.bind(nomes deste stack)
```

Ordem lógica no mesmo grafo (Q4-A): storage primeiro (locations); catalog e LF leem locations; job lê catalog+storage; contrato lê nomes. Nenhuma aresta cria role.

Runtime (start job / StartQueryExecution) **não** é serviço deste stack (Q3-C rejeitado).

### Interações externas

| Quem | Como |
|------|------|
| P1 Engenheiro | Opera o serviço (`apply` / `output` / `destroy`); dispara o job após o apply |
| Projeto 1 | Fornece `glue_role_arn` e `analytics_role_arn` (entrada, não output) |
| Glue Job, P2, Não-consumidor, Não-escritor | Não chamam o serviço; usam recursos já provisionados (aceite / Build and Test) |

### Serviços que não existem

- Serviço Provisioning vs Runtime separados (rejeitado Q3-C)
- Serviço de verificação (rejeitado Q6-B)
- Serviço de identidade / IAM (Projeto 1)
