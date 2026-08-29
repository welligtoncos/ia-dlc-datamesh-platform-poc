# Personas — Plataforma Data Mesh (Projeto 2)

Fonte: `requirements.md` §2 e plano aprovado (`story-generation-plan.md`). Glue Job, Projeto 1, Não-consumidor e Não-escritor **não** são personas.

**Regra de mapa:** cada história tem **uma persona-dona**. Atores de sistema aparecem só em critérios de aceite e não entram na coluna de histórias da persona.

---

## P1 — Engenheiro de dados

| Campo | Descrição |
|-------|-----------|
| Arquétipo | Dono da POC: provisiona a malha, dispara o job, valida e destrói **só** a plataforma |
| Contexto | Conta AWS pessoal `082846230365` (confirmada no `terraform.tfvars` local do Projeto 1; não usar `773683090477`), ambiente `dev`, Terraform local; Projeto 1 já aplicado nessa conta |
| Objetivos | Malha reproduzível (`sor`/`sot`/`spec` + Athena); job usando role existente; `apply`/`destroy` sem tocar IAM |
| Dores | Nomes fora do contrato do Projeto 1; job que altera schema; destroy que apaga roles; tfvars/state no git |
| Capacidades | Aplica este Terraform e o do Projeto 1; é Data Lake Admin (ou equivalente) no apply; inicia o Glue Job; não recria IAM |
| Histórias (dona) | US-1, US-2, US-3, US-4, US-6, US-7 |

US-5 **não** pertence à P1: a consulta via Athena é da P2. Na US-3 a P1 é dona (cria o job); o Glue Job só exerce o critério de aceite.

---

## P2 — Analista / BI

| Campo | Descrição |
|-------|-----------|
| Arquétipo | Consumidor da malha (leitura governada) |
| Contexto | Identidade IAM da mesma conta autorizada a assumir `analytics_role_arn` (trust definido no Projeto 1) |
| Objetivos | Consultar `sor` / `sot` / `spec` via Athena no workgroup da POC, sem escrever nas camadas |
| Dores | Workgroup errado; resultados fora do bucket da POC; escrita indevida nas camadas; depender de editar IaC |
| Capacidades | Assume `analytics_role_arn`; `StartQueryExecution` no workgroup da POC; lê camadas; grava só em `athena-results` |
| Histórias (dona) | US-5 |

---

## Atores de sistema (não-personas)

Usados apenas em critérios de aceite. Não possuem histórias próprias.

| Ator | Papel | Onde |
|------|--------|------|
| Glue Job | Assume `glue_role_arn` (Projeto 1); lê `sor` e escreve `sot`/`spec`; não é dono do schema | US-3 (aceite de uso); grant positivo na US-4 |
| Projeto 1 | Dono das roles; este repo só consome ARNs | US-3, US-5, US-6, US-7 |
| Não-consumidor | Controle negativo de **LF**: identidade da mesma conta **sem** grant nas locations/tabelas da POC. Análogo ao Não-consumidor do Projeto 1 (lá: assume/leitura negados; aqui: GetDataAccess/leitura LF negados) | US-4 |
| Não-escritor | Controle negativo de **uso**: role Analytics *com* grant de leitura tenta escrever nas camadas — deve ser negada | US-5 |

---

## Mapa persona-dona → histórias

| Persona | Histórias de que é dona |
|---------|-------------------------|
| P1 Engenheiro de dados | US-1, US-2, US-3, US-4, US-6, US-7 |
| P2 Analista / BI | US-5 |

## Mapa história → dono vs atores de aceite

| História | Persona-dona | Atores de aceite (não-personas) |
|----------|--------------|----------------------------------|
| US-1 | P1 Engenheiro | — |
| US-2 | P1 Engenheiro | — |
| US-3 | P1 Engenheiro | Glue Job |
| US-4 | P1 Engenheiro | Glue Job (grant); P2 via role Analytics (grant); Não-consumidor (sem grant LF) |
| US-5 | P2 Analista / BI | Não-escritor; Projeto 1 (role já existente) |
| US-6 | P1 Engenheiro | — |
| US-7 | P1 Engenheiro | Projeto 1 (roles devem sobreviver ao destroy) |
