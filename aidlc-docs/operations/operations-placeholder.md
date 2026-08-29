# Operations — Placeholder

A fase de Operations do AI-DLC ainda não tem workflow de implantação/monitoramento.

## O que vale nesta POC

A “implantação” é o ciclo Terraform já documentado:

- `README.md` na raiz: init, plan, apply (sem `-var-file=`), start-job, Athena, destroy
- `aidlc-docs/construction/build-and-test/` para validate, contrato, US-4/US-5/US-7 e E2E
- Pré-req: Projeto 1 aplicado; caller Data Lake Admin
- Sem CI/CD, alarmes CloudWatch ou runbook de produção (NFR)

**US-4:** deny Lake Formation exige principal com IAM que chame a API e **sem** grant LF. User sem policy só prova deny IAM. Apply deste stack precisa existir (bucket `datamesh-poc-dev-sor`) antes do teste de dados.

## Escopo futuro (não nesta POC)

- Pipeline de implantação
- Observabilidade e alarmes
- Resposta a incidentes
- Manutenção e suporte
- Checklist de prontidão para produção
