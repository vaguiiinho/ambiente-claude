# Guia de Uso: Orquestração de Subagentes (Claude Code)

Este guia explica como estruturar, configurar e utilizar o fluxo otimizado de subagentes em novos projetos usando o Claude Code.

## 1. Estrutura de Pastas do Projeto

Para habilitar a arquitetura de subagentes no seu repositório, adicione os arquivos na raiz conforme a estrutura abaixo:

```
meu-projeto/
├── .claude/
│   ├── settings.json          # Plugins do projeto (versionado)
│   ├── agents/
│   │   ├── planner.md         # Planejamento estratégico de alto nível
│   │   ├── architect.md       # Arquitetura (DDD, VOs, contratos, schema)
│   │   ├── ui-designer.md     # Diretrizes de UI/UX e Design System
│   │   ├── frontend-dev.md    # Desenvolvedor Frontend (App Router, SC/CC)
│   │   ├── backend-dev.md     # Desenvolvedor Backend (DDD, Casos de Uso, APIs)
│   │   ├── devops.md          # CI/CD, Docker e deploy na VPS
│   │   ├── stack-upgrader.md  # Atualização de dependências (sob demanda)
│   │   ├── tester.md          # QA e execução de testes (Unit/Integration)
│   │   └── reviewer.md        # Revisão de código em modo leitura
│   └── commands/
│       └── feature.md         # Orquestrador do fluxo principal
├── .serena/
│   ├── project.yml            # Configuração do Serena (versionada)
│   └── memories/              # Memórias do projeto geradas no onboarding (versionadas)
├── docs/
│   ├── adr/                   # Decisões de Arquitetura (ADRs)
│   ├── design/                # Design System e specs visuais
│   ├── specs/                 # Especificações funcionais e técnicas
│   └── runs/                  # Logs e relatórios de execução dos subagentes
└── CLAUDE.md                  # Instruções globais e diretrizes do projeto
```

> Todo arquivo em `.claude/agents/` precisa começar com o frontmatter YAML (`name`, `description`, `tools`, `model`); sem ele, o Claude Code não registra o subagente.

## 2. Configuração Inicial

### Passo 1: Copiar os Arquivos

1. Adicione o `CLAUDE.md` na raiz do repositório.
2. Copie os papéis dos subagentes para a pasta `.claude/agents/`.
3. Copie o arquivo do orquestrador para `.claude/commands/feature.md`.
4. Copie `.claude/settings.json`. Se o projeto já tiver um, acrescente só o bloco `enabledPlugins`. Depois instale os plugins (seção 6.3).

### Passo 2: Ajustar Comandos de Verificação

Abra o arquivo `CLAUDE.md` e atualize a seção **6. Comandos Utilitários de Verificação** com os scripts reais do seu projeto:

```bash
# Exemplo para Node.js / TypeScript
npm run test
npm run typecheck
npm run lint
```

### Passo 3: CI/CD (opcional)

`templates/ci-cd/` traz GitHub Actions, Dependabot, Dockerfiles e o deploy na VPS via Docker Hub. Para copiar sem sobrescrever o que já existe:

```bash
cp -rn templates/ci-cd/. /caminho/do/meu-projeto/
```

Depois siga `deploy/vps/README.md` (secrets, `.env` da VPS e como ligar o deploy).

## 3. Como Executar Tarefas no Claude Code

### A. Fluxo Enxuto (Lightweight)

**Indicado para:** correções de bugs, pequenas alterações de estilo ou ajustes em componentes existentes.

Peça a alteração diretamente no terminal. O Claude Code acionará apenas as etapas essenciais:

```bash
claude "Corrige a validação do campo de e-mail no formulário de login e atualiza os testes afetados."
```

### B. Fluxo Completo (Full Feature)

**Indicado para:** novas funcionalidades transversais, regras de negócio complexas ou refatorações estruturais.

Chame o comando do orquestrador passando a especificação da tarefa:

```bash
claude "Execute o fluxo /feature para criar a funcionalidade descrita em docs/specs/pix-payment.md"
```

## 4. Regras do Fluxo e Boas Práticas

### Seleção Automática do Caminho

| Tipo de Tarefa | Sequência de Agentes |
|---|---|
| **Completo** | Planner → Architect → UI Designer (se houver novas telas) → Dev → Code Simplifier (opcional) → DevOps (se mudar env, Docker ou CI) → Tester → Reviewer |
| **Enxuto** | Dev → Tester → Reviewer (rodada única) |
| **Só infraestrutura** | DevOps → Reviewer |
| **Só dependências** | Stack Upgrader → Reviewer |

### Formato de Handoff entre Agentes

Para economizar tokens e tempo, as respostas dos agentes entre as etapas contêm apenas:

- **Resumo:** descrição direta das mudanças.
- **Arquivos:** lista de arquivos modificados.
- **Testes:** resultado das suítes executadas (PASS / FAIL).
- **Bloqueadores:** impedimentos ou dúvidas críticas.

### Critérios de Rework na Revisão

- 🔴 **Bloqueadores (Itens Vermelhos):** falhas de segurança, quebra de arquitetura ou testes falhando. Exigem correção imediata.
- 🟡 **Sugestões (Itens Amarelos):** apontamentos cosméticos ou refatorações opcionais. São aceitos, registrados em `docs/runs/` como follow-up e o fluxo prossegue.

## 5. Exemplo de Ciclo de Trabalho

1. Crie a especificação técnica em `docs/specs/nova-feature.md`.
2. Execute o comando do orquestrador via CLI.
3. Acompanhe a execução dos subagentes no terminal.
4. Confira o relatório gerado em `docs/runs/nova-feature-run.md` e finalize o commit.

## 6. Ferramentas de Apoio: Serena e claude-mem

As duas ferramentas se complementam:

| Ferramenta | Para que serve | Onde ficam os dados | Versionar? |
|---|---|---|---|
| **Serena** | Navegação e edição semântica do código via LSP (símbolos, referências, renomeação) + memórias **do projeto** | `.serena/` no repositório | Sim (compartilhado com o time) |
| **claude-mem** | Memória **pessoal** entre sessões: histórico do que foi feito, decisões, listas de tarefas | `~/.claude-mem/` na sua máquina | Não |

### 6.1 Serena

**Pré-requisito (uma vez por máquina):** [uv](https://docs.astral.sh/uv/), que fornece o `uvx`.

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

**Adicionar ao projeto (uma vez por projeto, na raiz do repositório):**

```bash
claude mcp add serena -- uvx --from git+https://github.com/oraios/serena \
  serena start-mcp-server --context claude-code --project "$(pwd)"
```

> O `claude mcp add` usa o escopo `local` por padrão: o servidor fica ativo só neste projeto, só para você. Repita o comando em cada projeto novo.

**Configurar a linguagem:** na primeira execução o Serena cria `.serena/project.yml`. Ajuste `language_servers` para a stack do projeto (ex.: `typescript`). Sem isso, as ferramentas de símbolos (`find_symbol`, `get_symbols_overview`, `rename_symbol`) não funcionam.

**Onboarding:** com o projeto já contendo código, peça ao Claude:

```
faça o onboarding do Serena
```

Ele gera memórias em `.serena/memories/` (`core`, `tech_stack`, `conventions`, `suggested_commands`, `task_completion`), que os agentes consultam nas próximas sessões. Refaça ou atualize quando a estrutura do projeto mudar bastante.

**Versionamento:** commite `.serena/project.yml`, `.serena/.gitignore` e `.serena/memories/`. O `.serena/project.local.yml` (ajustes da sua máquina) já é ignorado.

**Verificar:**

```bash
claude mcp list        # serena deve aparecer como ✔ Connected
```

**Acesso dos agentes:** `architect`, `backend-dev`, `frontend-dev` e `stack-upgrader` têm `mcp__serena` em `tools:`. O nome precisa ser igual ao usado no `claude mcp add` (`serena`). O `reviewer` fica sem acesso porque o Serena também edita código.

### 6.2 claude-mem

**Pré-requisitos (uma vez por máquina):** Node.js e [Bun](https://bun.sh). O worker do claude-mem **exige Bun** (usa `bun:sqlite`).

```bash
sudo apt install unzip                       # só se ainda não tiver; o instalador do Bun precisa dele
curl -fsSL https://bun.sh/install | bash
source ~/.zshrc                              # ou abra um terminal novo
bun --version
```

**Instalar o plugin (uma vez por máquina; vale para todos os projetos):** dentro do Claude Code:

```
/plugin marketplace add thedotmack/claude-mem
/plugin install claude-mem
```

Reinicie o Claude Code. O worker sobe sozinho na primeira sessão.

**Verificar:**

```bash
curl -s http://127.0.0.1:37700/api/health    # deve retornar "status":"ok"
```

> A porta é definida em `CLAUDE_MEM_WORKER_PORT` no arquivo `~/.claude-mem/settings.json`.

**Uso no dia a dia:**

- A captura é automática (via hooks): cada sessão gera observações e o contexto relevante é injetado no início das próximas sessões do mesmo projeto.
- Para recuperar trabalho anterior, pergunte naturalmente ("já resolvemos isso antes?", "como fizemos X?") ou use `/claude-mem:mem-search`.
- Para retomar uma sessão longa em outra, use `/claude-mem:handoff`.
- Listas de tarefas e estado de trabalho ficam no `work_state` do claude-mem e aparecem no início de cada sessão do projeto.

**Solução de problemas:** se as ferramentas do claude-mem falharem com `The worker could not complete this request`:

1. Veja o log do dia: `~/.claude-mem/logs/claude-mem-AAAA-MM-DD.log`
2. Veja se existe `~/.claude-mem/CAPTURE_BROKEN`, que descreve a última falha ao iniciar o worker.
3. A causa mais comum é o Bun ausente ou fora do PATH (`which bun`). Instale conforme acima e reinicie o Claude Code.

### 6.3 Plugins do projeto

| Plugin | Papel no kit |
|---|---|
| **frontend-design** | Skill carregada pelo `ui-designer`. O Design System do projeto e as regras do agente têm prioridade sobre ela. |
| **code-simplifier** | Agente de clean code, opcional no fluxo Completo, antes do `tester`. |

O `.claude/settings.json` declara os plugins, mas não os instala. Cada pessoa roda, na raiz do projeto:

```bash
claude plugin install frontend-design@claude-plugins-official --scope project
claude plugin install code-simplifier@claude-plugins-official --scope project
claude plugin list
```

Se o marketplace não for encontrado, rode antes `claude plugin marketplace add anthropics/claude-plugins-official`. Para usar em todos os projetos da máquina, troque por `--scope user`.

**Opcionais, para projetos com código:**

| Plugin | Para que serve | Acrescentar em `tools:` | Agentes |
|---|---|---|---|
| **playwright** | Abrir a tela no navegador e conferir responsividade | `mcp__plugin_playwright_playwright` | `frontend-dev`, `tester` |
| **context7** | Documentação da versão usada das bibliotecas (serviço externo: não envie código privado nem segredos) | `mcp__plugin_context7_context7` | `architect`, `backend-dev`, `frontend-dev`, `stack-upgrader` |

Só instalar não basta: agente com lista `tools:` não enxerga ferramentas MCP fora dela. Confira o nome exato do servidor em `/mcp`.

**Fora do kit de propósito:**

- **superpowers:** um hook injeta, em toda sessão, um fluxo próprio (brainstorming, planos, TDD, revisão) que concorre com o `/feature`.
- **pr-review-toolkit:** repete o papel do `reviewer` e já inclui outro `code-simplifier`.
- **typescript-lsp:** a navegação por símbolos já vem do Serena.

### 6.4 Checklist para um projeto novo

1. Copiar `CLAUDE.md`, `.claude/settings.json`, `.claude/agents/` e `.claude/commands/` (seção 2) e instalar os plugins (6.3).
2. `claude mcp add serena ...` na raiz do projeto (6.1).
3. Ajustar `language_servers` em `.serena/project.yml`.
4. Pedir o onboarding do Serena e commitar `.serena/`.
5. Confirmar que o claude-mem está saudável (`curl .../api/health`).
