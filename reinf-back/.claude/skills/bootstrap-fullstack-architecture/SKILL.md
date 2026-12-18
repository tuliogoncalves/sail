---
name: bootstrap-fullstack-architecture
description: >-
  Use this skill to bootstrap or structure the Laravel MVC web panel (Blade +
  web session authentication) inside the existing EFD-Reinf motor repository
  (Laravel 8.54 / PHP 8.2 / MySQL / Supervisor), sharing App\Services and
  App\Models with the existing JWT API (V1), without adding Node.js to the
  Docker/CI pipeline, and preparing the generic design/ reference (status
  "awaiting design") before product screens are built.
---

# Bootstrap Web Architecture — Monólito Laravel MVC (EFD-Reinf Motor)

Guia para estruturar a base do **Painel Web (Blade + Sessão `web`)** dentro do monólito Laravel existente (`PHP 8.2` / `Laravel 8.54` / `MySQL` / `Supervisor`), preservando integralmente a API REST `V1` (JWT) e o pipeline Docker/CI-CD atual.

Referência arquitetural e de domínio do projeto: [`docs/proposta-arquitetura-e-telas-design.md`](../../../docs/proposta-arquitetura-e-telas-design.md).

### O que o bootstrap entrega (e o que não entrega)

O painel nasce em **três fases**, e esta skill cobre a primeira:

| Fase | Quem conduz | Resultado |
| --- | --- | --- |
| **1. Bootstrap** (esta skill) | Desenvolvimento | Estrutura de pastas `Controllers/Web`, `Requests/Web`, `Policies`, middlewares de perfil (`EnsureUserIsAdmin`), layouts base (`guest.blade.php`, `app.blade.php`), `public/css/tokens.css` provisório, rotas base em `routes/web.php`, estrutura de `design/` com status `"Aguardando design"` e infraestrutura de observabilidade/heartbeat de crons. |
| **2. Design** | Designer / Claude Design + produto | `design/handoff/` e/ou `design/*.md` preenchidos com base em `docs/proposta-arquitetura-e-telas-design.md`; status `"Aprovado"`. |
| **3. Funcionalidades** | skills `frontend-evolution` e `backend-evolution` | Telas (Login, Monitoramento, R-1000, R-2000, R-4000, Transmissão) e ações operacionais, seguindo o design aprovado. |

**O bootstrap não cria telas de produto** nem inventa identidade visual: prepara o *plumbing* Laravel MVC e a referência `design/` para que a fase de design ocorra antes da codificação das telas.

---

## 0. Regras Inegociáveis do Projeto

1. **Monólito Laravel MVC sem Node.js no deploy:** o `Dockerfile` e o `Dockerfile_prod.nginx` não executam build Node/npm. O frontend do painel usa **Blade + CSS estático (`public/css/tokens.css`, `public/css/app.css`) + JS leve** (ex.: Alpine.js/JS vanilla estático em `public/js/`), mantendo zero impacto no `.gitlab-ci.yml`.
2. **Separação de guards e reuso de Services:**
   * API externa (`routes/api.php`, `Controllers/V1/*`) mantém autenticação **JWT (`jwt.verify` / guard `api`)** intacta.
   * Painel Web (`routes/web.php`, `Controllers/Web/*`) usa autenticação de **Sessão (`guard: web`) + CSRF**.
   * Ambos compartilham a mesma camada **`App\Services\*`** e **`App\Models\*`**.
3. **Proibido usar `users.remember_token` ("Lembrar-me"):** no model `App\Models\User`, a coluna `remember_token` tem uso legado para senha de certificado de UG. `Auth::guard('web')->attempt($credentials, false)` deve **sempre** passar `false`, e a tela de login **não pode** conter checkbox "Lembrar-me".
4. **Telas somente visualização + alterações apenas via Botões de Ações:**
   * Telas de módulos fiscais e transmissão são **estritamente read-only** com **filtros avançados**.
   * Toda alteração de estado acontece exclusivamente por **botões na Área de Ações** (endpoints `POST` protegidos por CSRF, validação de perfil/status e modal de confirmação).
5. **Banco MySQL existente e nenhum segredo versionado:** não altere credenciais de produção nem introduza SQLite. Respeite as tabelas existentes (`entidades`, `certificados_digitais`, `r1000`, `r1070`, `r2010`–`r2099`, `r4010`–`r4099`, `transmissao`, `entidades_transmissao`, `historico_transmissao`, `jobs`, `failed_jobs`, `habilita_producao`).
6. **Segurança e proxy reverso (Traefik):**
   * Validar `status` ativo do usuário no login (não apenas e-mail/senha).
   * Aplicar `throttle` na rota `POST /login` contra força bruta.
   * Garantir `TrustProxies` e `APP_URL` compatíveis com HTTPS atrás do Traefik (`d0670-prd-barramento.yml`).
   * Com `replicas: 1`, `SESSION_DRIVER=file` funciona; caso escale para >1 réplica no futuro, migrar `SESSION_DRIVER` para `database` ou `redis`.

---

## 1. Estrutura Canônica do Painel Web no Repositório

```text
app/
├── Http/
│   ├── Controllers/
│   │   ├── V1/                      # API REST existente (JWT) — intocada
│   │   └── Web/                     # Controllers do Painel Web (Sessão)
│   │       ├── AuthController.php
│   │       ├── DashboardController.php
│   │       ├── MonitoramentoController.php
│   │       ├── TransmissaoController.php
│   │       ├── SerieR1000Controller.php
│   │       ├── SerieR2000Controller.php
│   │       └── SerieR4000Controller.php
│   ├── Middleware/
│   │   └── EnsureUserIsAdmin.php    # Autorização via User::isAdmin()
│   └── Requests/
│       └── Web/                     # FormRequests de login, filtros e ações
├── Policies/                        # Autorização por perfil e entidades vinculadas
├── Services/                        # Camada compartilhada entre API (V1) e Web
└── Models/                          # Camada compartilhada entre API (V1) e Web

public/
├── css/
│   ├── tokens.css                   # Tokens CSS semânticos sincronizados com design/tokens.md
│   └── app.css                      # Estilos base do painel usando apenas tokens
└── js/                              # Scripts leves (modais, filtros, auto-refresh)

resources/views/
├── layouts/
│   ├── guest.blade.php              # Layout de autenticação (Login)
│   └── app.blade.php                # Layout autenticado (sidebar, topbar, ambiente RFB, alertas)
├── auth/
│   └── login.blade.php
├── components/
│   ├── filter-bar.blade.php         # Barra de filtros avançados reutilizável
│   ├── action-bar.blade.php         # Área padronizada de botões de ações
│   ├── status-badge.blade.php       # Badges padronizadas de status/situação (BaseModel)
│   └── confirm-modal.blade.php      # Modal padrão de confirmação de ações críticas
├── monitoramento/
├── transmissao/
├── r1000/
├── r2000/
└── r4000/

routes/
└── web.php                          # Grupo guest (/login) + grupo auth:web (telas e ações)

design/
├── README.md                        # Status da fase, precedência, regras, restrições, índice
├── tokens.md                        # Contrato de tokens semânticos
├── componentes.md                   # Anatomia e estados dos componentes
├── handoff/README.md                # Destino do bundle do Claude Design / designer
└── telas/                           # Specs das 7 telas (docs/proposta-arquitetura-e-telas-design.md)
```

---

## 2. Passo a Passo do Bootstrap

### Passo 1 — Autenticação Web e Middlewares
1. Em `routes/web.php`:
   * Grupo `guest`: `GET /login` (`->name('login')`, já esperado por `app/Http/Middleware/Authenticate.php`) e `POST /login` com middleware `throttle:5,1`.
   * Grupo `auth:web`: `POST /logout`, rota inicial `/` (redirecionando para o Painel de Monitoramento) e grupos de rotas para `monitoramento`, `r1000`, `r2000`, `r4000` e `transmissao`.
2. Em `AuthController`:
   * Autenticar com `Auth::guard('web')->attempt(['email' => ..., 'password' => ..., 'status' => true], false)` (sempre `$remember = false`).
   * Regenerar sessão no login (`$request->session()->regenerate()`) e invalidar + regenerar token CSRF no logout.
3. Registrar `EnsureUserIsAdmin` em `app/Http/Kernel.php` (`$routeMiddleware['admin']`) retornando `403` quando `!$request->user()?->isAdmin()` (sem encerrar a sessão).

### Passo 2 — Layouts e Tokens Base
1. Criar `public/css/tokens.css` com tokens provisórios neutros (escala bruta + tokens semânticos) espelhando `design/tokens.md`.
2. Criar `resources/views/layouts/guest.blade.php` e `resources/views/layouts/app.blade.php` carregando `tokens.css` e `app.css` via `asset()`, com meta tag `csrf-token` e bloco de flash messages (`success`, `error`, `warning`).
3. Não criar telas de produto antes da fase de design; manter apenas uma view técnica provisória se necessário.

### Passo 3 — Estrutura de `design/`
1. Criar `design/README.md` com:
   * **Status**: `Aguardando design`
   * **Fonte funcional**: `docs/proposta-arquitetura-e-telas-design.md`
   * **Precedência**: `design/handoff/` > `design/README.md` > `design/tokens.md` / `componentes.md` / `telas/*.md`
   * **Restrições do projeto**: sem "Lembrar-me" no login; telas somente visualização; filtros avançados obrigatórios; alterações somente via Área de Botões de Ações; sem dependência de build Node.js no Docker.
2. Criar `design/tokens.md`, `design/componentes.md`, `design/handoff/README.md` e `design/telas/README.md`.

### Passo 4 — Base de Monitoramento de Crons (Opcional no Bootstrap)
1. Prever mecanismo leve de heartbeat (cache ou tabela `cron_executions`) para registrar início, fim e status dos 6 crons do `app/Console/Kernel.php` (Séries 2000 e 4000), alimentando os cards do Painel de Monitoramento.

---

## 3. Checklist do Bootstrap

- [ ] `routes/web.php` possui `GET /login` nomeada `login`, `POST /login` com `throttle`, `POST /logout` e grupo `auth:web`.
- [ ] Login valida `status` ativo do usuário e nunca usa `remember = true` (`users.remember_token` preservado).
- [ ] Middleware `admin` (`EnsureUserIsAdmin`) registrado em `app/Http/Kernel.php` retornando `403` sem encerrar sessão.
- [ ] API `V1` (`/api/v1/*`) e JWT (`JwtAuthController` / `JwtMiddleware`) continuam intactos e testados.
- [ ] `public/css/tokens.css` e layouts base criados sem introduzir Node.js no `Dockerfile` ou `.gitlab-ci.yml`.
- [ ] Estrutura `design/` criada com status `"Aguardando design"` e referência a `docs/proposta-arquitetura-e-telas-design.md`.
- [ ] Testes PHPUnit básicos de autenticação Web (`login`, `logout`, usuário inativo, proteção `auth:web`, `403` admin) passando.
