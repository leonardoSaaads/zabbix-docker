# Zabbix Docker - Deploy Automatizado

Stack completa do Zabbix 7.4 com PostgreSQL usando Docker Compose, incluindo script de instalação automatizada.

## Requisitos Mínimos

- **RAM:** 6GB mínimo
- **CPU:** 4 cores mínimo
- **Docker:** Versão 20.10+
- **Docker Compose:** Versão 2.0+
- **Sistema:** Linux (Ubuntu, Debian, CentOS, etc)

## Instalação Rápida (Recomendado)

Execute um único comando para instalar e configurar tudo automaticamente:

```bash
curl -fsSL https://raw.githubusercontent.com/leonardoSaaads/zabbix-docker/refs/heads/main/install.sh -o install.sh && sudo bash install.sh
```

O script irá:
1. ✅ Verificar requisitos do sistema (RAM, CPU, Docker)
2. ⚙️ Configurar interativamente todas as variáveis
3. 🚀 Fazer deploy dos serviços
4. 🏥 Validar health checks
5. 📊 Exibir informações de acesso

## Componentes

- **Zabbix Server** (Alpine)
- **Zabbix Web Interface** (Apache + PHP)
- **PostgreSQL 16** (Alpine)
- **Zabbix Agent 2** (Opcional)

## Instalação Manual

### 1. Clone o repositório

```bash
git clone https://github.com/leonardoSaaads/zabbix-docker.git
cd zabbix-docker
```

### 2. Configure as variáveis

Edite o arquivo `.env` conforme necessário:

```bash
nano .env
```

### 3. Inicie os serviços

Sem agent:
```bash
docker-compose up -d
```

Com agent:
```bash
docker-compose --profile agent up -d
```

## Acesso ao Sistema

Após a instalação, acesse:

- **URL:** http://localhost:8080
- **Usuário:** Admin
- **Senha:** zabbix

> ⚠️ **IMPORTANTE:** Altere a senha padrão após o primeiro login!

## Portas Utilizadas

| Serviço | Porta | Descrição |
|---------|-------|-----------|
| Zabbix Web | 8080 | Interface web |
| Zabbix Server | 10051 | Servidor Zabbix |
| PostgreSQL | 5432 | Banco de dados |
| Zabbix Agent | 10050 | Agent (opcional) |

## Comandos Úteis

### Gerenciamento

```bash
# Ver status dos containers
docker-compose ps

# Ver logs (todos)
docker-compose logs -f

# Ver logs (específico)
docker-compose logs -f zabbix-server
docker-compose logs -f zabbix-web

# Parar serviços
docker-compose down

# Reiniciar serviços
docker-compose restart

# Remover tudo (incluindo volumes)
docker-compose down -v
```

### Health Check

```bash
# Verificar saúde dos containers
docker ps --format "table {{.Names}}\t{{.Status}}"
```

## Configurações Avançadas

### Ajustar Recursos

Edite as variáveis no `.env`:

```env
# PostgreSQL
POSTGRES_CPU_LIMIT=1.0
POSTGRES_MEMORY_LIMIT=512M

# Zabbix Server
SERVER_CPU_LIMIT=2.0
SERVER_MEMORY_LIMIT=1G

# Zabbix Web
WEB_CPU_LIMIT=0.5
WEB_MEMORY_LIMIT=512M
```

### Alterar Portas

```env
ZBX_WEB_PORT=8080
ZBX_SERVER_PORT=10051
POSTGRES_PORT=5432
ZBX_AGENT_PORT=10050
```

### Cache do Zabbix

```env
ZBX_CACHESIZE=256M
ZBX_HISTORYCACHESIZE=128M
ZBX_TRENDCACHESIZE=64M
```

## Segurança

1. **Altere as senhas padrão:**
   ```env
   POSTGRES_PASSWORD=sua_senha_forte_aqui
   ```

2. **Configure firewall:**
   ```bash
   # UFW
   sudo ufw allow 8080/tcp
   sudo ufw allow 10051/tcp
   
   # Firewalld
   sudo firewall-cmd --permanent --add-port=8080/tcp
   sudo firewall-cmd --permanent --add-port=10051/tcp
   sudo firewall-cmd --reload
   ```

3. **Use HTTPS:** Configure um proxy reverso (Nginx/Traefik) com certificados SSL

## Backup

### Backup do Banco de Dados

```bash
# Criar backup
docker exec zabbix-postgres pg_dump -U zabbix zabbix > backup_$(date +%Y%m%d).sql

# Restaurar backup
docker exec -i zabbix-postgres psql -U zabbix zabbix < backup_20250101.sql
```

### Backup Completo

```bash
# Parar serviços
docker-compose down

# Backup dos volumes
sudo tar -czf zabbix-backup-$(date +%Y%m%d).tar.gz \
  /var/lib/docker/volumes/zabbix-docker_postgres-data \
  /var/lib/docker/volumes/zabbix-docker_zabbix-server-data

# Reiniciar serviços
docker-compose up -d
```

## Atualização

```bash
# Baixar nova versão
git pull

# Atualizar imagens
docker-compose pull

# Reiniciar com novas imagens
docker-compose up -d
```

## Troubleshooting

### Containers não iniciam

```bash
# Ver logs detalhados
docker-compose logs

# Verificar recursos
docker stats

# Recriar containers
docker-compose down
docker-compose up -d
```

### Interface web não carrega

```bash
# Verificar status do container
docker-compose ps zabbix-web

# Ver logs do Apache
docker-compose logs zabbix-web

# Reiniciar apenas o web
docker-compose restart zabbix-web
```

### Banco de dados com problemas

```bash
# Verificar conexão
docker exec zabbix-postgres pg_isready -U zabbix

# Ver logs do PostgreSQL
docker-compose logs postgres

# Conectar ao banco
docker exec -it zabbix-postgres psql -U zabbix -d zabbix
```

## Estrutura do Projeto

```
Zabbix-Docker/
├── .env                    # Variáveis de configuração
├── docker-compose.yml      # Definição dos serviços
├── install.sh              # Script de instalação automatizada
├── .gitignore             # Arquivos ignorados pelo Git
└── README.md              # Documentação
```

## Features

- ✅ Instalação automatizada com validações
- ✅ Configuração interativa de todas as variáveis
- ✅ Health checks configurados
- ✅ Limites de recursos otimizados
- ✅ Persistência de dados
- ✅ Restart automático
- ✅ Rede isolada
- ✅ Zabbix Agent opcional

## Variáveis de Ambiente

### Versões
- `ZABBIX_VERSION`: Versão do Zabbix (default: 7.4-latest)

### PostgreSQL
- `POSTGRES_USER`: Usuário do banco
- `POSTGRES_PASSWORD`: Senha do banco
- `POSTGRES_DB`: Nome do banco
- `POSTGRES_PORT`: Porta do PostgreSQL

### Zabbix Server
- `ZBX_SERVER_PORT`: Porta do servidor
- `ZBX_CACHESIZE`: Tamanho do cache
- `ZBX_HISTORYCACHESIZE`: Cache de histórico
- `ZBX_TRENDCACHESIZE`: Cache de tendências

### Zabbix Web
- `ZBX_WEB_PORT`: Porta da interface web
- `PHP_TIMEZONE`: Timezone do PHP

### Zabbix Agent
- `ZBX_AGENT_ENABLED`: Habilitar agent (true/false)
- `ZBX_AGENT_PORT`: Porta do agent
- `ZBX_AGENT_HOSTNAME`: Nome do host

## 🤝 Contribuindo

Contribuições são bem-vindas! Sinta-se à vontade para:

1. Fazer fork do projeto
2. Criar uma branch para sua feature
3. Commit suas mudanças
4. Push para a branch
5. Abrir um Pull Request

## Autor

**Leonardo Saads**

- GitHub: [@leonardoSaaads](https://github.com/leonardoSaaads)

---

Se este projeto foi útil, considere dar uma estrela!