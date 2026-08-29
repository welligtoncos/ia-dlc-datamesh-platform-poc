# Execução de Testes Unitários

Não há suite pytest/JUnit. “Unitário” nesta POC = validação estática do root module + script versionado.

## Executar Testes Unitários

### 1. Executar Todos os Testes Unitários

```powershell
cd D:\projetos-ia-aws\ia-dlc-datamesh-platform-poc
.\tests\verify.ps1
```

Equivalente:

```powershell
terraform fmt -check -recursive
terraform validate
```

Revisão manual do job (sem runtime Glue):

- `scripts/mesh_job.py` não chama `saveAsTable`, `insertInto`, `MSCK REPAIR`, `create_partition` nem `delete_object`
- Escrita é `PutObject` em `transactions/dt={dt}/data.parquet`

### 2. Revisar Resultados dos Testes

- **Esperado**: `fmt -check` exit 0; `validate` → Success; 0 falhas
- **Cobertura de Testes**: N/A (PBT desabilitado)
- **Localização do Relatório**: stdout do `verify.ps1`

Nesta sessão: `verify.ps1` passou (`fmt` + `validate`).

### 3. Corrigir Testes com Falha

1. Se `fmt -check` falhar: `terraform fmt -recursive` e repetir
2. Se `validate` falhar: ler o erro HCL; não há variáveis obrigatórias além das do `terraform.tfvars` no `plan`
3. Reexecutar `.\tests\verify.ps1`
