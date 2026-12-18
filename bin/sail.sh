#!/usr/bin/env bash
#
# Sail — CLI entrypoint para os projetos deste repo.
#
# Uso:
#   sail on                                  inicia o daemon do Docker
#   sail off                                 para o daemon do Docker
#   sail list [<projeto>]                    lista os projetos ou os nomes curtos de um projeto
#   sail cat <projeto> [<nome_curto>]        exibe o docker-compose[-<nome_curto>].yml do projeto
#   sail <projeto> [<nome_curto>] <comandos-docker>
#
#   <projeto>     subpasta deste repo (ex.: server, efd-reinf)
#   <nome_curto>  sufixo de docker-compose-<nome_curto>.yml dentro do
#                 projeto; se omitido (ou o arquivo não existir), usa
#                 docker-compose.yml
#
# Exemplos:
#   sail on
#   sail off
#   sail list
#   sail list server
#   sail cat server smtp
#   sail cat financas
#   sail efd-reinf up -d
#   sail server mariadb up -d
#   sail server up -d
#
set -euo pipefail

SELF="$(readlink -f "${BASH_SOURCE[0]}")"
ROOT_DIR="$(cd "$(dirname "$SELF")/.." && pwd)"

GREEN='\033[0;32m'
WHITE='\033[1;37m'
NC='\033[0m'

usage() {
    cat >&2 <<EOF
Uso:
  sail on
  sail off
  sail list [<projeto>]
  sail cat <projeto> [<nome_curto>]
  sail <projeto> [<nome_curto>] <comandos-docker>

Exemplos:
  sail on
  sail off
  sail list
  sail list server
  sail cat server smtp
  sail cat financas
  sail efd-reinf up -d
  sail server mariadb up -d
  sail server up -d
EOF
}

ask_sudo() {
    if ! sudo -n true 2>/dev/null; then
        echo
        echo -e "${WHITE}Please provide your password to your application's permissions.${NC}"
    fi
}

docker_on() {
    ask_sudo
    sudo systemctl start docker.socket
    sudo systemctl start docker
    echo
    echo -e "${GREEN}Docker started${NC}"
    echo
}

docker_off() {
    ask_sudo
    sudo systemctl stop docker.socket
    sudo systemctl stop docker
    echo
    echo -e "${GREEN}Docker stopped${NC}"
    echo
}

resolve_project_dir() {
    local project_name="$1"
    local dir="$ROOT_DIR/$project_name"
    if [ ! -d "$dir" ]; then
        for alt in "${project_name//_/-}" "${project_name//-/_}"; do
            if [ -d "$ROOT_DIR/$alt" ]; then
                dir="$ROOT_DIR/$alt"
                break
            fi
        done
    fi

    if [ ! -d "$dir" ]; then
        echo "sail: projeto '$project_name' não encontrado em $ROOT_DIR" >&2
        exit 1
    fi

    printf '%s\n' "$dir"
}

list_projects() {
    local dir name
    for dir in "$ROOT_DIR"/*/; do
        [ -d "$dir" ] || continue
        name="$(basename "$dir")"
        [ "$name" = "bin" ] && continue
        printf '%s\n' "$name"
    done
}

list_project_short_names() {
    local project_name="$1"
    local project_dir
    project_dir="$(resolve_project_dir "$project_name")"

    local f base short
    local found=0
    for f in "$project_dir"/docker-compose-*.yml; do
        [ -f "$f" ] || continue
        base="$(basename "$f")"
        short="${base#docker-compose-}"
        short="${short%.yml}"
        printf '%s\n' "$short"
        found=1
    done

    if [ "$found" -eq 0 ]; then
        if [ -f "$project_dir/docker-compose.yml" ]; then
            echo "sail: projeto '$project_name' não possui nome_curto (usa docker-compose.yml)" >&2
        else
            echo "sail: nenhum arquivo docker-compose encontrado em '$project_name'" >&2
        fi
    fi
}

cat_compose() {
    local project_name="$1"
    local short_name="${2:-}"
    local project_dir
    project_dir="$(resolve_project_dir "$project_name")"

    local compose_file="docker-compose.yml"
    if [ -n "$short_name" ]; then
        compose_file="docker-compose-${short_name}.yml"
    fi

    if [ ! -f "$project_dir/$compose_file" ]; then
        echo "sail: arquivo '$compose_file' não encontrado em $project_dir" >&2
        exit 1
    fi

    cat "$project_dir/$compose_file"
}

if [ $# -eq 0 ]; then
    usage
    exit 1
fi

case "$1" in
    on)
        docker_on
        exit 0
        ;;
    off)
        docker_off
        exit 0
        ;;
    list)
        shift
        if [ $# -eq 0 ]; then
            list_projects
        elif [ $# -eq 1 ]; then
            list_project_short_names "$1"
        else
            echo "sail: uso: sail list [<projeto>]" >&2
            exit 1
        fi
        exit 0
        ;;
    cat)
        shift
        if [ $# -eq 1 ] || [ $# -eq 2 ]; then
            cat_compose "$@"
        else
            echo "sail: uso: sail cat <projeto> [<nome_curto>]" >&2
            exit 1
        fi
        exit 0
        ;;
    -h|--help)
        usage
        exit 0
        ;;
esac

project_name="$1"
shift

project_dir="$(resolve_project_dir "$project_name")"

compose_file="docker-compose.yml"
if [ $# -gt 0 ] && [ -f "$project_dir/docker-compose-$1.yml" ]; then
    compose_file="docker-compose-$1.yml"
    shift
fi

if [ ! -f "$project_dir/$compose_file" ]; then
    echo "sail: arquivo '$compose_file' não encontrado em $project_dir" >&2
    exit 1
fi

if [ $# -eq 0 ]; then
    echo "sail: nenhum comando docker compose informado." >&2
    usage
    exit 1
fi

cd "$project_dir"
exec docker compose -f "$compose_file" "$@"
