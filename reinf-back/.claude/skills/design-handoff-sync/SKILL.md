---
name: design-handoff-sync
description: >-
  Use this skill when updating or synchronizing the Claude Design handoff bundle
  in design/handoff/ from `Canonical URL`, reconciling design/README.md,
  design/tokens.md, design/componentes.md, design/telas/*.md, and
  public/css/tokens.css in the Laravel MVC EFD-Reinf motor project before any
  frontend or backend code changes.
---

# Design Handoff Sync (Claude Design → `design/handoff` — EFD-Reinf Motor)

Guia para baixar, atualizar e reconciliar o bundle de handoff do **Claude Design** (ou do designer) em `design/handoff/` e propagar as alterações para a referência de design (`design/`) e para os tokens CSS do painel Laravel (`public/css/tokens.css`), mantendo a precedência das fontes e o fluxo *Spec-Driven UI*.

As regras de implementação continuam nas skills `frontend-evolution` (Blade/CSS) e `backend-evolution` (Laravel/Services/MySQL), tendo como base funcional [`docs/proposta-arquitetura-e-telas-design.md`](../../../docs/proposta-arquitetura-e-telas-design.md).

### Fonte canônica do handoff

| Item | Valor |
| --- | --- |
| **Artifact URL** | `https://claude.ai/code/artifact/55806408-7293-4316-b5a8-93bc1bf4e13f` |
| **Pasta de destino** | `design/handoff/` |
| **Referência derivada** | `design/README.md`, `design/tokens.md`, `design/componentes.md`, `design/telas/*.md` |
| **Tokens em código** | `public/css/tokens.css` |
| **Referência funcional / tabelas** | `docs/proposta-arquitetura-e-telas-design.md` |

> Se o usuário informar outra URL de artifact do Claude Design (ou um arquivo/pasta local já exportado), use a fonte informada na chamada mantendo exatamente o mesmo fluxo.

---

## 1. Regras Fundamentais

1. **Precedência das fontes:** `design/handoff/` é a fonte da verdade visual e prevalece sobre `design/README.md`, `design/tokens.md`, `design/componentes.md` e `design/telas/*.md`. Divergências visuais se resolvem a favor do handoff, atualizando os arquivos de `design/` **antes** de alterar código de produto.
2. **Protótipos não são código de produção:** arquivos `*.dc.html` e `support.js` em `design/handoff/` são apenas referência visual e comportamental. **Nunca** copie HTML/JS deles diretamente para `resources/views/` ou `public/`.
3. **Acesso autenticado sem contornos:** URLs `https://claude.ai/code/artifact/...` podem exigir sessão autenticada. **Nunca** tente burlar login, CAPTCHA ou controles de acesso. Se o ambiente não conseguir baixar o artifact diretamente, pare e peça ao usuário para autenticar ou fornecer o pacote exportado localmente.
4. **Preservação do histórico:** inspecione o bundle em um diretório temporário e compare com `git diff` antes de consolidar. Não remova arquivos `HANDOFF-*.md` anteriores, `prompt.md` ou notas de decisões do projeto sem confirmar se foram substituídos.
5. **Regras de tokens mantidas:** todo token semântico novo ou alterado em `tokens.json` / `Design System.dc.html` deve refletir em `design/tokens.md` e `public/css/tokens.css` com o nome exato da CSS variable, mantendo a separação entre escala bruta e tokens semânticos e sem depender de build Node.js no Docker.
6. **Guardrails obrigatórios do motor EFD-Reinf:** durante a reconciliação, verifique se o handoff respeita as restrições críticas de [`docs/proposta-arquitetura-e-telas-design.md`](../../../docs/proposta-arquitetura-e-telas-design.md):
   * Login **sem** checkbox "Lembrar-me" (`users.remember_token` é campo legado de certificado).
   * Telas de módulos (`R-1000`, `R-2000`, `R-4000`, `Transmissão`, `Monitoramento`) **somente visualização**, com **filtros avançados** e alterações **exclusivamente pelos Botões de Ações**.
   * Campos e tabelas coerentes com o banco MySQL atual e os 6 crons do `Kernel.php`.
   * Se o handoff violar qualquer uma dessas regras, **não esconda**: documente na seção **Pendências e divergências do handoff** de `design/README.md` indicando que a regra técnica do motor prevalece até alinhamento com o design.
7. **Escopo separado de implementação:** esta skill atualiza `design/handoff/`, reconcilia `design/` e sincroniza `public/css/tokens.css`. Não implementa controllers, Services, migrations ou views Blade — após o sync, liste o impacto e siga com `bootstrap-fullstack-architecture` (se a base Web ainda não existir), `frontend-evolution` e/ou `backend-evolution`.

---

## 2. Passo a Passo

### Passo 0 — Mapear o estado atual
1. Verifique alterações pendentes em `design/` e `public/css/` (`git status --short -- design/ public/css/`).
2. Leia `design/README.md` (seções **Status**, **Restrições do projeto**, **Pendências e divergências do handoff** e **Índice**).
3. Liste os arquivos atuais em `design/handoff/` (`*.dc.html`, `HANDOFF-*.md`, `tokens.json`, `README.md`, `screenshots/`, `support.js`).

### Passo 1 — Obter o bundle do Claude Design
1. Use a URL canônica ou o caminho local informado pelo usuário.
2. Se o acesso retornar erro de autenticação/permissão ou exigir login/verificação humana, **pare imediatamente**, informe o bloqueio e peça ao usuário para fornecer o pacote exportado localmente.

### Passo 2 — Atualizar `design/handoff/` com segurança
1. Extraia ou copie o bundle primeiro para um diretório temporário e inspecione a árvore de arquivos.
2. Compare com `design/handoff/` atual:
   * Atualize os arquivos presentes no novo bundle.
   * Preserve arquivos históricos (`HANDOFF-*.md` anteriores, `prompt.md`) salvo substituição explícita.
   * Não grave `.zip`/`.tar.gz` ou arquivos temporários dentro de `design/handoff/`.
3. Execute `git status -- design/handoff` e `git diff --stat -- design/handoff`.

### Passo 3 — Reconciliar `design/` (Spec-Driven)
Leia os arquivos novos/alterados em `design/handoff/` e atualize:

1. **Tokens (`design/tokens.md` e `public/css/tokens.css`)**:
   * Atualize `design/tokens.md` e transcreva para `public/css/tokens.css` mantendo separação entre escala bruta e tokens semânticos.
2. **Componentes (`design/componentes.md`)**:
   * Atualize anatomia, variantes e estados dos componentes do painel (`filter-bar`, `action-bar`, `status-badge`, `confirm-modal`, `code-viewer-modal`, tabelas, cards de KPI e cards de crons).
3. **Specs de telas (`design/telas/<numero>-<nome>.md`)**:
   * Telas alteradas: atualize wireframes (desktop e mobile), filtros avançados, botões de ações, textos exatos em pt-BR, estados e tokens citados.
   * Telas novas: crie o próximo número livre a partir de `.claude/skills/frontend-evolution/resources/screen-spec-template.md`, cobrindo o mapa de telas de `docs/proposta-arquitetura-e-telas-design.md` (Login, Monitoramento, R-1000, R-2000, R-4000, Transmissões e Modais).
   * Deixe explícito em cada spec a rota em `routes/web.php`, o middleware (`guest`, `auth:web`, `admin`) e as tabelas do motor consultadas.
4. **Divergências com o motor**:
   * Registre na seção **Pendências e divergências do handoff** de `design/README.md` qualquer conflito com as regras do motor (ex.: "Lembrar-me" no login, edição livre de evento, campo inexistente nas tabelas atuais).

### Passo 4 — Atualizar `design/README.md`
1. Atualize a tabela **Status** (`Origem`, `Última atualização` em `AAAA-MM-DD`, e mudança para `"Aprovado"` quando o handoff estiver validado).
2. Adicione um resumo do handoff recebido (arquivos alterados, telas afetadas, impacto em `Controllers/Web`, `Services` e `views`, e pendências).
3. Atualize o **Índice** de telas e documentos.

### Passo 5 — Validar e reportar impacto
1. Confira o diff em `design/` e `public/css/` (`git status --short -- design/ public/css/`).
2. Se houver views/testes já existentes usando `public/css/tokens.css`, valide com `./vendor/bin/phpunit` (se o ambiente de teste estiver configurado) e verifique se não há CSS variable órfã.
3. Entregue ao usuário um resumo direto com:
   * Arquivos atualizados em `design/handoff/`;
   * Specs e documentos reconciliados em `design/`;
   * Tokens sincronizados em `public/css/tokens.css`;
   * Pendências/divergências registradas;
   * Próximos passos sugeridos (`bootstrap-fullstack-architecture`, `frontend-evolution` e/ou `backend-evolution`).

---

## 3. Checklist

- [ ] Bundle obtido da fonte informada pelo usuário, sem contornar autenticação.
- [ ] `design/handoff/` atualizado sem arquivos temporários/compactados e sem perda acidental de histórico.
- [ ] Nenhum trecho de `*.dc.html` ou `support.js` copiado para `resources/views/` ou `public/`.
- [ ] `design/tokens.md` e `public/css/tokens.css` sincronizados com tokens semânticos (sem build Node no Docker).
- [ ] `design/componentes.md` e `design/telas/*.md` reconciliados com o handoff e validados contra `docs/proposta-arquitetura-e-telas-design.md`.
- [ ] Guardrails do motor conferidos (sem "Lembrar-me", telas read-only, filtros avançados, alterações só via Botões de Ações) e divergências documentadas em `design/README.md`.
- [ ] `design/README.md` atualizado (Status, resumo do handoff, pendências/divergências e índice).
- [ ] Resumo de impacto entregue antes de iniciar implementação de código.
