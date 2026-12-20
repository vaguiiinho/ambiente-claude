# CI/CD: Docker Hub + VPS

| Evento | O que roda |
|---|---|
| Pull request | `ci.yml`: lint, typecheck, testes e build de `api` e `web` |
| Push na `main` | `deploy.yml`: CI → versão → imagens no Docker Hub → tag git → deploy na VPS |

Versão: cada push incrementa o patch; `[minor]` ou `[major]` na mensagem do commit incrementa o restante.

## O que o projeto precisa ter

- Pastas `api/` (NestJS + Prisma) e `web/` (Next.js), cada uma com `package-lock.json`.
- Scripts `lint`, `typecheck`, `test:cov` e `build` em cada `package.json`. No web: `"typecheck": "next typegen && tsc --noEmit"`.
- API: `prisma` em `dependencies`, `prisma.config.ts` na raiz, build em `dist/main.js` e rota `GET /health` (ou defina `API_HEALTH_PATH` no `.env`).
- Web: `output: "standalone"` no `next.config.ts`.
- Lint que barre APIs depreciadas: `@typescript-eslint/no-deprecated` (ESLint com type info) ou `typescript/no-deprecated` (`oxlint --type-aware`).

## Configuração (uma vez)

1. Troque `APP_NAME` em `.github/workflows/deploy.yml`. **Não mude depois do primeiro deploy.**
2. Na **sua máquina**, gere uma chave só para o deploy e autorize-a na VPS:
   ```sh
   ssh-keygen -t ed25519 -C "github-deploy" -N '' -f ~/.ssh/app_deploy
   ssh-copy-id -i ~/.ssh/app_deploy.pub -p <porta> <usuário>@<host>
   ```
3. No GitHub, em Settings > Secrets and variables > Actions, cadastre:

   | Secret | Valor |
   |---|---|
   | `DOCKER_HUB_USERNAME` | usuário do Docker Hub, em minúsculas |
   | `DOCKER_HUB_ACCESS_TOKEN` | token com permissão Read & Write |
   | `VPS_HOST` | IP ou domínio |
   | `VPS_USER` | usuário SSH que roda `docker` |
   | `VPS_SSH_KEY` | conteúdo inteiro de `~/.ssh/app_deploy` (chave privada) |
   | `VPS_KNOWN_HOSTS` | saída de `ssh-keyscan -p <porta> <host>`, com o mesmo `<host>` de `VPS_HOST` |
   | `VPS_PATH` | pasta absoluta na VPS, ex.: `/opt/meu-projeto` |

   Confira a impressão digital do `ssh-keyscan` com a da VPS (`ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`).
4. Na VPS, crie a rede do proxy (`docker network create projects-deploy-proxy`, se não existir) e o arquivo `$VPS_PATH/.env` com permissão 600:
   ```dotenv
   POSTGRES_USER=app
   POSTGRES_PASSWORD=   # openssl rand -hex 24
   POSTGRES_DB=app
   # + as variáveis da sua API
   ```
   Se as imagens forem privadas, rode também `docker login` na VPS.
5. Aponte o nginx para `<APP_NAME>-web:3000` e, se a API for pública, `<APP_NAME>-api:3001`.
6. Em Variables, crie `DEPLOY_ENABLED=true`. Sem ela, o pipeline publica as imagens e não toca na VPS. `VPS_PORT` é opcional.

## Rollback

```sh
cd <VPS_PATH>
sed -i 's/^APP_VERSION=.*/APP_VERSION=0.1.4/' .env && docker compose up -d --wait
```

Isso volta o código, não o banco: se a versão nova aplicou migrations incompatíveis, prefira corrigir e publicar outra. Os 10 últimos backups ficam em `backups/`.
