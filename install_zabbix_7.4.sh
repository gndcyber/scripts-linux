#!/bin/bash

# Define o nome do servidor Zabbix
ZABBIX_SERVER="srvzabbix.gndcyber.com.br"

# Função para exibir mensagens com cores
log_info() {
    echo -e "\e[34m[INFO]\e[0m $1"
}

log_success() {
    echo -e "\e[32m[SUCESSO]\e[0m $1"
}

log_warn() {
    echo -e "\e[33m[AVISO]\e[0m $1"
}

log_error() {
    echo -e "\e[31m[ERRO]\e[0m $1" >&2
}

# --- 1. Verificação da versão do sistema ---
log_info "Verificando o sistema operacional..."
OS_RELEASE=$(grep '^ID=' /etc/os-release | cut -d= -f2 | tr -d '"')
OS_VERSION=$(grep '^VERSION_ID=' /etc/os-release | cut -d= -f2 | tr -d '"')

REPO_URL=""

case "$OS_RELEASE" in
    ubuntu)
        case "$OS_VERSION" in
            24.04)
                REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.4+ubuntu24.04_all.deb"
                ;;
            22.04)
                REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.4+ubuntu22.04_all.deb"
                ;;
            20.04)
                REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.4+ubuntu20.04_all.deb"
                ;;
            *)
                log_error "Versão do Ubuntu ($OS_VERSION) não suportada por este script."
                exit 1
                ;;
        esac
        ;;
    debian)
        case "$OS_VERSION" in
            13)
                log_info "Debian 13 detectado. O Zabbix Agent 2 será instalado diretamente do repositório padrão do sistema."
                REPO_URL=""  # Define como vazio para ignorar o download do .deb
                ;;
            12)
                REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/debian/pool/main/z/zabbix-release/zabbix-release_latest_7.4+debian12_all.deb"
                ;;
            11)
                REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/debian/pool/main/z/zabbix-release/zabbix-release_latest_7.4+debian11_all.deb"
                ;;
            *)
                log_error "Versão do Debian ($OS_VERSION) não suportada por este script."
                exit 1
                ;;
        esac
        ;;
    *)
        log_error "Distribuição Linux ($OS_RELEASE) não suportada por este script."
        exit 1
        ;;
esac

# --- 2. Remoção de Zabbix Agent 1 (se existir) ---
if dpkg -s zabbix-agent &> /dev/null; then
    log_warn "Zabbix Agent 1 encontrado. Removendo..."
    sudo apt-get purge -y zabbix-agent || { log_error "Falha ao remover zabbix-agent."; exit 1; }
    log_success "Zabbix Agent 1 removido com sucesso."
fi

# --- 3. Instalação ou atualização do Zabbix Agent 2 ---
if dpkg -s zabbix-agent2 &> /dev/null; then
    log_info "Zabbix Agent 2 já está instalado. Verificando por atualizações..."
    sudo apt-get update && sudo apt-get install -y zabbix-agent2 || { log_error "Falha ao atualizar zabbix-agent2."; exit 1; }
    log_success "Zabbix Agent 2 atualizado com sucesso."
else
    log_info "Zabbix Agent 2 não encontrado. Iniciando a instalação..."
    
    # Se REPO_URL não estiver vazio, baixa e instala o pacote de repositório
    if [ ! -z "$REPO_URL" ]; then
        log_info "Baixando e instalando o pacote de repositório do Zabbix..."
        wget "$REPO_URL" -O /tmp/zabbix-release.deb || { log_error "Falha ao baixar o pacote de repositório."; exit 1; }
        sudo dpkg -i /tmp/zabbix-release.deb || { log_error "Falha ao instalar o pacote de repositório."; exit 1; }
        rm /tmp/zabbix-release.deb
    fi
    
    # Atualiza a lista de pacotes e instala o Zabbix Agent 2
    log_info "Atualizando o cache de pacotes e instalando zabbix-agent2..."
    sudo apt-get update && sudo apt-get install -y zabbix-agent2 || { log_error "Falha ao instalar zabbix-agent2."; exit 1; }
    log_success "Zabbix Agent 2 instalado com sucesso."
fi

# --- 4. Configuração do Zabbix Agent 2 ---
log_info "Configurando o arquivo zabbix_agent2.conf..."
CONF_FILE="/etc/zabbix/zabbix_agent2.conf"

# Backup do arquivo de configuração original
sudo cp "$CONF_FILE" "${CONF_FILE}.bak" || { log_error "Falha ao criar backup do arquivo de configuração."; exit 1; }

# Substitui as linhas com os servidores Zabbix
# Usa sed para comentar as linhas existentes e adicionar as novas
sudo sed -i 's/^Server=.*/#Server=127.0.0.1/g' "$CONF_FILE"
sudo sed -i 's/^ServerActive=.*/#ServerActive=127.0.0.1/g' "$CONF_FILE"
echo "Server=$ZABBIX_SERVER" | sudo tee -a "$CONF_FILE" > /dev/null
echo "ServerActive=$ZABBIX_SERVER" | sudo tee -a "$CONF_FILE" > /dev/null

# Opcional: Adiciona a linha de Hostname comentada
sudo sed -i 's/^# Hostname=.*/# Hostname=/g' "$CONF_FILE"

log_success "Configuração do zabbix_agent2.conf concluída."

# --- 5. Habilitar e iniciar o serviço ---
log_info "Habilitando e reiniciando o serviço do Zabbix Agent 2..."
sudo systemctl enable zabbix-agent2 || { log_error "Falha ao habilitar o serviço."; exit 1; }
sudo systemctl restart zabbix-agent2 || { log_error "Falha ao reiniciar o serviço."; exit 1; }

log_success "Instalação e configuração do Zabbix Agent 2 finalizadas."
