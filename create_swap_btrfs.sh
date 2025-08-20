#!/bin/bash
# Script interativo para criar e ativar swapfile sem modificar o fstab

# --- Cores ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # Sem cor

# Verifica se o script está sendo executado como root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Por favor, execute como root.${NC}"
    exit 1
fi

# Pergunta caminho do swapfile
read -p "$(echo -e ${BLUE}Digite o caminho do swapfile [padrão: /swapfile]: ${NC})" SWAPFILE
SWAPFILE=${SWAPFILE:-/swapfile}

# Pergunta tamanho da swap
read -p "$(echo -e ${BLUE}Digite o tamanho da swap (ex: 2G, 512M) [padrão: 2G]: ${NC})" SWAPSIZE
SWAPSIZE=${SWAPSIZE:-2G}

echo -e "${YELLOW}Criando swapfile em: $SWAPFILE com tamanho: $SWAPSIZE${NC}"

# Cria o arquivo swap vazio
echo -e "${GREEN}1/6 - Truncando swapfile...${NC}"
truncate -s 0 "$SWAPFILE" || { echo -e "${RED}Erro ao truncar o swapfile.${NC}"; exit 1; }

# Desativa CoW para sistemas Btrfs
echo -e "${GREEN}2/6 - Desativando CoW (Btrfs) com chattr +C...${NC}"
chattr +C "$SWAPFILE" || { echo -e "${RED}Erro ao aplicar chattr +C.${NC}"; exit 1; }

# Aloca espaço para o swapfile
echo -e "${GREEN}3/6 - Alocando espaço...${NC}"
fallocate -l "$SWAPSIZE" "$SWAPFILE" || { echo -e "${RED}Erro ao alocar espaço.${NC}"; exit 1; }

# Ajusta permissões
echo -e "${GREEN}4/6 - Definindo permissões 600...${NC}"
chmod 0600 "$SWAPFILE" || { echo -e "${RED}Erro ao definir permissões.${NC}"; exit 1; }

# Inicializa swap
echo -e "${GREEN}5/6 - Criando swap...${NC}"
mkswap "$SWAPFILE" || { echo -e "${RED}Erro ao criar swap.${NC}"; exit 1; }

# Ativa swap
echo -e "${GREEN}6/6 - Ativando swap...${NC}"
swapon "$SWAPFILE" || { echo -e "${RED}Erro ao ativar swap.${NC}"; exit 1; }

echo -e "${YELLOW}Swap ativado com sucesso!${NC}"
echo -e "${BLUE}Use 'swapon --show' para verificar.${NC}"

