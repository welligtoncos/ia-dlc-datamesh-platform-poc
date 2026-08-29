# NFR Design Patterns — u1-data-platform

## Resiliência

- **Retry nativo:** Terraform/AWS provider e retries padrão do Glue. Sem wrapper de backoff em `tests/`.
- **Recuperação:** P1 reexecuta `apply` ou o start do job se falhar (rede/throttling).
- **Teardown:** `destroy` com `force_destroy` nos 4 buckets versionados (US-7). Sem `prevent_destroy`.
- Sem circuit breaker, fila de retry ou multi-AZ.

## Escalabilidade

- Sem auto-scaling de DPU, factory ou vários jobs por camada.
- Job fixo: Glue 4.0, Spark Python, 2 × `G.1X`.
- Partições `dt` só as declaradas no catálogo.

## Desempenho / reexecução

- Sem cache, CDN ou alvo de latência.
- **Overwrite:** reexecução do job **substitui** os objetos das partições `dt` já declaradas (resultado determinístico no Athena). Sem append.

## Segurança

- **Deny by default da plataforma:** buckets privados, BPA completo, sem website hosting, sem ACL pública, SSE-S3.
- Sem lifecycle extra de versões. Sem Object Lock.
- Sem IAM neste stack; grants LF + roles do Projeto 1.
- Segredos/state fora do git (componentes lógicos).

## Extensões

Security Baseline, Resiliency Baseline e PBT: **N/A**.
