#!/bin/bash
# Colores
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'
log() { echo -e "${BLUE}[•] $1${NC}"; }
ok()  { echo -e "${GREEN}[✓] $1${NC}"; }
err() { echo -e "${RED}[✗] $1${NC}"; }

# Detectar directorio seguro
DL_DIR="/tmp"
[ -d "$HOME/Downloads" ] && DL_DIR="$HOME/Downloads"
[ "$SUDO_USER" ] && DL_DIR=$(eval echo ~$SUDO_USER)/Downloads
mkdir -p "$DL_DIR" 2>/dev/null

PSI_BIN=$(command -v psiphon 2>/dev/null || echo "/usr/bin/psiphon")
CFG="/etc/psiphon/psiphon.config"

# ==========================================
# PASO 1: INSTALAR
# ==========================================
log "📦 Paso 1: Instalar Psiphon"
read -p "¿Descargar e instalar Psiphon? (s/n): " r
if [[ "$r" =~ ^[SsYy]$ ]]; then
    cd "$DL_DIR" || exit 1
    log "Descargando instalador..."
    if wget -q --show-progress https://raw.githubusercontent.com/SpherionOS/PsiphonLinux/main/plinstaller2; then
        chmod +x plinstaller2 && sh plinstaller2 && rm -f plinstaller2
        ok "Instalación completada."
    else
        err "Falló la descarga."; exit 1
    fi
fi

[ -x "$PSI_BIN" ] || { err "Binario $PSI_BIN no encontrado."; exit 1; }

# ==========================================
# PASO 2: CONFIGURAR PROXY
# ==========================================
log "🔐 Paso 2: Configurar Proxy Corporativo"
read -p "¿Configurar proxy corporativo? (s/n): " r
if [[ "$r" =~ ^[SsYy]$ ]]; then
    read -p "Host proxy: " PHOST
    read -p "Puerto: " PPORT
    read -p "¿Autenticación? (s/n): " r2
    
    if [[ "$r2" =~ ^[SsYy]$ ]]; then
        read -p "Usuario: " PUSER
        read -s -p "Contraseña: " PPASS; echo ""
        ENC_PASS=$(printf '%s' "$PPASS" | sed 's/@/%40/g; s/:/%3A/g; s/\//%2F/g; s/#/%23/g; s/?/%3F/g')
        PURL="http://${PUSER}:${ENC_PASS}@${PHOST}:${PPORT}"
    else
        PURL="http://${PHOST}:${PPORT}"
    fi

    mkdir -p /etc/psiphon
    [ -f "$CFG" ] && cp "$CFG" "${CFG}.bak.$(date +%F_%T)"
    cat > "$CFG" <<EOF
{
  "LocalHttpProxyPort": 8081,
  "LocalSocksProxyPort": 1081,
  "EgressRegion": "US",
  "PropagationChannelId": "FFFFFFFFFFFFFFFF",
  "SponsorId": "FFFFFFFFFFFFFFFF",
  "RemoteServerListUrl": "https://s3.amazonaws.com/psiphon/web/mjr4-p23r-puwl/server_list_compressed",
  "RemoteServerListSignaturePublicKey": "MIICIDANBgkqhkiG9w0BAQEFAAOCAg0AMIICCAKCAgEAt7Ls+/39r+T6zNW7GiVpJfzq/xvL9SBH5rIFnk0RXYEYavax3WS6HOD35eTAqn8AniOwiH+DOkvgSKF2caqk/y1dfq47Pdymtwzp9ikpB1C5OfAysXzBiwVJlCdajBKvBZDerV1cMvRzCKvKwRmvDmHgphQQ7WfXIGbRbmmk6opMBh3roE42KcotLFtqp0RRwLtcBRNtCdsrVsjiI1Lqz/lH+T61sGjSjQ3CHMuZYSQJZo/KrvzgQXpkaCTdbObxHqb6/+i1qaVOfEsvjoiyzTxJADvSytVtcTjijhPEV6XskJVHE1Zgl+7rATr/pDQkw6DPCNBS1+Y6fy7GstZALQXwEDN/qhQI9kWkHijT8ns+i1vGg00Mk/6J75arLhqcodWsdeG/M/moWgqQAnlZAGVtJI1OgeF5fsPpXu4kctOfuZlGjVZXQNW34aOzm8r8S0eVZitPlbhcPiR4gT/aSMz/wd8lZlzZYsje/Jr8u/YtlwjjreZrGRmG8KMOzukV3lLmMppXFMvl4bxv6YFEmIuTsOhbLTwFgh7KYNjodLj/LsqRVfwz31PgWQFTEPICV7GCvgVlPRxnofqKSjgTWI4mxDhBpVcATvaoBl1L/6WLbFvBsoAUBItWwctO2xalKxF5szhGm8lccoc5MZr8kfE0uxMgsxz4er68iCID+rsCAQM=",
  "RemoteServerListDownloadFilename": "remote_server_list",
  "UseIndistinguishableTLS": true,
  "UpstreamProxyUrl": "${PURL}",
  "UpstreamProxyType": "http"
}
EOF
    chmod 600 "$CFG"
    ok "Configuración guardada en $CFG"
fi

# Validación JSON
log "Validando configuración..."
if command -v python3 &>/dev/null; then
    python3 -m json.tool "$CFG" >/dev/null 2>&1 || { err "JSON inválido."; exit 1; }
elif command -v jq &>/dev/null; then
    jq . "$CFG" >/dev/null 2>&1 || { err "JSON inválido."; exit 1; }
fi

# ==========================================
# 🚀 INICIAR PSIPHON
# ==========================================
# Reemplazar la sección de inicio con esta versión más robusta:
log "🚀 Iniciando Psiphon..."

# Matar proceso existente con tiempo de espera
pkill -x psiphon 2>/dev/null || true
sleep 5  # ⚠️ Esperar liberación de puertos

# Verificar que los puertos se liberaron
if ss -tlnp 2>/dev/null | grep -qE ':(8081|1081)\s'; then
    log "⚠ Puertos aún en uso, esperando 3s más..."
    sleep 3
    # Si siguen ocupados, forzar liberación
    fuser -k 8081/tcp 1081/tcp 2>/dev/null || true
    sleep 2
fi

# Iniciar nuevo proceso
LOG_FILE=$(mktemp /tmp/psi_start_XXXXXX.log)
$PSI_BIN -config "$CFG" > "$LOG_FILE" 2>&1 &
PSI_PID=$!
disown $PSI_PID 2>/dev/null
sleep 5

# Verificar con método más confiable
if ss -tlnp 2>/dev/null | grep -qE ':(8081|1081)\s.*psiphon'; then
    ok "Psiphon activo en 8081 (HTTP) y 1081 (SOCKS)"
else
    # Solo reportar error si realmente no hay proceso psiphon escuchando
    if ! pgrep -x "psiphon" > /dev/null; then
        err "Psiphon no está corriendo. Logs:"
        tail -20 "$LOG_FILE"
        exit 1
    else
        ok "Psiphon está corriendo (verificación alternativa)"
    fi
fi
rm -f "$LOG_FILE"

# ==========================================
# 🐳 ¿DOCKER?
# ==========================================
log "🐳 ¿Configurar Docker?"
read -p "¿Usar Psiphon con Docker? (s/n): " USE_DOCKER
USE_DOCKER_FLAG=0

if [[ "$USE_DOCKER" =~ ^[SsYy]$ ]]; then
    USE_DOCKER_FLAG=1
    command -v docker &>/dev/null || { err "Docker no instalado."; exit 1; }
    
    echo "1) SOCKS5 (puerto 1081)"
    echo "2) HTTP   (puerto 8081)"
    read -p "Opción (1/2): " r_opt
    if [[ "$r_opt" == "2" ]]; then
        PROXY_URL="http://127.0.0.1:8081"
    else
        PROXY_URL="socks5://127.0.0.1:1081"
    fi

    mkdir -p /etc/systemd/system/docker.service.d
    cat > /etc/systemd/system/docker.service.d/psiphon-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=${PROXY_URL}"
Environment="HTTPS_PROXY=${PROXY_URL}"
Environment="NO_PROXY=localhost,127.0.0.1,::1"
EOF
    systemctl daemon-reload && systemctl restart docker && ok "Docker configurado." || err "Error con Docker."
    
    read -p "¿Probar 'docker pull hello-world'? (s/n): " r_pull
    if [[ "$r_pull" =~ ^[SsYy]$ ]]; then
        docker pull hello-world && ok "Imagen descargada." || err "Fallo en docker pull."
    fi
else
    ok "Saltando configuración de Docker."
fi

# ==========================================
# 🖥️ ¿PROXMOX VE?
# ==========================================
log "🖥️ ¿Configurar Proxmox VE?"
read -p "¿Usar Psiphon con Proxmox VE? (s/n): " USE_PROXMOX
USE_PROXMOX_FLAG=0

if [[ "$USE_PROXMOX" =~ ^[SsYy]$ ]]; then
    USE_PROXMOX_FLAG=1
    
    # Verificar si es Proxmox VE
    if [ ! -f /etc/pve/.clusterlog ] && ! command -v pveversion &>/dev/null; then
        err "Esto no parece ser un sistema Proxmox VE. Continuando de todos modos..."
    else
        ok "Detectado Proxmox VE. Configurando servicios..."
    fi
    
    # Crear directorios
    mkdir -p /etc/systemd/system/{pvedaemon,pve-container,pveproxy,pvestatd}.service.d
    
    # Configurar proxy HTTP (systemd no soporta SOCKS nativamente en Environment)
    PROXY_HTTP="http://127.0.0.1:8081"
    
    # pvedaemon (API y Web GUI)
    cat > /etc/systemd/system/pvedaemon.service.d/psiphon-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=${PROXY_HTTP}"
Environment="HTTPS_PROXY=${PROXY_HTTP}"
Environment="NO_PROXY=localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12"
EOF
    ok "Configurado pvedaemon (Web GUI/API)"
    
    # pve-container (gestión de LXC y descargas OCI)
    cat > /etc/systemd/system/pve-container.service.d/psiphon-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=${PROXY_HTTP}"
Environment="HTTPS_PROXY=${PROXY_HTTP}"
Environment="NO_PROXY=localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12"
EOF
    ok "Configurado pve-container (LXC/OCI)"
    
    # pveproxy (proxy de la web)
    cat > /etc/systemd/system/pveproxy.service.d/psiphon-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=${PROXY_HTTP}"
Environment="HTTPS_PROXY=${PROXY_HTTP}"
Environment="NO_PROXY=localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12"
EOF
    ok "Configurado pveproxy (Web Proxy)"
    
    # pvestatd (estadísticas y almacenamiento)
    cat > /etc/systemd/system/pvestatd.service.d/psiphon-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=${PROXY_HTTP}"
Environment="HTTPS_PROXY=${PROXY_HTTP}"
Environment="NO_PROXY=localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12"
EOF
    ok "Configurado pvestatd (Storage/Stats)"
    
    # Recargar y reiniciar servicios
    log "Aplicando cambios en servicios de Proxmox..."
    systemctl daemon-reload
    
    SERVICES_TO_RESTART=""
    systemctl is-active --quiet pvedaemon && SERVICES_TO_RESTART="$SERVICES_TO_RESTART pvedaemon"
    systemctl is-active --quiet pve-container && SERVICES_TO_RESTART="$SERVICES_TO_RESTART pve-container"
    systemctl is-active --quiet pveproxy && SERVICES_TO_RESTART="$SERVICES_TO_RESTART pveproxy"
    systemctl is-active --quiet pvestatd && SERVICES_TO_RESTART="$SERVICES_TO_RESTART pvestatd"
    
    if [ -n "$SERVICES_TO_RESTART" ]; then
        for svc in $SERVICES_TO_RESTART; do
            systemctl restart $svc && ok "Reiniciado $svc" || err "Error al reiniciar $svc"
        done
    else
        # Si los servicios no están activos (modo standalone), al menos recargamos
        ok "Servicios recargados (algunos pueden no estar activos en este modo)"
    fi
    
    # Verificar configuración
    log "Verificando variables de entorno en servicios..."
    if systemctl show pvedaemon 2>/dev/null | grep -q "HTTP_PROXY=http://127.0.0.1:8081"; then
        ok "✓ pvedaemon tiene proxy configurado"
    fi
    if systemctl show pve-container 2>/dev/null | grep -q "HTTP_PROXY=http://127.0.0.1:8081"; then
        ok "✓ pve-container tiene proxy configurado"
    fi
    
    # Test de descarga OCI
    read -p "¿Probar descarga de imagen OCI (AdGuard Home)? (s/n): " r_test
    if [[ "$r_test" =~ ^[SsYy]$ ]]; then
        log "Probando acceso a Docker Hub..."
        if timeout 15 curl -s -x http://127.0.0.1:8081 https://registry-1.docker.io/v2/ -o /dev/null; then
            ok "✓ Conexión a Docker Hub exitosa (HTTP 200/401 es normal)"
        else
            err "✗ No se puede conectar a Docker Hub"
        fi
        
        log "Para probar la descarga completa:"
        echo "  1. Ve a la Web GUI: https://$(hostname -I | awk '{print $1}'):8006"
        echo "  2. Selecciona tu nodo → CT Templates → Download"
        echo "  3. Reference: adguard/adguardhome"
        echo "  4. Tag: latest"
        echo "  5. Click en Download (ignora el error de 'Query Tags')"
    fi
else
    ok "Saltando configuración de Proxmox VE."
fi

# ==========================================
# 🔄 SERVICIO SYSTEMD PARA PSIPHON
# ==========================================
log "🔄 Configuración de Inicio Automático"
read -p "¿Habilitar servicio psiphon.service? (s/n): " AUTO
if [[ "$AUTO" =~ ^[SsYy]$ ]]; then
    cat > /etc/systemd/system/psiphon.service <<EOF
[Unit]
Description=Psiphon Tunnel Service
After=network.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${PSI_BIN} -config ${CFG}
Restart=on-failure
RestartSec=5
User=root
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now psiphon && ok "Servicio psiphon habilitado." || err "Error habilitando servicio."
    
    # Configurar dependencias si se usa con Docker o Proxmox
    if [[ $USE_DOCKER_FLAG -eq 1 ]]; then
        mkdir -p /etc/systemd/system/docker.service.d
        cat > /etc/systemd/system/docker.service.d/override.conf <<EOF
[Unit]
After=psiphon.service
Requires=psiphon.service
EOF
        systemctl daemon-reload && systemctl restart docker
        ok "Docker configurado para esperar a Psiphon"
    fi
    
    if [[ $USE_PROXMOX_FLAG -eq 1 ]]; then
        # Los servicios de Proxmox ya tienen la config, solo aseguramos dependencias
        log "Nota: Los servicios de Proxmox ya están configurados con proxy."
        log "Si necesitas que esperen a Psiphon, ejecuta manualmente:"
        echo "  systemctl edit pvedaemon"
        echo "  systemctl edit pve-container"
        echo "  # Agregar: After=psiphon.service"
    fi
    
    systemctl status psiphon --no-pager | head -12
else
    log "Psiphon seguirá en background. Para iniciarlo después: sudo $PSI_BIN -config $CFG &"
fi

# ==========================================
# RESUMEN FINAL
# ==========================================
echo -e "\n${BLUE}======================================================${NC}"
echo -e "${GREEN}🎉 Configuración Finalizada${NC}"
echo -e "${BLUE}======================================================${NC}\n"

echo -e "${CYAN}📊 Resumen:${NC}"
echo "  • Psiphon binario: $PSI_BIN"
echo "  • Configuración:   $CFG"
echo "  • Proxy HTTP:      127.0.0.1:8081"
echo "  • Proxy SOCKS5:    127.0.0.1:1081"

if [[ $USE_DOCKER_FLAG -eq 1 ]]; then
    echo -e "\n${CYAN}🐳 Docker:${NC}"
    echo "  • Configurado: Sí"
    echo "  • Proxy: $PROXY_URL"
fi

if [[ $USE_PROXMOX_FLAG -eq 1 ]]; then
    echo -e "\n${CYAN}🖥️  Proxmox VE:${NC}"
    echo "  • Configurado: Sí"
    echo "  • Servicios: pvedaemon, pve-container, pveproxy, pvestatd"
    echo "  • Proxy: http://127.0.0.1:8081"
    echo "  • Web GUI: https://$(hostname -I | awk '{print $1}'):8006"
fi

echo -e "\n${YELLOW}📚 Comandos útiles:${NC}"
echo "  • Estado Psiphon:    systemctl status psiphon"
echo "  • Logs Psiphon:      journalctl -u psiphon -f"
echo "  • Ver puertos:       ss -tlnp | grep -E '8081|1081'"
echo "  • Probar proxy:      curl -x socks5h://127.0.0.1:1081 https://httpbin.org/ip"

if [[ $USE_PROXMOX_FLAG -eq 1 ]]; then
    echo -e "\n${YELLOW}🖥️  Proxmox - Descarga OCI:${NC}"
    echo "  1. Abre: https://$(hostname -I | awk '{print $1}'):8006"
    echo "  2. Nodo → CT Templates → Download"
    echo "  3. Reference: adguard/adguardhome"
    echo "  4. Tag: latest"
    echo "  5. Download (ignora error de Query Tags)"
fi

echo ""