# Template de Especificação de Tela (Spec-Driven UI — Painel Laravel Blade)

Use este template para criar novos arquivos em `design/telas/<numero>-<nome>.md`. Se existir `design/handoff/`, derive o conteúdo do bundle (ele tem precedência, respeitando as restrições do motor). Depois de criar, registre a tela no índice do `design/README.md`.

---

# Tela XX — [Nome da Tela]

| Item | Valor |
| --- | --- |
| Rota Web | `/sua-rota` (`routes/web.php`) |
| Nome da Rota | `modulo.index` |
| View Blade | `resources/views/<modulo>/index.blade.php` |
| Layout | `layouts.guest` ou `layouts.app` |
| Título do documento (`<title>`) | `Nome da Tela · EFD-Reinf Motor` |
| Acesso / Middleware | `guest` / `auth:web` / `auth:web` + `admin` |
| Modo de Dados | Somente Visualização (alterações exclusivamente pelos Botões de Ações) |
| Tabelas / Entidades Envolvidas | `tabela_principal`, `tabela_filha` |

## Objetivo

[Descreva claramente o propósito da tela, quais tabelas/séries do EFD-Reinf ela apresenta e quais ações operacionais podem ser disparadas a partir dela].

## Wireframe — desktop (a partir de `md`)

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ [Logo] EFD-Reinf Motor   [Ambiente: Produção]         [ Usuário ] [ Sair ] │ top bar
├───────────────┬────────────────────────────────────────────────────────────┤
│ Sidebar       │  Título da Página / Breadcrumb                             │ page header
│               ├────────────────────────────────────────────────────────────┤
│ • Monitoram.  │  [ÁREA DE BOTÕES DE AÇÕES]                                 │ action bar
│ • Série R1000 │  [ Ação Primária ] [ Ação Secundária ] [ Exportar ]        │
│ • Série R2000 ├────────────────────────────────────────────────────────────┤
│ • Série R4000 │  [FILTROS AVANÇADOS (2 ativos)]                  [Limpar]  │ filter bar
│ • Transmissão │  [Entidade v] [Período] [Status v] [Busca...]  [Filtrar]   │
│               ├────────────────────────────────────────────────────────────┤
│               │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌───────────────┐  │ KPIs
│               │  │ Total    │ │ Process. │ │ Aguard.  │ │ Rejeit./Erro  │  │
│               │  └──────────┘ └──────────┘ └──────────┘ └───────────────┘  │
│               ├────────────────────────────────────────────────────────────┤
│               │  [TABELA SOMENTE VISUALIZAÇÃO]                             │ data table
│               │  ID | Entidade | Período | Status | Recibo | Ver / Ações   │
│               │  ...                                                       │
│               │  < 1 2 3 >                                                 │ pagination
└───────────────┴────────────────────────────────────────────────────────────┘
```

## Wireframe — mobile (abaixo de `md`)

```text
┌──────────────────────────────┐
│ [Menu ☰] EFD-Reinf   [Sair]  │ top bar
├──────────────────────────────┤
│ Título da Página             │ page header
│ [Ambiente: Produção]         │
├──────────────────────────────┤
│ [ Botão de Ação Principal ]  │ action bar
│ [ Mais Ações v ]             │
├──────────────────────────────┤
│ [ Filtros Avançados (2) v ]  │ filter bar (colapsável)
├──────────────────────────────┤
│ [ KPI 1 ] [ KPI 2 ]          │ KPIs (2 colunas)
│ [ KPI 3 ] [ KPI 4 ]          │
├──────────────────────────────┤
│ ┌──────────────────────────┐ │
│ │ Registro #123  [Status]  │ │ cards/tabela responsiva
│ │ Entidade • Período       │ │ (somente visualização)
│ │ [ Visualizar ] [ Ações ] │ │
│ └──────────────────────────┘ │
└──────────────────────────────┘
```

## Estrutura (ordem visual)

1. **TopBar / Sidebar (`layouts.app`):** Navegação entre módulos, badge de ambiente RFB, identificação do usuário e logout (`POST /logout`).
2. **PageHeader:** Título `<h1>`, breadcrumb e descrição curta.
3. **Área de Botões de Ações (`x-action-bar`):** Único ponto de alteração de estado (ações globais/em lote e ações contextuais).
4. **Filtros Avançados (`x-filter-bar`):** Formulário `GET` colapsável com combinação de critérios, contador de filtros ativos e botão "Limpar filtros".
5. **Resumo / KPIs:** Contadores coerentes com os filtros ativos.
6. **Tabela Somente Visualização:** Colunas principais, `x-status-badge`, botão de visualização de detalhe (`show` ou modal) e menu de ações do registro.

## Filtros Avançados (`method="GET"`)

| Parâmetro (`name`) | Rótulo | Tipo | Origem / Valores |
| --- | --- | --- | --- |
| `entidade_id` | Entidade / CNPJ | `select` | Entidades permitidas ao usuário |
| `perApur` | Período de Apuração | `month` / `text` (`YYYY-MM`) | Livre |
| `status` | Status | `select` | Constantes de `BaseModel` |

## Botões de Ações (`method="POST"` + `@csrf`)

| Botão | Escopo | Rota / Ação | Perfil / Condição | Exige Modal de Confirmação? |
| --- | --- | --- | --- | :---: |
| `Reenviar Selecionados` | Lote / Linha | `POST /...` | `auth:web` + status com erro/rejeitado | Sim |
| `Consultar Retorno RFB` | Linha | `POST /...` | `auth:web` + possui `id_lote` | Não (ou Sim) |
| `Ação Administrativa` | Global | `POST /...` | Somente `isAdmin` | Sim (com alerta de impacto) |

## Textos da interface

* **Título:** `"Nome da Tela"`
* **Descrição:** `"Consulta somente visualização com filtros avançados e execução controlada por ações."`
* **Estado vazio:** `"Nenhum registro encontrado para os filtros informados."`
* **Botão filtrar / limpar:** `"Aplicar filtros"` / `"Limpar filtros"`
* **Mensagens de retorno (flash):**
  * Sucesso: `"Ação executada com sucesso."`
  * Sem permissão (403): `"Você não possui permissão para executar esta ação."`
  * Sessão expirada (401/419): `"Sua sessão expirou. Faça login novamente."`
  * Erro de servidor (5xx): `"Não foi possível concluir a ação agora. Tente novamente em instantes."`

## Estados

* **Padrão (com dados):** Tabela paginada (`withQueryString()`), KPIs e ações habilitadas conforme perfil/status.
* **Vazio:** Mensagem de estado vazio + botão para limpar filtros (quando houver filtros ativos).
* **Ação em andamento:** Botão de confirmação no modal desabilitado exibindo indicador de processamento.
* **Sucesso / Erro:** Alerta no topo da página (`aria-live="polite"`) após redirect com flash message.
* **Sem permissão (403):** Ação oculta na UI e tela/alerta de acesso negado sem encerrar a sessão.

## Responsividade

* **Desktop (`md` e acima):** Sidebar fixa à esquerda, barra de ações horizontal, filtros em grid de 3–4 colunas, tabela completa.
* **Mobile (abaixo de `md`):** Sidebar em drawer, filtros colapsados por padrão, KPIs em 2 colunas, tabela com scroll horizontal ou cards empilhados.

## Acessibilidade

* Todos os filtros com `<label for="...">` explícito.
* Badges de status nunca dependem apenas de cor (sempre exibem rótulo textual legível).
* Modais de confirmação e visualizadores de XML/JSON/Logs com foco preso (`focus trap`), fechamento por `Escape` e retorno do foco ao botão acionador.
* Alertas de feedback com `role="status"` / `aria-live="polite"`.

## Tokens usados

* Cores: `--color-bg`, `--color-surface`, `--color-text`, `--color-text-muted`, `--color-border`, `--color-primary`, `--color-primary-hover`, `--color-success`, `--color-warning`, `--color-danger` (somente tokens semânticos existentes em `design/tokens.md` e `public/css/tokens.css`).
* Espaçamentos: `--spacing-2`, `--spacing-4`, `--spacing-6`, `--spacing-8`.
* Tipografia: `--font-size-sm`, `--font-size-base`, `--font-size-xl`, `--font-weight-semibold`.
