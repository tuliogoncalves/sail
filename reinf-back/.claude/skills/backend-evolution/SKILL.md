---
name: backend-evolution
description: >-
  Use this skill when adding or modifying backend features or evolving the
  EFD-Reinf transmission motor itself — controllers (API V1 JWT and Web Panel
  session), FormRequests, Policies, shared Services, sped-efdreinf event
  builders/XML transmission/consultation, SPF sync, digital certificates (mTLS),
  Eloquent models, MySQL migrations, Artisan crons, or queued jobs in Laravel
  8.54 / PHP 8.2 — ensuring shared domain Services across Crons/API/Web,
  read-only advanced filtering, action-only state mutations, RBAC via
  User::isAdmin() and entidades(), and PHPUnit tests.
---

# Backend Evolution Guide (Laravel 8.54 + PHP 8.2 — EFD-Reinf Motor)

Regras e passo a passo obrigatórios para evoluir o backend Laravel do motor EFD-Reinf — tanto nos endpoints da **API REST (`V1`, JWT)** quanto nos controllers do **Painel Web (`Web`, Sessão)** — mantendo regras de negócio centralizadas em `App\Services\*`, segurança e compatibilidade com as séries R-1000, R-2000, R-4000, Transmissão e Monitoramento.

Referência de domínio, tabelas e crons: [`docs/proposta-arquitetura-e-telas-design.md`](../../../docs/proposta-arquitetura-e-telas-design.md).

---

## 1. Regras Fundamentais

1. **Controllers finos e separados por canal:**
   * `App\Http\Controllers\V1\*`: API REST autenticada via `jwt.verify` (`guard: api`).
   * `App\Http\Controllers\Web\*`: Painel Web autenticado via `auth:web` (`guard: web`, sessão + CSRF).
   * Controllers apenas validam entrada (`FormRequest`), checam autorização (`Policy`/middleware), delegam para `App\Services\*` e retornam `JsonResponse` (API) ou `View`/`RedirectResponse` (Web). Zero regra de negócio no controller.
2. **Camada de `Services` compartilhada (Motor vs Painel Web):**
   * **Services de domínio e operação do motor** (transmissão, consulta RFB, sincronização SPF, fechamento/reabertura, certificados, gestão de `habilita_producao`, reprocessamento de `failed_jobs`, liberação de `entidades_transmissao`) vivem em **`App\Services\<Dominio>\*`** (ex.: `Transmitir`, `Certificados`, `Entidades`, `Sincronizar`, `Transmissao`, `Gestao`) e devem ser chamáveis de forma agnóstica por **Crons, API `V1` e Painel `Web`** (seguindo o padrão de `CertificadoDigitalController` → `CertificadoDigitalService`).
   * **`App\Services\Web\*`** fica reservado a serviços de **consulta/leitura e apresentação exclusivos do Painel Web** (`*ConsultaService`, `MonitoramentoService`, `StatusPresenter`, `Formato`). Nunca duplique regra de mutação do motor dentro de `App\Services\Web\*`.
3. **API `V1` intocável para demandas do Painel Web:**
   * **Nunca** altere a estrutura da API `V1` (`routes/api.php`, `routes/_routes/api/v1/*`, `App\Http\Controllers\V1\*`, FormRequests, validações ou contratos/payloads JSON da `V1`) para atender necessidades do frontend (Painel Web).
   * O Painel Web deve **reutilizar o que já existe disponível** em `App\Services\<Dominio>\*`, `App\Models\*` e nas rotas/serviços Web existentes na medida do possível.
   * Quando o frontend precisar de dados, filtros, agregações ou fluxos ainda não existentes, **crie recursos dedicados no canal Web** (`routes/web.php`, `App\Http\Controllers\Web\*`, `App\Http\Requests\Web\*`, `App\Services\Web\*`) — ou métodos/Services aditivos em `App\Services\<Dominio>\*` sem modificar o comportamento nem a estrutura dos endpoints da API `V1`.
4. **Telas de consulta são somente leitura; mutações apenas via Ações:**
   * Endpoints `GET` do painel web servem exclusivamente para **listagem com filtros avançados** e **visualização de detalhe** (incluindo sub-tabelas, XML de envio, TX2 e retorno RFB).
   * Toda alteração de estado (reenviar transmissão, forçar consulta de protocolo, sincronizar unidade/notas/R-4010/R-4020, solicitar fechamento/reabertura, pausar/retomar motor, liberar entidade travada, reprocessar `failed_jobs`, sincronizar certificados) deve ser um endpoint explícito **`POST`** (ou `DELETE` quando aplicável) acionado pelos **Botões de Ações**, protegido por CSRF, validado por `FormRequest`, verificado quanto ao `status`/`situacao` atual (`BaseModel`) e registrado em log.
5. **Segurança e Autorização:**
   * **Nunca usar `remember = true` no login Web**: `users.remember_token` tem uso legado para senha de certificado de UG.
   * **Validar `status` do usuário** na autenticação e aplicar `throttle` em rotas sensíveis (`POST /login`).
   * **RBAC e escopo por Entidade**: ações administrativas globais (ex.: pausar/retomar `habilita_producao`, liberar `entidades_transmissao`, alterar data de corte, remover contribuinte, gerenciar `failed_jobs`) exigem `User::isAdmin()` (`middleware('admin')` / `Policy`). Usuários não-admin devem ter consultas e ações filtradas pelas entidades vinculadas (`$user->entidades()`).
   * Diferencie **401** (não autenticado — no Web redireciona para `route('login')`), **403** (autenticado sem permissão — nunca destrói sessão) e **404** (registro inexistente ou fora do escopo da entidade).
6. **Performance nas consultas com filtros avançados:**
   * Sempre usar paginação (`paginate()` + `->withQueryString()`), `select()` enxuto nas listagens e **eager loading** (`with(['entidade', ...])`) para evitar N+1 nas hierarquias:
     * **R-1000**: `r1000`, `r1070` → `entidade`
     * **R-2000**: `r2010` → `entidade`, `nfs.servicos`, `procPrev`, `prevAdic`; `r2098`, `r2099` (e `r2020`–`r2060`)
     * **R-4000**: `r4010`/`r4020` → `entidade`, `idePgto.infoPgto`; `r4098`, `r4099`
     * **Transmissão**: `transmissao`, `entidades_transmissao`, `historico_transmissao`
   * Não carregar colunas pesadas (`xml_envio`, `script`, `resposta`, `tx2`, `retorno`) nas listagens; carregue-as apenas na tela/modal de detalhe.
7. **Evolução do Motor de Transmissão EFD-Reinf (`sped-efdreinf`, Crons, SPF e Certificados):**
   * **Fluxo único de transmissão via `scriptpage/sped-efdreinf`**: o envio e a consulta à Receita Federal passam exclusivamente por `App\Services\Transmitir\EnviarEventosSpedEfdReinfService` e `App\Services\Transmitir\ConsultarEventosSpedEfdReinfService` (o fluxo legado TX2/duplo fluxo foi removido — não reintroduza código TX2).
   * **Builders de eventos e retorno RFB**: novos eventos ou atualizações de layout EFD-Reinf devem seguir o padrão em `app/Services/Transmitir/assets/R*_Evt*.php` + `ConfiguracaoEvt` + `EfdReinfToolsCaptureRequest`, com parsing de retorno em `app/Templates/EventoTransmissao/*` e `app/Services/xmlRetorno/*`. Sempre persistir `xml_envio`, `resposta` (em `transmissao`) e registrar auditoria em `historico_transmissao`.
   * **Respeito a limites da RFB e chave global**: respeite `config('sistema.delay_envio_receita_ms')` (`DELAY_ENVIO_RECEITA_MS`), `config('sistema.delay_consulta_receita_ms')` (`DELAY_CONSULTA_RECEITA_MS`) e o estado de `habilita_producao` antes de disparar envios.
   * **Máquina de estados, travas e crons**: preserve as constantes de `BaseModel`, a sequência rígida por entidade (`R1000 → R2098/R4098 → periódicos → R2099/R4099`), o controle de trava em `entidades_transmissao` (`transmitindo` → `concluido` por entidade/período/série) e o `withoutOverlapping(1440)` nos 6 crons em `app/Console/Kernel.php`. Ao adicionar heartbeat de crons ou novos workers, garanta compatibilidade com `docker/supervisor.conf` e leitura segura de logs (`storage/logs/enviar_2000.log`, `enviar_4000.log`, `schedule.log`, `worker.log`).
   * **Certificados digitais (mTLS) e integração SPF**: leitura de `.pfx` em `storage/app/certificados/<cnpj>/certificado.pfx` usando `CertificadoDigitalService` e `Crypt::decryptString($entity->senha)`, tratando `CertificateException`/`FileNotFoundException`/`DecryptException` sem expor senha ou binário do certificado. Evoluções de sincronização de origem seguem `app/Services/Sincronizar/*` e `app/Traits/ServiceApiSpf/*`.
8. **Banco MySQL e Migrations seguras:**
   * Nunca alterar/remover colunas em uso sem compatibilidade prévia. Crie índices para colunas frequentemente filtradas (`entidade_id`, `perApur`, `status`, `situacao`, `tipoEvento`, `id_lote`, `cpfBenef`/`cnpjBenef`, `cnpjPrestador`).
9. **Logs e Dados Sensíveis:**
   * Use `Log::info/warning/error` com contexto estruturado (`user_id`, `entidade_id`, `evento_id`, `acao`). **Nunca** registre senhas, `certificado`, `senha` de PFX, `remember_token` ou tokens JWT em logs.

---

## 2. Passo a Passo

### Passo 1 — Migration e Model (quando houver tabela/coluna nova)
1. Crie a migration com `php artisan make:migration <descricao_em_snake_case>`.
2. Defina índices adequados para os filtros avançados e chaves estrangeiras coerentes com o schema MySQL atual.
3. Atualize o Model em `app/Models/` (`$fillable`, `$casts`, relacionamentos e escopos de filtro reutilizáveis). Use as constantes de status/situação centralizadas em `App\Models\BaseModel`.

### Passo 2 — FormRequest (`app/Http/Requests/Web/` ou `app/Http/Requests/`)
* Crie FormRequests separados para:
  * **Filtros de listagem** (ex.: `FiltrarTransmissaoRequest`): valida tipos, formatos de `perApur` (`YYYY-MM`), datas, valores permitidos de `status`/`situacao`/`tipoEvento` e limite de paginação.
  * **Execução de ações** (ex.: `ReenviarTransmissaoRequest`, `ConsultarProtocoloActionRequest`): valida IDs alvo, parâmetros da ação e autorização (`authorize()`).

### Passo 3 — Service Compartilhado (`app/Services/<Modulo>/`)
* Concentre a query de listagem com filtros avançados (ex.: `listarComFiltros(array $filtros, User $user)`) e os métodos de ação (ex.: `reenviar(Transmissao $transmissao, User $user)`).
* Envolva mutações compostas em `DB::transaction(...)`.
* Valide transições de estado permitidas (ex.: só permitir reenvio se `status`/`situacao` for compatível com reenvio) lançando exceções de domínio claras (que o controller Web converte em flash message de erro e o controller V1 converte em HTTP 400/409/422).
* Para ações que disparam comandos Artisan (como `CertificadoDigitalCommand`), encapsule a chamada no Service e trate falhas sem vazar stack trace para o usuário.

### Passo 4 — Policy / Autorização (`app/Policies/`)
* Crie Policies para controlar quem pode visualizar registros de uma entidade e quem pode executar ações críticas (`isAdmin()` vs usuário da unidade).
* Registre em `App\Providers\AuthServiceProvider`.

### Passo 5 — Controller (`App\Http\Controllers\Web\*` ou `V1\*`)
Exemplo de controller Web (consulta read-only + ação):
```php
namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Http\Requests\Web\FiltrarTransmissaoRequest;
use App\Models\Transmissao\Transmissao;
use App\Services\Transmitir\TransmissaoConsultaService;
use Illuminate\Http\RedirectResponse;
use Illuminate\View\View;

class TransmissaoController extends Controller
{
    private TransmissaoConsultaService $service;

    public function __construct(TransmissaoConsultaService $service)
    {
        $this->middleware('auth:web');
        $this->service = $service;
    }

    public function index(FiltrarTransmissaoRequest $request): View
    {
        $filtros = $request->validated();
        $transmissoes = $this->service->listarComFiltros($filtros, $request->user());
        $resumo = $this->service->resumoPorStatus($filtros, $request->user());

        return view('transmissao.index', compact('transmissoes', 'resumo', 'filtros'));
    }

    public function show(Transmissao $transmissao): View
    {
        $this->authorize('view', $transmissao);
        return view('transmissao.show', compact('transmissao'));
    }

    public function reenviar(Transmissao $transmissao): RedirectResponse
    {
        $this->authorize('reenviar', $transmissao);
        $this->service->reenviar($transmissao, request()->user());

        return back()->with('success', 'Transmissão recolocada na fila para envio.');
    }
}
```

### Passo 6 — Rotas
* **Web**: `routes/web.php` dentro do grupo `middleware(['auth:web'])` (e `middleware(['admin'])` para ações administrativas globais), usando nomes semânticos (`transmissao.index`, `transmissao.show`, `transmissao.acoes.reenviar`).
* **API**: `routes/_routes/api/v1/_<modulo>.route.php` (incluído em `_v1.route.php`) com documentação Swagger (`@OA\*`) quando alterar ou criar endpoints `V1`.

### Passo 7 — Testes PHPUnit (`tests/Unit/` e `tests/Feature/`)
* **Unitários (`tests/Unit/`)**: regras de negócio nos Services (transições de status, ordenação de fila, cálculos/validações).
* **Feature (`tests/Feature/`)**:
  * Usuário não autenticado → redireciona para `route('login')` (Web) ou `401` (API).
  * Usuário sem permissão / não-admin em ação restrita → `403` (sem destruir sessão).
  * Listagem com filtros avançados retorna apenas registros esperados e pagina corretamente.
  * Ação `POST` valida CSRF, exige confirmação/parâmetros válidos, altera estado corretamente e retorna flash message.
  * Usuário não acessa registros de entidade não vinculada (`403`/`404`).

---

## 3. Checklist

- [ ] Regra de negócio/operação do motor centralizada em `App\Services\<Dominio>\*` (compartilhável entre Crons, `V1` e `Web`), deixando `App\Services\Web\*` apenas para leitura/apresentação do painel.
- [ ] Evoluções de envio/consulta usam exclusivamente o fluxo `sped-efdreinf` (`EnviarEventosSpedEfdReinfService` / `ConsultarEventosSpedEfdReinfService` e builders em `Transmitir/assets/`), gravando `xml_envio`, `resposta` e `historico_transmissao`, respeitando `DELAY_*_RECEITA_MS`, `habilita_producao`, `entidades_transmissao` e a ordem rígida dos crons.
- [ ] Entrada validada via `FormRequest`; autorização aplicada via `Policy` / `EnsureUserIsAdmin` e escopo `entidades()`.
- [ ] Listagens usam paginação (`withQueryString()`), eager loading e não carregam colunas `longText`/`mediumText` (`xml_envio`, `script`, `resposta`, `tx2`, `retorno`) na tabela principal.
- [ ] Nenhuma alteração de estado ocorre em rotas `GET`; todas as mutações passam por ações `POST` com CSRF e auditoria em log.
- [ ] `users.remember_token` nunca é tocado pela autenticação Web (`$remember = false`).
- [ ] Nenhum dado sensível (senha de usuário, senha de certificado PFX, conteúdo do certificado, token) aparece em logs ou views.
- [ ] Estrutura e contratos da API `V1` (`routes/api.php`, `Controllers/V1`, Requests e payloads JSON) não foram alterados para atender demandas do Painel Web; necessidades exclusivas do front reutilizam o que existe disponível ou criam recursos próprios no canal Web.
- [ ] Testes PHPUnit (`./vendor/bin/phpunit`) passam cobrindo caminho feliz, filtros, 401/403 e ações.
