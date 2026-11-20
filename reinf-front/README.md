# Skills & Comandos — Frontend EFD-Reinf (`reinf-front`)

Este diretório contém as **skills** (guias de arquitetura, padrões e procedimentos) e os **comandos** customizados compartilhados para o desenvolvimento do frontend do projeto **EFD-Reinf** (e ecossistema Sail).

As configurações foram projetadas para serem consumidas tanto pelo **Claude Code (CLI)** quanto pelo **Antigravity**.

---

## 📁 Estrutura da Pasta `skill/`

```text
reinf-front/skill/
├── commands/               # Comandos de barra personalizados (ex: /opsx)
│   └── opsx
└── skills/                 # Skills contendo SKILL.md e referências
    ├── backend-controller
    ├── backend-prisma-data
    ├── config-new-module
    ├── config-prisma
    ├── config-project
    ├── config-shared-backend
    ├── config-shared-frontend
    ├── frontend-form-schema
    ├── module-aggregate
    ├── module-domain-service
    ├── module-dto
    ├── module-entity
    ├── module-query-cqrs
    ├── module-repository
    ├── module-use-case
    ├── module-value-object
    ├── openspec-apply-change
    ├── openspec-archive-change
    ├── openspec-explore
    ├── openspec-propose
    └── utils
```

---

## 🔗 Integração com Claude Code (CLI)

O Claude Code busca por configurações na raiz do projeto dentro do diretório `.claude/`:
- `.claude/skills/<nome-da-skill>/SKILL.md`
- `.claude/commands/<comando>`

### Link Simbólico Configurado

O diretório `reinf-front/skill` está linkado diretamente como o diretório `.claude` do frontend:

```bash
# Aponta o .claude do frontend para a pasta skill deste repositório
ln -s ~/projects/sail/reinf-front/skill ~/projects/efd-reinf/frontend/.claude
```

> **Nota:** Também foi criado um alias `~/project` -> `~/projects` para compatibilidade com ambos os caminhos (`~/project/...` ou `~/projects/...`).

Com esse link, o Claude Code no projeto frontend reconhece imediatamente:
- Todas as **skills** em `.claude/skills/`
- Todos os **comandos** em `.claude/commands/`

---

## 🪐 Integração com o Antigravity

O **Antigravity** utiliza o sistema de Workspace Customizations (específico de projeto).
Ele descobre skills inspecionando a raiz do repositório/workspace em busca do diretório:
- `.agents/skills/<nome-da-skill>/SKILL.md` (ou `.agent/skills/`)

### Links Simbólicos Configurados (Escopo de Projeto)

As skills foram configuradas em escopo de projeto (não global):

1. **No projeto Frontend (`efd-reinf/frontend`):**
   ```bash
   mkdir -p ~/projects/efd-reinf/frontend/.agents
   ln -s ~/projects/sail/reinf-front/skill/skills ~/projects/efd-reinf/frontend/.agents/skills
   ln -s .agents ~/projects/efd-reinf/frontend/.agent
   ```

---

## 🚀 Como Recriar ou Configurar em uma Nova Máquina

Se você clonar os repositórios em outro ambiente ou precisar restabelecer os links, execute os seguintes passos:

```bash
# 1. Garantir que as pastas existem
mkdir -p ~/projects/efd-reinf/frontend

# 2. Criar o link simbólico para o Claude Code
ln -sf ~/projects/sail/reinf-front/skill ~/projects/efd-reinf/frontend/.claude

# 3. Criar os links simbólicos para o Antigravity no Frontend
mkdir -p ~/projects/efd-reinf/frontend/.agents
ln -sf ~/projects/sail/reinf-front/skill/skills ~/projects/efd-reinf/frontend/.agents/skills
ln -sf .agents ~/projects/efd-reinf/frontend/.agent

---

## 🔍 Como Verificar os Links

Para confirmar que todos os links estão operacionais:

```bash
# Verificar links do Frontend
ls -la ~/projects/efd-reinf/frontend/
ls -la ~/projects/efd-reinf/frontend/.agents/
ls -la ~/projects/efd-reinf/frontend/.claude/

# Listar skills reconhecidas
ls -la ~/projects/efd-reinf/frontend/.claude/skills
ls -la ~/projects/efd-reinf/frontend/.agents/skills
```

