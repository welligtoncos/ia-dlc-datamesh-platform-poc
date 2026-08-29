# Business Logic Model — u1-data-platform

Unidade: Plataforma de Dados. Sem UI. Persistência = objetos das camadas + catálogo IaC.

## Fluxo principal — provisionar

```
P1 informa prefix, env, nomes, glue_role_arn, analytics_role_arn
    |
    v
Validar ARNs (role IAM, account 082846230365)
    |
    | falha -> nao provisiona
    v
Materializar StorageAndQuery (4 buckets + workgroup)
Materializar CatalogSeed (3 DBs, transactions + particoes dt, seed CSV)
Materializar GlueJob (script em sor/scripts, role = ARN existente)
Materializar LakeFormationGov (locations + grants DB/tabela)
Materializar OutputContract (nomes deste stack)
```

## Fluxo — MeshJob (ator de aceite)

```
P1 dispara o job
Job assume glue_role_arn
    |
    v
Ler CSV em sor.transactions
    |
    | vazio ou schema divergente -> FALHA
    v
Escrever Parquet completo em sot.transactions (dt existentes)
Recortar status = CONFIRMED -> spec.transactions
    |
    | spec vazio (zero CONFIRMED) -> SUCESSO
    | erro ao escrever sot/spec -> FALHA
    v
Nao altera schema; nao cria particao; nao apaga objetos
```

## Fluxo — consulta e governança

```
P2 assume analytics_role_arn -> query no workgroup -> le transactions nas 3 camadas
Resultados so no bucket de results
Escrita nas camadas -> negada (Nao-escritor)

Nao-consumidor (sem grant LF) -> GetDataAccess / leitura negada
```

## Fluxo — teardown

```
P1 destroi DataPlatform
    -> some buckets, catalogo, job, workgroup, grants/registros LF deste estado
    -> roles do Projeto 1 permanecem
```

## Transformações

| Entrada | Saída |
|---------|--------|
| CSV `sor` (todas as linhas válidas) | Parquet `sot` (mesmo grain) |
| Parquet `sot` | Parquet `spec` (`status = CONFIRMED` apenas) |
| ARN inválido ou conta ≠ `082846230365` | Falha de provisionamento |

## Diagrama (Mermaid)

```mermaid
flowchart TD
    Seed["Seed CSV sor"]
    Job["MeshJob"]
    Sot["sot transactions Parquet"]
    Spec["spec transactions CONFIRMED"]
    Analyst["P2 Athena"]
    Seed --> Job
    Job --> Sot
    Sot --> Spec
    Sot --> Analyst
    Spec --> Analyst
    Seed --> Analyst
```

## Alternativa em texto

```
seed CSV (sor/transactions/dt=...)
    |
    v
MeshJob
    +--> sot/transactions/dt=...  (todas as linhas, Parquet)
    +--> spec/transactions/dt=... (so CONFIRMED, Parquet)

P2 le as tres tabelas no workgroup da POC.
```

## Persistência

- Estado de provisionamento: state local Terraform (fora do git).
- Dados de negócio: objetos `sor`/`sot`/`spec` + metadados do catálogo.
- Identidades: **não** persistidas neste agregado (Projeto 1).
