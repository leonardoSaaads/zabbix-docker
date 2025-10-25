#!/bin/bash

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Banner
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║           ZABBIX DOCKER - INSTALAÇÃO AUTOMÁTICA           ║
║                       ~ Made by: Leonardo Saads           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Função para exibir mensagens
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCESSO]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[AVISO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERRO]${NC} $1"
}

# Função para ler input com valor default
read_with_default() {
    local prompt="$1"
    local default="$2"
    local var_name="$3"
    local is_password="$4"
    
    if [ "$is_password" = "true" ]; then
        read -p "$(echo -e ${prompt} ${YELLOW}[default: ${default}]${NC}: )" -s input
        echo
    else
        read -p "$(echo -e ${prompt} ${YELLOW}[default: ${default}]${NC}: )" input
    fi
    
    if [ -z "$input" ]; then
        eval "$var_name='$default'"
    else
        eval "$var_name='$input'"
    fi
}

# Verificar se está rodando como root/sudo
if [ "$EUID" -ne 0 ]; then 
    log_error "Este script precisa ser executado com privilégios de superusuário (sudo)"
    exit 1
fi

log_success "Executando com privilégios adequados"

# 1. VERIFICAÇÃO DE REQUISITOS DO SISTEMA
echo ""
log_info "Verificando requisitos mínimos do sistema..."

# Verificar RAM (mínimo 6GB = 6144MB)
if command -v free &> /dev/null; then
    total_ram=$(free -m 2>/dev/null | awk '/^Mem.:/{print $2}' || echo "0")
elif [ -f /proc/meminfo ]; then
    total_ram=$(awk '/MemTotal:/ {print int($2/1024)}' /proc/meminfo)
else
    log_warning "Não foi possível verificar RAM automaticamente"
    total_ram=7168  # Assume que tem RAM suficiente
fi

min_ram=6144

if [ -n "$total_ram" ] && [ "$total_ram" -gt 0 ] && [ "$total_ram" -lt "$min_ram" ]; then
    log_error "RAM insuficiente. Mínimo: 6GB | Disponível: $(($total_ram/1024))GB"
    exit 1
elif [ -n "$total_ram" ] && [ "$total_ram" -gt 0 ]; then
    log_success "RAM: $(($total_ram/1024))GB ✓"
else
    log_warning "Verificação de RAM ignorada"
fi

# Verificar CPU (mínimo 4 cores)
cpu_cores=$(nproc)
min_cores=4

if [ "$cpu_cores" -lt "$min_cores" ]; then
    log_error "CPU insuficiente. Mínimo: 4 cores | Disponível: ${cpu_cores} cores"
    exit 1
fi
log_success "CPU: ${cpu_cores} cores ✓"

# Verificar Docker
if ! command -v docker &> /dev/null; then
    log_error "Docker não está instalado. Instale o Docker primeiro: https://docs.docker.com/engine/install/"
    exit 1
fi
log_success "Docker: $(docker --version | cut -d' ' -f3 | cut -d',' -f1) ✓"

# Verificar Docker Compose e definir comando
COMPOSE_CMD=""
if docker compose version &> /dev/null; then
    COMPOSE_CMD="docker compose"
    log_success "Docker Compose V2 instalado ✓"
elif command -v docker-compose &> /dev/null; then
    COMPOSE_CMD="docker-compose"
    log_success "Docker Compose V1 instalado ✓"
else
    log_error "Docker Compose não está instalado"
    exit 1
fi

# Verificar se Docker está rodando
if ! docker info &> /dev/null; then
    log_error "Docker não está rodando. Inicie o serviço Docker primeiro"
    exit 1
fi
log_success "Docker daemon está rodando ✓"

# 2. CONFIGURAÇÃO INTERATIVA
echo ""
log_info "Iniciando configuração interativa..."
echo -e "${YELLOW}Pressione ENTER para aceitar os valores padrão${NC}"
echo ""

# Versões
read_with_default "Versão do Zabbix" "7.4-latest" "ZABBIX_VERSION"

# PostgreSQL
echo ""
log_info "Configuração do PostgreSQL"
read_with_default "Usuário do PostgreSQL" "zabbix" "POSTGRES_USER"
echo -e "${RED}⚠️  PARTE CRÍTICA - Defina uma senha forte ⚠️${NC}"
read_with_default "Senha do PostgreSQL" "zabbix_password_segura" "POSTGRES_PASSWORD" "true"
read_with_default "Nome do banco de dados" "zabbix" "POSTGRES_DB"
read_with_default "Porta do PostgreSQL" "5432" "POSTGRES_PORT"

# Validar porta
if ! [[ "$POSTGRES_PORT" =~ ^[0-9]+$ ]] || [ "$POSTGRES_PORT" -lt 1 ] || [ "$POSTGRES_PORT" -gt 65535 ]; then
    log_error "Porta inválida. Use valores entre 1 e 65535"
    exit 1
fi

# Zabbix Server
echo ""
log_info "Configuração do Zabbix Server"
read_with_default "Porta do Zabbix Server" "10051" "ZBX_SERVER_PORT"

if ! [[ "$ZBX_SERVER_PORT" =~ ^[0-9]+$ ]] || [ "$ZBX_SERVER_PORT" -lt 1 ] || [ "$ZBX_SERVER_PORT" -gt 65535 ]; then
    log_error "Porta inválida"
    exit 1
fi

read_with_default "Cache Size" "256M" "ZBX_CACHESIZE"
read_with_default "History Cache Size" "128M" "ZBX_HISTORYCACHESIZE"
read_with_default "Trend Cache Size" "64M" "ZBX_TRENDCACHESIZE"

# Zabbix Web
echo ""
log_info "Configuração do Zabbix Web"
read_with_default "Porta do Zabbix Web" "8080" "ZBX_WEB_PORT"

if ! [[ "$ZBX_WEB_PORT" =~ ^[0-9]+$ ]] || [ "$ZBX_WEB_PORT" -lt 1 ] || [ "$ZBX_WEB_PORT" -gt 65535 ]; then
    log_error "Porta inválida"
    exit 1
fi

read_with_default "Timezone PHP" "America/Fortaleza" "PHP_TIMEZONE"

# Zabbix Agent
echo ""
log_info "Configuração do Zabbix Agent"
read_with_default "Habilitar Zabbix Agent" "true" "ZBX_AGENT_ENABLED"
read_with_default "Porta do Zabbix Agent" "10050" "ZBX_AGENT_PORT"

if ! [[ "$ZBX_AGENT_PORT" =~ ^[0-9]+$ ]] || [ "$ZBX_AGENT_PORT" -lt 1 ] || [ "$ZBX_AGENT_PORT" -gt 65535 ]; then
    log_error "Porta inválida"
    exit 1
fi

read_with_default "Hostname do Agent" "Zabbix server" "ZBX_AGENT_HOSTNAME"

# Limites de Recursos - PostgreSQL
echo ""
log_info "Limites de Recursos - PostgreSQL"
read_with_default "CPU Limit" "1.0" "POSTGRES_CPU_LIMIT"
read_with_default "Memory Limit" "512M" "POSTGRES_MEMORY_LIMIT"
read_with_default "Memory Reservation" "256M" "POSTGRES_MEMORY_RESERVATION"

# Validar CPU
if ! [[ "$POSTGRES_CPU_LIMIT" =~ ^[0-9]+\.?[0-9]*$ ]] || (( $(echo "$POSTGRES_CPU_LIMIT <= 0" | bc -l) )); then
    log_error "CPU Limit inválido. Use valores maiores que 0"
    exit 1
fi

# Limites de Recursos - Zabbix Server
echo ""
log_info "Limites de Recursos - Zabbix Server"
read_with_default "CPU Limit" "2.0" "SERVER_CPU_LIMIT"
read_with_default "Memory Limit" "1G" "SERVER_MEMORY_LIMIT"
read_with_default "Memory Reservation" "512M" "SERVER_MEMORY_RESERVATION"

if ! [[ "$SERVER_CPU_LIMIT" =~ ^[0-9]+\.?[0-9]*$ ]] || (( $(echo "$SERVER_CPU_LIMIT <= 0" | bc -l) )); then
    log_error "CPU Limit inválido"
    exit 1
fi

# Limites de Recursos - Zabbix Web
echo ""
log_info "Limites de Recursos - Zabbix Web"
read_with_default "CPU Limit" "0.5" "WEB_CPU_LIMIT"
read_with_default "Memory Limit" "512M" "WEB_MEMORY_LIMIT"
read_with_default "Memory Reservation" "256M" "WEB_MEMORY_RESERVATION"

if ! [[ "$WEB_CPU_LIMIT" =~ ^[0-9]+\.?[0-9]*$ ]] || (( $(echo "$WEB_CPU_LIMIT <= 0" | bc -l) )); then
    log_error "CPU Limit inválido"
    exit 1
fi

# Limites de Recursos - Zabbix Agent
echo ""
log_info "Limites de Recursos - Zabbix Agent"
read_with_default "CPU Limit" "0.25" "AGENT_CPU_LIMIT"
read_with_default "Memory Limit" "128M" "AGENT_MEMORY_LIMIT"
read_with_default "Memory Reservation" "64M" "AGENT_MEMORY_RESERVATION"

if ! [[ "$AGENT_CPU_LIMIT" =~ ^[0-9]+\.?[0-9]*$ ]] || (( $(echo "$AGENT_CPU_LIMIT <= 0" | bc -l) )); then
    log_error "CPU Limit inválido"
    exit 1
fi

# Health Check
echo ""
log_info "Configuração de Health Check"
read_with_default "Interval" "30s" "HEALTH_CHECK_INTERVAL"
read_with_default "Timeout" "10s" "HEALTH_CHECK_TIMEOUT"
read_with_default "Retries" "3" "HEALTH_CHECK_RETRIES"

# 3. CRIAR/ATUALIZAR ARQUIVO .ENV
echo ""
log_info "Criando arquivo de configuração .env..."

cat > .env << EOF
# Versões
ZABBIX_VERSION=${ZABBIX_VERSION}

# PostgreSQL
POSTGRES_USER=${POSTGRES_USER}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
POSTGRES_DB=${POSTGRES_DB}
POSTGRES_PORT=${POSTGRES_PORT}

# Zabbix Server
ZBX_SERVER_PORT=${ZBX_SERVER_PORT}
ZBX_CACHESIZE=${ZBX_CACHESIZE}
ZBX_HISTORYCACHESIZE=${ZBX_HISTORYCACHESIZE}
ZBX_TRENDCACHESIZE=${ZBX_TRENDCACHESIZE}

# Zabbix Web
ZBX_WEB_PORT=${ZBX_WEB_PORT}
PHP_TIMEZONE=${PHP_TIMEZONE}

# Zabbix Agent
ZBX_AGENT_ENABLED=${ZBX_AGENT_ENABLED}
ZBX_AGENT_PORT=${ZBX_AGENT_PORT}
ZBX_AGENT_HOSTNAME=${ZBX_AGENT_HOSTNAME}

# Limites de Recursos - PostgreSQL
POSTGRES_CPU_LIMIT=${POSTGRES_CPU_LIMIT}
POSTGRES_MEMORY_LIMIT=${POSTGRES_MEMORY_LIMIT}
POSTGRES_MEMORY_RESERVATION=${POSTGRES_MEMORY_RESERVATION}

# Limites de Recursos - Zabbix Server
SERVER_CPU_LIMIT=${SERVER_CPU_LIMIT}
SERVER_MEMORY_LIMIT=${SERVER_MEMORY_LIMIT}
SERVER_MEMORY_RESERVATION=${SERVER_MEMORY_RESERVATION}

# Limites de Recursos - Zabbix Web
WEB_CPU_LIMIT=${WEB_CPU_LIMIT}
WEB_MEMORY_LIMIT=${WEB_MEMORY_LIMIT}
WEB_MEMORY_RESERVATION=${WEB_MEMORY_RESERVATION}

# Limites de Recursos - Zabbix Agent
AGENT_CPU_LIMIT=${AGENT_CPU_LIMIT}
AGENT_MEMORY_LIMIT=${AGENT_MEMORY_LIMIT}
AGENT_MEMORY_RESERVATION=${AGENT_MEMORY_RESERVATION}

# Health Check
HEALTH_CHECK_INTERVAL=${HEALTH_CHECK_INTERVAL}
HEALTH_CHECK_TIMEOUT=${HEALTH_CHECK_TIMEOUT}
HEALTH_CHECK_RETRIES=${HEALTH_CHECK_RETRIES}
EOF

log_success "Arquivo .env criado com sucesso"

# 4. DEPLOY DOS SERVIÇOS
echo ""
log_info "Iniciando deploy dos serviços Docker..."

# Verificar se docker-compose.yml existe
if [ ! -f "docker-compose.yml" ]; then
    log_error "Arquivo docker-compose.yml não encontrado no diretório atual"
    exit 1
fi

# Parar containers existentes (se houver)
if docker ps -a | grep -q "zabbix-"; then
    log_warning "Parando containers existentes..."
    $COMPOSE_CMD down 2>/dev/null || true
fi

# Subir serviços
if [ "$ZBX_AGENT_ENABLED" = "true" ]; then
    log_info "Iniciando todos os serviços (incluindo agent)..."
    $COMPOSE_CMD --profile agent up -d
else
    log_info "Iniciando serviços (sem agent)..."
    $COMPOSE_CMD up -d
fi

# 5. AGUARDAR HEALTH CHECKS
echo ""
log_info "Aguardando serviços ficarem saudáveis..."

# Função para verificar health
check_health() {
    local container=$1
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        health=$(docker inspect --format='{{.State.Health.Status}}' "$container" 2>/dev/null || echo "starting")
        
        if [ "$health" = "healthy" ]; then
            return 0
        fi
        
        echo -n "."
        sleep 2
        attempt=$((attempt + 1))
    done
    
    return 1
}

# Verificar PostgreSQL
echo -n "PostgreSQL "
if check_health "zabbix-postgres"; then
    echo -e " ${GREEN}✓${NC}"
else
    echo -e " ${RED}✗${NC}"
    log_error "PostgreSQL não ficou saudável"
fi

# Verificar Zabbix Server
echo -n "Zabbix Server "
if check_health "zabbix-server"; then
    echo -e " ${GREEN}✓${NC}"
else
    echo -e " ${RED}✗${NC}"
    log_error "Zabbix Server não ficou saudável"
fi

# Verificar Zabbix Web
echo -n "Zabbix Web "
if check_health "zabbix-web"; then
    echo -e " ${GREEN}✓${NC}"
else
    echo -e " ${RED}✗${NC}"
    log_warning "Zabbix Web pode levar alguns minutos extras para inicializar"
fi

# Verificar Agent (se habilitado)
if [ "$ZBX_AGENT_ENABLED" = "true" ]; then
    echo -n "Zabbix Agent "
    if check_health "zabbix-agent"; then
        echo -e " ${GREEN}✓${NC}"
    else
        echo -e " ${RED}✗${NC}"
        log_warning "Zabbix Agent não ficou saudável"
    fi
fi

# 6. INFORMAÇÕES FINAIS
echo ""
echo -e "${GREEN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║              INSTALAÇÃO CONCLUÍDA COM SUCESSO!            ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}📊 ACESSO AO SISTEMA${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  🌐 Interface Web: ${GREEN}http://localhost:${ZBX_WEB_PORT}/${NC}"
echo -e "  👤 Usuário padrão: ${YELLOW}Admin${NC}"
echo -e "  🔑 Senha padrão: ${YELLOW}zabbix${NC}"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}🔧 INFORMAÇÕES DOS SERVIÇOS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  📡 Zabbix Server: porta ${ZBX_SERVER_PORT}"
echo -e "  🗄️  PostgreSQL: porta ${POSTGRES_PORT}"
if [ "$ZBX_AGENT_ENABLED" = "true" ]; then
    echo -e "  🤖 Zabbix Agent: porta ${ZBX_AGENT_PORT}"
fi
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}📝 COMANDOS ÚTEIS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  Ver logs (todos):      ${YELLOW}${COMPOSE_CMD} logs -f${NC}"
echo -e "  Ver logs (servidor):   ${YELLOW}${COMPOSE_CMD} logs -f zabbix-server${NC}"
echo -e "  Ver logs (web):        ${YELLOW}${COMPOSE_CMD} logs -f zabbix-web${NC}"
echo -e "  Ver status:            ${YELLOW}${COMPOSE_CMD} ps${NC}"
echo -e "  Parar serviços:        ${YELLOW}${COMPOSE_CMD} down${NC}"
echo -e "  Reiniciar serviços:    ${YELLOW}${COMPOSE_CMD} restart${NC}"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}⚠️  IMPORTANTE${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  • Altere a senha padrão após o primeiro login"
echo -e "  • Configure firewall se necessário"
echo -e "  • Faça backup regular do banco de dados"
echo ""
echo -e "${GREEN}Instalação realizada em: $(date '+%d/%m/%Y às %H:%M:%S')${NC}"
echo ""