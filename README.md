Guia de Uso: Orquestração de Subagentes (Claude Code)Este guia explica como estruturar, configurar e utilizar o fluxo otimizado de subagentes em novos projetos usando o Claude Code.1. Estrutura de Pastas do ProjetoPara habilitar a arquitetura de subagentes no seu repositório, adicione os arquivos na raiz conforme a estrutura abaixo:meu-projeto/
├── .claude/
│   ├── agents/
│   │   ├── planner.md         # Planejamento estratégico de alto nível
│   │   ├── ui-designer.md     # Diretrizes de UI/UX e Design System
│   │   ├── frontend-dev.md    # Desenvolvedor Frontend (App Router, SC/CC)
│   │   ├── backend-dev.md     # Desenvolvedor Backend (DDD, Casos de Uso, APIs)
│   │   ├── tester.md          # QA e execução de testes (Unit/Integration)
│   │   └── reviewer.md        # Revisão de código em modo leitura
│   └── commands/
│       └── feature.md         # Orquestrador do fluxo principal
├── .serena/
│   ├── project.yml            # Configuração do Serena (versionada)
│   └── memories/              # Memórias do projeto geradas no onboarding (versionadas)
├── docs/
│   ├── adr/                   # Decisões de Arquitetura (ADRs)
│   ├── specs/                 # Especificações funcionais e técnicas
│   └── runs/                  # Logs e relatórios de execução dos subagentes
└── CLAUDE.md                  # Instruções globais e diretrizes do projeto
2. Configuração InicialPasso 1: Copiar os ArquivosAdicione o CLAUDE.md na raiz do repositório.Copie os papéis dos subagentes para a pasta .claude/agents/.Copie o arquivo do orquestrador para .claude/commands/feature.md.Passo 2: Ajustar Comandos de VerificaçãoAbra o arquivo CLAUDE.md e atualize a seção 6. Comandos Utilitários de Verificação com os scripts reais do seu projeto:# Exemplo para Node.js / TypeScript
npm run test
npm run typecheck
npm run lint
3. Como Executar Tarefas no Claude CodeA. Fluxo Enxuto (Lightweight)Indicado para: Correções de bugs, pequenas alterações de estilo ou ajustes em componentes existentes.Peça a alteração diretamente no terminal. O Claude Code acionará apenas as etapas essenciais:claude "Corrige a validação do campo de e-mail no formulário de login e atualiza os testes afetados."
B. Fluxo Completo (Full Feature)Indicado para: Novas funcionalidades transversais, regras de negócio complexas ou refatorações estruturais.Chame o comando do orquestrador passando a especificação da tarefa:claude "Execute o fluxo /feature para criar a funcionalidade descrita em docs/specs/pix-payment.md"
4. Regras do Fluxo e Boas PráticasSeleção Automática do CaminhoTipo de TarefaSequência de AgentesCompletoPlanner $\rightarrow$ UI Designer (se houver novas telas) $\rightarrow$ Dev $\rightarrow$ Tester $\rightarrow$ ReviewerEnxutoDev $\rightarrow$ Tester $\rightarrow$ Reviewer (rodada única)Formato de Handoff entre AgentesPara economizar tokens e tempo, as respostas dos agentes entre as etapas contêm apenas:Resumo: Descrição direta das mudanças.Arquivos: Lista de arquivos modificados.Testes: Resultado das suítes executadas (PASS / FAIL).Bloqueadores: Impedimentos ou dúvidas críticas.Critérios de Rework na Revisão🔴 Bloqueadores (Itens Vermelhos): Falhas de segurança, quebra de arquitetura ou testes falhando. Exigem correção imediata.🟡 Sugestões (Itens Amarelos): Apontamentos cosméticos ou refatorações opcionais. São aceitos, registrados em docs/runs/ como follow-up e o fluxo prossegue.5. Exemplo de Ciclo de TrabalhoCrie a especificação técnica em docs/specs/nova-feature.md.Execute o comando do orquestrador via CLI.Acompanhe a execução dos subagentes no terminal.Confira o relatório gerado em docs/runs/nova-feature-run.md e finalize o commit.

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

### 6.3 Checklist para um projeto novo

1. Copiar `CLAUDE.md`, `.claude/agents/` e `.claude/commands/` (seção 2).
2. `claude mcp add serena ...` na raiz do projeto (6.1).
3. Ajustar `language_servers` em `.serena/project.yml`.
4. Pedir o onboarding do Serena e commitar `.serena/`.
5. Confirmar que o claude-mem está saudável (`curl .../api/health`).
