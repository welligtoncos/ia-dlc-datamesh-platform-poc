# Execution Plan

## Detailed Analysis Summary

### Transformation Scope (Brownfield Only)
- N/A — projeto Greenfield (sem código de aplicação prévio)

### Change Impact Assessment
- **User-facing changes**: Sim — o engenheiro provisiona a malha, dispara o job e destrói só este stack; o analista consulta Athena
- **Structural changes**: Sim — nova plataforma S3 + Glue catalog + Glue Job + Athena + LF mínimo; **sem** IAM neste repo
- **Data model changes**: Sim — schema IaC-owned das tabelas de transações e pipeline `sor` → `sot` → `spec`
- **API changes**: Sim (contrato) — nomes de buckets/workgroup alinhados ao Projeto 1; outputs da malha **sem** reexportar roles
- **NFR impact**: Sim — isolamento de destroy, SSE-S3, BPA, state local, sem IAM; sem alvos de HA (extensões desabilitadas)

### Component Relationships (Brownfield Only)
- N/A — Greenfield. Componentes lógicos previstos: bootstrap Terraform, S3/workgroup, catálogo+seed, Glue Job, Lake Formation, outputs.

### Risk Assessment
- **Risk Level**: Médio — LF + roles já existentes; nome fora do contrato quebra o IAM do Projeto 1; destroy não pode apagar roles
- **Rollback Complexity**: Easy/Moderate — `terraform destroy` deste estado (US-7); objetos versionados podem exigir empty explícito
- **Testing Complexity**: Moderate — apply + job run + query Athena + deny LF (Não-consumidor) + deny escrita (Não-escritor) + destroy com roles vivas

## Workflow Visualization

### Mermaid Diagram

```mermaid
flowchart TD
    Start(["User Request"])

    subgraph INCEPTION["INCEPTION PHASE"]
        WD["Workspace Detection<br/>COMPLETED"]
        RE["Reverse Engineering<br/>SKIP"]
        RA["Requirements Analysis<br/>COMPLETED"]
        US["User Stories<br/>COMPLETED"]
        WP["Workflow Planning<br/>EXECUTE"]
        AD["Application Design<br/>EXECUTE"]
        UG["Units Generation<br/>EXECUTE"]
    end

    subgraph CONSTRUCTION["CONSTRUCTION PHASE"]
        FD["Functional Design<br/>EXECUTE"]
        NFRA["NFR Requirements<br/>EXECUTE"]
        NFRD["NFR Design<br/>EXECUTE"]
        ID["Infrastructure Design<br/>EXECUTE"]
        CG["Code Generation<br/>EXECUTE"]
        BT["Build and Test<br/>EXECUTE"]
    end

    subgraph OPERATIONS["OPERATIONS PHASE"]
        OPS["Operations<br/>PLACEHOLDER"]
    end

    Start --> WD
    WD --> RA
    WD -.-> RE
    RA --> US
    US --> WP
    WP --> AD
    AD --> UG
    UG --> FD
    FD --> NFRA
    NFRA --> NFRD
    NFRD --> ID
    ID --> CG
    CG --> BT
    BT --> End(["Complete"])
    BT -.-> OPS

    style WD fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style RA fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style US fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style CG fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style BT fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style WP fill:#FFA726,stroke:#E65100,stroke-width:3px,color:#000
    style AD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style UG fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style FD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style NFRA fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style NFRD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style ID fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style RE fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style OPS fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style Start fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000
    style End fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000
    style INCEPTION fill:#BBDEFB,stroke:#1565C0,stroke-width:3px,color:#000
    style CONSTRUCTION fill:#C8E6C9,stroke:#2E7D32,stroke-width:3px,color:#000
    style OPERATIONS fill:#FFF59D,stroke:#F57F17,stroke-width:3px,color:#000
    linkStyle default stroke:#333,stroke-width:2px
```

### Text Alternative

```
INCEPTION
- Workspace Detection: COMPLETED
- Reverse Engineering: SKIP (greenfield)
- Requirements Analysis: COMPLETED
- User Stories: COMPLETED
- Workflow Planning: EXECUTE (this stage)
- Application Design: EXECUTE
- Units Generation: EXECUTE

CONSTRUCTION (one unit loop)
- Functional Design: EXECUTE
- NFR Requirements: EXECUTE (minimal/standard)
- NFR Design: EXECUTE (minimal)
- Infrastructure Design: EXECUTE
- Code Generation: EXECUTE (always)
- Build and Test: EXECUTE (always)

OPERATIONS
- Operations: PLACEHOLDER
```

## Phases to Execute

### INCEPTION PHASE
- [x] Workspace Detection (COMPLETED)
- [x] Reverse Engineering (SKIPPED — Greenfield, sem código)
- [x] Requirements Analysis (COMPLETED)
- [x] User Stories (COMPLETED — P1/P2, US-1 a US-7, Não-consumidor + Não-escritor)
- [x] Execution Plan (COMPLETED — approved)
- [ ] Application Design - EXECUTE
  - **Rationale**: Componentes novos (S3/workgroup, catálogo+seed, Glue Job, LF, outputs). Precisa limites e dependências antes das unidades. Profundidade adaptada a IaC (não camada HTTP).
- [ ] Units Generation - EXECUTE
  - **Rationale**: IaC greenfield exige mapa história→unidade e organização na raiz. Expectativa: **uma unidade** (root Terraform, um `apply`), arquivos por domínio já decididos (`s3.tf`, `catalog.tf`, `glue.tf`, `athena.tf`).

### CONSTRUCTION PHASE
- [ ] Functional Design - EXECUTE
  - **Rationale**: Schema das tabelas, transformação CSV→Parquet→recorte, matriz de grants LF e fronteira Não-consumidor vs Não-escritor são a lógica desta POC.
- [ ] NFR Requirements - EXECUTE (profundidade mínima/padrão)
  - **Rationale**: RNF1–RNF10 (stack, sem IAM, state, PowerShell sem `-var-file=`, enforce Athena). Extensões Security/Resiliency/PBT permanecem N/A.
- [ ] NFR Design - EXECUTE (profundidade mínima)
  - **Rationale**: Só se NFR Requirements executar. Padrões: SSE-S3, BPA, force-empty no destroy, gitignore.
- [ ] Infrastructure Design - EXECUTE
  - **Rationale**: O produto é infraestrutura AWS (S3, Glue, Athena, LF). Sem criar IAM.
- [ ] Code Generation - EXECUTE (ALWAYS)
  - **Rationale**: Terraform + script PySpark na raiz do workspace.
- [ ] Build and Test - EXECUTE (ALWAYS)
  - **Rationale**: `validate`/`plan`/`apply` / job run / query Athena / destroy com roles do Projeto 1 intactas.

### OPERATIONS PHASE
- [ ] Operations - PLACEHOLDER
  - **Rationale**: Sem CI/CD, monitoramento ou runbook de produção nesta POC.

## Package Change Sequence (Brownfield Only)
- N/A

## Unidades previstas (rascunho, confirmado na Geração de Unidades)

| Unidade | Escopo | Histórias |
|---------|--------|-----------|
| U1 data-platform | Root Terraform: S3, catalog+seed, job, Athena, LF, outputs | US-1 a US-7 |

Um `apply` único. Sem módulos (`modules/s3` foi rejeitado na Q7-A dos requisitos). **Não** criar `aws_iam_role` / `aws_iam_policy`.

## Estimated Timeline
- **Total Phases (restantes após este plano)**: 8 a executar (AD, UG, FD, NFRA, NFRD, ID, CG, BT)
- **Estimated Duration**: Sequência linear em uma unidade; profundidade padrão no design funcional/infra e mínima nos NFRs. Sem calendário de sprints neste estágio.

## Success Criteria
- **Primary Goal**: Malha `sor`/`sot`/`spec` + Athena reproduzível, job com `glue_role_arn` existente, destroy sem tocar o Projeto 1
- **Key Deliverables**: Terraform na raiz; script em `sor/scripts/`; outputs de buckets/job/workgroup/databases; instruções de build/teste
- **Quality Gates**: apply sem IAM; nomes do contrato; job materializa sot/spec; analista consulta no workgroup; Não-consumidor deny no LF; Não-escritor deny nas camadas; destroy deixa as roles vivas; state/tfvars reais fora do git

## Conformidade com extensões

| Extensão | Status | Justificativa |
|----------|--------|---------------|
| Security Baseline | N/A | Desabilitada; governança via LF (US-4) + jornada Analytics (US-5) + isolamento (US-7) |
| Resiliency Baseline | N/A | Desabilitada |
| Property-Based Testing | N/A | Desabilitada |

## Controle do usuário

Este plano é recomendação. Você pode:
- Incluir Engenharia Reversa (não agrega valor: workspace vazio)
- Pular Application Design ou Units (não recomendado: componentes e mapa de histórias ainda não formalizados)
- Pular NFR Requirements/Design (possível; stack já está no requirements; higiene IaC migraria para FD + código)
- Pular Infrastructure Design (não recomendado: o entregável é AWS data platform)
- Pular Functional Design (não recomendado: schema + pipeline + grants LF ainda não desenhados)
