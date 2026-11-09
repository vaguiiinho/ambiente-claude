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