---
name: frontend-evolution
description: >-
  Use this skill when creating or modifying Laravel Blade screens, layouts,
  reusable Blade components, CSS tokens, or lightweight JS interactions in the
  EFD-Reinf motor web panel (resources/views and public/css), ensuring strict
  adherence to the design reference (design/handoff takes precedence over
  design/README.md, tokens.md, componentes.md and telas/*.md), semantic-only CSS
  tokens, read-only data views with advanced filters, action-only mutations via
  dedicated Action Bars with confirmation modals, no "Remember Me" on login,
  accessibility, and PHPUnit Feature tests.
---

# Frontend Evolution Guide (Laravel Blade + Spec-Driven UI — EFD-Reinf Motor)

Orienta a evolução da camada visual e da experiência do usuário do **Painel Web EFD-Reinf** em **Laravel Blade (`resources/views/`)** e CSS baseado em tokens (`public/css/tokens.css`), sem introduzir build Node.js no pipeline Docker.

Referências obrigatórias:
* Estrutura funcional, tabelas e monitoramento: [`docs/proposta-arquitetura-e-telas-design.md`](../../../docs/proposta-arquitetura-e-telas-design.md)
* Bootstrap da base Web: skill `bootstrap-fullstack-architecture`

---

## 1. Regras de Ouro

1. **Hierarquia das fontes de design (nesta ordem):**
   1. **`design/handoff/`** — bundle exportado pelo Claude Design / designer. Se existir, é a **fonte da verdade visual** e prevalece sobre qualquer arquivo de `design/`.
   2. **`design/README.md`** — propósito, status, precedência e restrições do projeto.
   3. **`design/tokens.md`, `design/componentes.md`, `design/telas/*.md`** — referência usada quando não há handoff.
   4. **`docs/proposta-arquitetura-e-telas-design.md`** — fonte canônica de tabelas, campos, crons e regras operacionais do motor.

   Divergência entre handoff e `design/` se resolve **a favor do handoff**, atualizando `design/` **antes** de codificar — exceto quando contrariar restrições técnicas/legais do motor (como o bloqueio do "Lembrar-me" ou a regra de telas somente visualização), caso em que deve ser registrada em `design/README.md`.
2. **Spec-Driven First:** nenhuma tela nova é codificada sem `design/telas/<numero>-<nome>.md` criado/atualizado. Cores, espaçamentos, textos, estados e responsividade vêm da referência; **nada é inventado na implementação**.
3. **Tokens semânticos estritos (`public/css/tokens.css`):**
   * Proibido hexadecimais, pixels arbitrários ou `style="..."` inline em views Blade.
   * Componentes e telas usam **apenas tokens semânticos** (`var(--color-bg)`, `var(--color-surface)`, `var(--color-text)`, `var(--spacing-4)`, `var(--radius-md)`).
   * A escala bruta (`--color-gray-*`, `--color-primary-*`) existe somente para definir os semânticos em `public/css/tokens.css`.
4. **Telas de módulos são estritamente Somente Visualização (Read-Only):**
   * As telas de **R-1000, R-2000, R-4000, Transmissão e Monitoramento** não podem ter formulários livres de criação/edição de eventos fiscais.
   * Dados são exibidos em cards de KPI, tabelas paginadas e telas/modais de detalhe (incluindo tabelas filhas, XML de envio, TX2 e retorno RFB).
5. **Filtros Avançados obrigatórios em toda listagem:**
   * Toda tela de listagem usa o componente reutilizável `x-filter-bar` com formulário `method="GET"`, preservando filtros na URL (`query string`) e na paginação (`$items->withQueryString()`), com contador de filtros ativos e botão "Limpar filtros".
6. **Alterações somente pela Área de Botões de Ações:**
   * Toda mutação de estado ocorre exclusivamente pelos botões da **Área de Ações** (`x-action-bar` na barra superior/contextual e/ou ações por linha).
   * Cada ação dispara um formulário `method="POST"` com `@csrf` (e `@method(...)` se aplicável).
   * Toda ação crítica exige **modal de confirmação** (`x-confirm-modal`) descrevendo o impacto (e coletando parâmetros específicos da ação, quando houver), com botão desabilitado durante o envio e flash message clara no retorno.
   * Botões restritos a `isAdmin` ou incompatíveis com o `status` atual do registro devem respeitar a autorização no Blade (`@can` / `@if(auth()->user()->isAdmin())`) — lembrando que a validação real continua obrigatória no backend.
7. **Login sem "Lembrar-me":**
   * A tela `resources/views/auth/login.blade.php` contém apenas E-mail, Senha e botão Entrar. **Nunca** inclua checkbox "Lembrar-me" (proteção à coluna legada `users.remember_token`).
8. **Tratamento de sessão, permissão e erros:**
   * **Sessão expirada (401 / 419 CSRF)**: redireciona para `route('login')` com mensagem clara de sessão expirada.
   * **Acesso negado (403)**: exibe tela/estado de acesso negado da spec **sem encerrar a sessão** do usuário.
   * **Rate limit (429)**: mensagem amigável orientando aguardar antes de tentar novamente.
   * **Erro 5xx**: página de erro amigável sem expor stack trace ou dados internos.
9. **Zero build Node obrigatório:** não introduza dependências que exijam `npm run build` no `Dockerfile`. Use Blade + CSS estático em `public/css/` + JS leve estático em `public/js/`.
10. **Acessibilidade:** rótulos `<label for="...">` associados, mensagens de erro com `aria-describedby` e `aria-live="polite"`, foco no primeiro campo com erro, modais operáveis por teclado (`Tab`/`Escape`) e contraste WCAG AA.
11. **API `V1` intocável — usar o disponível ou criar no canal Web:**
    * Demandas de tela ou UX do Painel Web **nunca** devem alterar a estrutura, rotas, controllers, validações ou contratos de resposta da API REST `V1` (`routes/api.php`, `routes/_routes/api/v1/*`, `App\Http\Controllers\V1\*`).
    * O frontend deve consumir o que já existe disponível (`routes/web.php`, `App\Services\<Dominio>\*`, `App\Models\*`) na medida do possível; quando precisar de algo específico que ainda não exista, deve-se criar recursos próprios no canal Web (`routes/web.php`, `App\Http\Controllers\Web\*`, `App\Http\Requests\Web\*`, `App\Services\Web\*`) sem modificar a API `V1`.

---

## 2. Fluxo Passo a Passo

### Passo 0 — Ler as fontes de design
1. **Verifique o status em `design/README.md`:**
   * **"Aguardando design"** ou **"Em design"**: **não implemente telas de produto.** Avise o usuário e ofereça reconciliar `design/handoff/` ou conduzir a fase de design primeiro (só siga sobre design provisório se o usuário pedir explicitamente, registrando isso no `design/README.md`).
   * **"Aprovado"**: siga o fluxo normal.
2. Se houver bundle em `design/handoff/`, execute/verifique a reconciliação (skill `design-handoff-sync`) antes de codificar.
3. Leia `design/README.md`, `design/tokens.md`, `design/componentes.md` e a spec da tela em `design/telas/<numero>-<nome>.md`.

### Passo 1 — Especificação em `design/telas/`
1. Copie [screen-spec-template.md](./resources/screen-spec-template.md) para `design/telas/<numero>-<nome>.md`.
2. Desenhe wireframes (desktop e mobile) seguindo o padrão do painel:
   * Cabeçalho + Indicador de Ambiente RFB
   * **Área de Botões de Ações**
   * **Filtros Avançados**
   * **Cards de Resumo / KPIs**
   * **Tabela Somente Visualização** (+ Detalhe / Sub-tabelas)
3. Liste exatamente os **filtros**, os **botões de ação** (com permissão e confirmação), os **estados** (vazio, carregando, erro, sucesso, sem permissão) e os **tokens semânticos** usados.
4. Registre a tela no índice do `design/README.md`.

### Passo 2 — Componentes Blade Reutilizáveis (`resources/views/components/`)
Antes de criar markup duplicado nas telas, padronize em componentes Blade:
* `filter-bar.blade.php`: área colapsável de filtros avançados, contador de filtros ativos e botão "Limpar".
* `action-bar.blade.php`: barra padronizada de botões de ações com hierarquia visual (primária, secundária, destrutiva).
* `status-badge.blade.php`: mapeamento consistente dos status de `BaseModel` (`processado`, `rejeitado`, `enviar`, `consultar_evento`, `aguardando`, `executando`, `erro`, `transmitindo`, `concluido`, etc.).
* `confirm-modal.blade.php`: modal acessível para confirmação de ações críticas.
* `code-viewer-modal.blade.php`: modal somente leitura para visualizar `xml_envio`, `script` (TX2), `resposta` RFB, `payload`/`exception` de `failed_jobs` e logs de cron (com botão copiar).

Documente novos componentes em `design/componentes.md` e estilos usando apenas tokens em `public/css/app.css`.

### Passo 3 — Views da Tela (`resources/views/<modulo>/`)
1. Estenda `@extends('layouts.app')` (ou `layouts.guest` para login).
2. Exiba o título, breadcrumb e indicador do ambiente RFB (`Produção` / `Produção Restrita`).
3. Renderize a **Área de Botões de Ações** (cada ação ligada ao seu `POST` + `@csrf` ou modal de confirmação).
4. Renderize os **Filtros Avançados** com `old()` / `request()` preservando os valores selecionados.
5. Renderize a tabela **somente visualização** com estado vazio amigável e paginação (`{{ $registros->links() }}`).
6. Para telas de detalhe (`show.blade.php`), organize as sub-tabelas em abas ou seções claras (ex.: R-2010 → NFs → Serviços e Processos; R-4010/R-4020 → Naturezas `ide_pgto` → Pagamentos `info_pgto`; Transmissão → XML/TX2/Resposta RFB).

### Passo 4 — Testes Feature (`tests/Feature/Web/`)
Para toda tela nova ou alterada, crie/atualize testes PHPUnit Feature cobrindo:
1. Acesso não autenticado redireciona para `route('login')`.
2. Acesso autenticado retorna `200` e exibe cabeçalho, filtros avançados e tabela read-only (sem inputs de edição livre de evento).
3. Combinação de filtros avançados filtra corretamente e mantém parâmetros na paginação.
4. Botões de ação restritos a admin não aparecem para usuário comum e retornam `403` se chamados diretamente (mantendo a sessão ativa).
5. Ação `POST` válida executa o Service e redireciona com flash message de sucesso.
6. Login: credenciais válidas, inválidas, usuário inativo (`status = false`), rate limit (`429`) e confirmação de que `remember_token` permanece inalterado.

---

## 3. Checklist

- [ ] Status do `design/README.md` é `"Aprovado"` (ou autorização explícita registrada no README).
- [ ] `design/handoff/` verificado e reconciliado com `design/` antes do código.
- [ ] Tela fiel à spec `design/telas/<numero>-<nome>.md` (desktop e mobile) e registrada no índice do `design/README.md`.
- [ ] Apenas tokens **semânticos** de `public/css/tokens.css`; nenhum estilo inline, hexadecimal ou pixel arbitrário.
- [ ] Tela de módulo é **somente visualização** (sem formulário de edição livre de eventos).
- [ ] **Filtros avançados** presentes via `GET`, preservados na URL e paginação, com opção de limpar.
- [ ] **Área de Botões de Ações** presente; toda mutação ocorre via `POST` + `@csrf` com modal de confirmação em ações críticas.
- [ ] Tela de login **não** possui checkbox "Lembrar-me".
- [ ] `403` exibe acesso negado sem encerrar sessão; `401`/`419` redireciona para `login`.
- [ ] Acessibilidade conferida (labels, `aria-live`, teclado nos modais e filtros).
- [ ] Nenhum passo de build Node.js adicionado ao Docker; testes PHPUnit Feature passam.
- [ ] Nenhuma alteração feita na estrutura da API `V1` para atender o frontend (reutilizou o que já existe disponível ou criou recursos próprios no canal Web).
