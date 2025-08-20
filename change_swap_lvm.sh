#!/bin/bash

# Cores para destaque
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # Sem cor

echo -e "${YELLOW}=== Gerenciador de SWAP LVM Proxmox ===${NC}"

# Mostra swap atual
current_swap=$(swapon --show=SIZE --bytes | awk 'NR==2 {printf "%.2f GB\n", $1/1024/1024/1024}')
echo -e "Swap atual em uso: ${GREEN}$current_swap${NC}"

# Pergunta novo tamanho
read -p "Digite o novo tamanho da swap em GB (ex: 4): " new_swap_gb

# Converte para MB para o lvresize
new_swap_mb=$((new_swap_gb * 1024))

# Identifica o LV de swap
swap_lv=$(swapon --show=NAME --noheadings | head -n1)
if [ -z "$swap_lv" ]; then
    echo -e "${RED}Erro: Não foi possível identificar a swap atual.${NC}"
    exit 1
fi

echo -e "${YELLOW}Desativando swap...${NC}"
swapoff "$swap_lv" || { echo -e "${RED}Falha ao desativar swap.${NC}"; exit 1; }

echo -e "${YELLOW}Redimensionando swap para ${GREEN}${new_swap_gb}GB${YELLOW}...${NC}"
lvresize -L ${new_swap_mb}M "$swap_lv" || { echo -e "${RED}Falha ao redimensionar o LV.${NC}"; exit 1; }

echo -e "${YELLOW}Formatando swap...${NC}"
mkswap "$swap_lv" || { echo -e "${RED}Falha ao formatar a swap.${NC}"; exit 1; }

echo -e "${YELLOW}Ativando swap...${NC}"
swapon "$swap_lv" || { echo -e "${RED}Falha ao ativar swap.${NC}"; exit 1; }

echo -e "${GREEN}Swap atualizada com sucesso para ${new_swap_gb}GB!${NC}"
swapon --show

