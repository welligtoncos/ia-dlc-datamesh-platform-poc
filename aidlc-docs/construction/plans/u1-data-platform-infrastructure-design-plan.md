# Infrastructure Design Plan — u1-data-platform

**Estágio**: CONSTRUCTION — Design de Infraestrutura (planejamento)
**Unidade**: `u1-data-platform` (não `u1-identity-iam`)
**Mapear para AWS real.** Sem criar IAM role/policy. Consumir ARNs do Projeto 1.

Preencha cada `[Answer]:`. Artefatos em `infrastructure-design/` só após as respostas.

---

## Question 1
Ambiente de implantação?

A) AWS comercial, uma conta (`082846230365`), região via `aws_region` (default `sa-east-1`), credenciais da default chain do provider (`AWS_PROFILE` / env)

B) Igual a A, mas variável Terraform `aws_profile` obrigatória

X) Other (please describe after [Answer]: tag below)

[Answer]: 	A	Default credential chain (sem aws_profile obrigatório)

---

## Question 2
Compute nesta unidade?

A) Só o Glue Job (4.0, Spark Python, 2 × G.1X) assumindo `glue_role_arn`; sem EC2, Lambda, ECS, instance profile

B) Glue Job + Glue Python Shell extra (fora do FD)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	Só o Glue Job (2×G.1X), sem outros computes

---

## Question 3
Armazenamento / catálogo criado por esta unidade?

A) 4 buckets S3 (STANDARD) + 3 Glue databases + 3 tabelas `transactions` (CSV no `sor`, Parquet no `sot`/`spec`) + partições `dt` + seed/script como objetos S3 + workgroup Athena + registros/grants LF

B) A, mas classe S3 INTELLIGENT_TIERING (desnecessário no seed)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	S3 STANDARD (tiering é desnecessário no seed)

---

## Question 4
Mensageria / eventos?

A) Nenhum SQS, SNS, EventBridge, Kinesis (job disparado manualmente pelo P1)

B) EventBridge schedule diário do job (fora do escopo da POC)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	Sem mensageria; job disparado na mão

---

## Question 5
Rede?

A) Sem VPC, security group, NLB, API Gateway ou VPC endpoint; Glue/Athena/S3/LF pela API pública da AWS

B) Glue Job em VPC privada (VPC obrigatória estava fora de escopo)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	Sem rede; API pública AWS

---

## Question 6
Monitoramento / logs?

A) Sem dashboards/alarmes; logs do Glue no prefixo nativo `/aws-glue/*` (grupo criado pelo serviço, não por este stack)

B) Este stack cria `aws_cloudwatch_log_group` dedicado para o job

X) Other (please describe after [Answer]: tag below)

[Answer]: A	Logs no /aws-glue/* nativo, sem log group dedicado

---

## Question 7
Infraestrutura compartilhada com o Projeto 1?

A) Documentar o contrato de nomes/ARNs **nesta** unidade (`infrastructure-design.md`) e criar `aidlc-docs/construction/shared-infrastructure.md` no **Projeto 2** (lado consumidor)

B) Só documentar no design desta unidade; **não** criar `shared-infrastructure.md` (o Projeto 1 já tem o contrato)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	Contrato compartilhado no lado consumidor (anti-drift)

---

## Question 8
Onde ficam os recursos Lake Formation no root module?

A) Arquivo `lakeformation.tf` no root (domínio próprio; ainda uma unidade)

B) Seção em `catalog.tf` (sem arquivo extra)

X) Other (please describe after [Answer]: tag below)

[Answer]: A	lakeformation.tf próprio (é o coração da governança)

---

## Checklist de execução (após respostas)

- [x] Gerar `infrastructure-design.md` (mapeamento de serviços AWS)
- [x] Gerar `deployment-architecture.md` (apply local, uma conta)
- [x] Gerar `shared-infrastructure.md` **somente se** Q7 = A
- [x] Atualizar checkboxes e `aidlc-state.md`

---

## Regras

- Tags: `Project`, `Environment`, `ManagedBy=terraform`
- Sem `aws_iam_role` / `aws_iam_policy`
- Nomes default = contrato do Projeto 1
- `force_destroy` nos 4 buckets (NFR Design)
