# Instruções de Build

## Pré-requisitos

- **Ferramenta de Build**: Terraform >= 1.7.5
- **Dependências**: provider `hashicorp/aws` ~> 5.0 (lockfile na raiz); AWS CLI v2 (job, Athena, destroy checks)
- **Variáveis de Ambiente**: credenciais AWS na default chain (`AWS_PROFILE` / `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`)
- **Requisitos de Sistema**: Windows (PowerShell), Linux ou macOS; ~200 MB para `.terraform/`; rede no primeiro `init`
- **Pré-condição de conta**: Projeto 1 já aplicado; caller do apply é Data Lake Admin

## Etapas de Build

### 1. Instalar Dependências

```powershell
terraform version   # >= 1.7.5
aws --version
```

### 2. Configurar Ambiente

```powershell
cd D:\projetos-ia-aws\ia-dlc-datamesh-platform-poc
Copy-Item example.tfvars terraform.tfvars
# Confirme ARNs/nomes do contrato (conta 082846230365)
```

### 3. Compilar Todas as Unidades

Unidade única `u1-data-platform` (root Terraform). **Sem** `-var-file=`:

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

`apply` é implantação, não compile:

```powershell
terraform apply
```

Atalho estático (já usado nesta sessão):

```powershell
.\tests\verify.ps1
```

### 4. Verificar Sucesso do Build

- **Saída Esperada**: `terraform validate` → `Success! The configuration is valid.`
- **Artefatos**: `.terraform/` (local), `.terraform.lock.hcl` (git), state local (não commitar)
- **Avisos Comuns**: provider baixa na primeira vez; `plan` precisa de credencial e roles do Projeto 1 existentes

## Solução de Problemas

### Build Falha com Erros de Dependência

- **Causa**: sem rede no `init`; Terraform < 1.7.5
- **Solução**: atualizar Terraform; repetir `terraform init`

### Build Falha com Erros de Compilação / validação

- **Causa**: `glue_role_arn` / `analytics_role_arn` vazios ou conta ≠ `082846230365`
- **Solução**: copiar `example.tfvars`; ARNs devem ser `arn:aws:iam::082846230365:role/...`

### Plan/apply falha em Lake Formation

- **Causa**: caller não é Data Lake Admin
- **Solução**: tornar o principal do apply admin no LF (console). Este stack **não** gerencia `aws_lakeformation_data_lake_settings`
