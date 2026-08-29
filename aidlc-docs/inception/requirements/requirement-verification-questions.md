# Requirements Clarification Questions

Responda cada pergunta preenchendo a letra após a tag `[Answer]:`.
Se nenhuma opção corresponder, escolha a última opção (Other / Outro) e descreva a preferência.

Fonte: `prd-source.md` (PRD 1.0 — Projeto 2: Plataforma Data Mesh).

Itens **já fechados** pelo contrato com o Projeto 1 (não renegociar): conta `082846230365`,
região `sa-east-1`, prefixo `datamesh-poc`, ambiente `dev`, camadas `sor`/`sot`/`spec`,
nomes exatos dos 4 buckets e do workgroup, variáveis `glue_role_arn` e `analytics_role_arn`,
sem criar IAM neste repo, Terraform `>= 1.7.5` + AWS provider `~> 5.0`, state local,
`.gitignore` de `*.tfvars` e state, `terraform plan`/`apply` sem `-var-file=`.

As três últimas perguntas são opt-in das extensões AI-DLC. O PRD recomenda **Não**
(igual Projeto 1), mas você pode ativar aqui.

---

## Question 1
Qual fluxo o Glue Job da POC deve escrever? (RF2 deixou sor → sot e/ou spec em aberto)

A) `sor` → `sot` (transformação simples; `spec` existe como bucket + database, sem escrita do job nesta POC)

B) `sor` → `spec` (pula `sot`)

C) `sor` → `sot` → `spec` (pipeline completo, ainda simples — ex.: CSV em sor, Parquet em sot, recorte/agregação em spec)

X) Other (please describe after [Answer]: tag below)

[Answer]:  C — pipeline completo sor → sot → spec (CSV→Parquet→recorte), que é o que prova a malha inteira.

---

## Question 2
O Glue Crawler entra nesta POC? (schema é IaC-owned; crawler costuma conflitar com isso)

A) Sem crawler — schema e partições só via Terraform

B) Crawler apenas para descobrir partições (tabelas/colunas continuam no Terraform)

C) Sem crawler agora; o job atualiza partições via API Glue se precisar (schema continua IaC)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — sem crawler; schema e partições via Terraform (crawler conflita com schema IaC-owned).

---

## Question 3
Lake Formation: o mínimo para a POC funcionar com as roles já criadas (elas já têm `lakeformation:GetDataAccess`)?

A) Não registrar locations no LF — acesso pelos IAM do Projeto 1 (GetDataAccess fica ocioso)

B) Mínimo: registrar as locations S3 das camadas + Athena results e conceder permissões LF às roles existentes (sem criar IAM neste repo)

C) Não decidir agora — tentar A no apply; só adicionar LF se Athena/Glue falharem por governança

X) Other (please describe after [Answer]: tag below)

[Answer]: B — o mínimo real: registrar as locations no LF + conceder permissões às roles. Sem isso, GetDataAccess fica ocioso e você não prova governança.

---

## Question 4
Como organizar os databases do catálogo Glue?

A) Um database por camada: `datamesh-poc-dev-sor`, `datamesh-poc-dev-sot`, `datamesh-poc-dev-spec`

B) Um único database `datamesh-poc-dev` com tabelas prefixadas por camada

C) Databases derivados de `project_prefix` + `environment` + camada (mesmos nomes da opção A, mas parametrizados)

X) Other (please describe after [Answer]: tag below)

[Answer]: C — um database por camada, parametrizado por prefix+env+camada (mesmos nomes da A, mas derivados).

---

## Question 5
Qual dataset/schema mínimo da POC? (catálogo é criado pelo Terraform, não pelo job)

A) Uma tabela de exemplo (ex. transações) com schema fixo no Terraform e um seed CSV pequeno enviado ao `sor` no apply

B) Databases + uma tabela placeholder por camada no Terraform; buckets sem seed (engenheiro sobe o arquivo depois)

C) Só databases no Terraform nesta inception; schema das tabelas fica para o design funcional

X) Other (please describe after [Answer]: tag below)

[Answer]: A — uma tabela de exemplo com schema fixo no Terraform + seed CSV pequeno no sor. É o que deixa a POC executável de ponta a ponta.

---

## Question 6
Onde fica o script do Glue Job? (a role do Projeto 1 só tem R/W em `sor`/`sot`/`spec` — um bucket extra de scripts quebraria o contrato IAM)

A) Arquivo `.py` no repo, publicado via `aws_s3_object` em `s3://datamesh-poc-dev-sor/scripts/`

B) Script inline no recurso Glue (job muito pequeno; ainda precisa de um path S3 de script — usar o mesmo prefixo em `sor`)

C) Prefixo `scripts/` no bucket `sot` (em vez de `sor`)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — script .py no repo, publicado via aws_s3_object em sor/scripts/ (respeita o contrato IAM sem bucket extra).

---

## Question 7
Como estruturar o código Terraform neste repo?

A) Arquivos por domínio no root module (`s3.tf`, `glue.tf`, `athena.tf`, `catalog.tf`) — alinhado ao estilo do Projeto 1

B) Módulos reutilizáveis (`modules/s3`, `modules/glue`, `modules/athena`) consumidos pelo root

C) Root plano com um `main.tf` único

X) Other (please describe after [Answer]: tag below)

[Answer]: A — arquivos por domínio no root (s3.tf, glue.tf, athena.tf, catalog.tf), alinhado ao Projeto 1.

---

## Question 8
Criptografia em repouso dos 4 buckets?

A) SSE-S3 (AES256) em todos — compatível com as policies atuais do Projeto 1 (sem KMS)

B) SSE-KMS com CMK criada neste repo (as roles do Projeto 1 **não** têm `kms:Decrypt` hoje; exigiria mudança no Projeto 1)

C) SSE-KMS com CMK já existente (ARN via variável) — só se o Projeto 1 for atualizado para permitir o uso da chave

X) Other (please describe after [Answer]: tag below)

[Answer]: A — SSE-S3 (AES256). Aqui está o KMS finalmente decidido: SSE-S3 é compatível com as roles do Projeto 1 como estão; B/C exigiriam reabrir o Projeto 1 para dar kms:Decrypt.

---

## Question 9
Versionamento S3 e bloqueio de acesso público?

A) Block Public Access em todos os buckets + versioning habilitado

B) Block Public Access em todos os buckets; sem versioning (POC mais barata)

C) Block Public Access + versioning só no `athena-results` (camadas sem versioning)

X) Other (please describe after [Answer]: tag below)

[Answer]: A — Block Public Access em todos + versioning (barato e evita dor de cabeça).

---

## Question 10
As regras da extensão de segurança devem ser aplicadas neste projeto?

A) Sim — aplicar todas as regras SECURITY como restrições bloqueantes (recomendado para aplicações de nível de produção)

B) Não — pular todas as regras SECURITY (adequado para PoCs, protótipos e projetos experimentais)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — pular Security Baseline (POC), menor privilégio já vem do design.

---

## Question 11
O baseline de resiliência deve ser aplicado neste projeto?

**O que esta extensão é.** Ativá-la aplica um conjunto de **melhores práticas direcionais de design** para construir sistemas resilientes, derivadas do **AWS Well-Architected Framework (Reliability Pillar)** e orientações de revisão de resiliência. Ela direciona requisitos, design e código para tolerância a falhas, alta disponibilidade, observabilidade e recuperabilidade — cobrindo 15 áreas de prática entre objetivos de negócio, gerenciamento de mudanças, observabilidade, alta disponibilidade, recuperação de desastres e melhoria contínua.

**O que esta extensão NÃO é.** Ativá-la **não** torna seu workload pronto para produção, nem certifica ou garante qualquer alvo de disponibilidade, RTO ou RPO. É um **ponto de partida** que estrutura boas decisões de resiliência cedo — não é um substituto para um **AWS Well-Architected Review** formal do sistema construído.

Trate a saída como um **primeiro rascunho bem fundamentado da sua postura de resiliência** para construir e validar — não um resultado final certificado para produção.

A) Sim — aplicar o baseline de resiliência como melhores práticas direcionais e orientação de design (recomendado para workloads críticos de negócio, como ponto de partida informado que você pode validar e endurecer antes do go-live)

B) Não — pular o baseline de resiliência (adequado para PoCs, protótipos e projetos experimentais onde iteração rápida importa mais do que confiabilidade)

X) Other (please describe after [Answer]: tag below)

[Answer]: B — pular resiliência (POC).

---

## Question 12
As regras de testes baseados em propriedades (PBT) devem ser aplicadas neste projeto?

A) Sim — aplicar todas as regras PBT como restrições bloqueantes (recomendado para projetos com lógica de negócio, transformações de dados, serialização ou componentes com estado)

B) Parcial — aplicar regras PBT apenas para funções puras e round-trips de serialização (adequado para projetos com complexidade algorítmica limitada)

C) Não — pular todas as regras PBT (adequado para aplicações CRUD simples, projetos apenas de UI ou camadas finas de integração sem lógica de negócio significativa)

X) Other (please describe after [Answer]: tag below)

[Answer]: C — pular PBT (é IaC + um job simples, sem lógica que justifique).
