#!/usr/bin/env bash
# ==============================================================================
# MCore Sovereign Box — End-to-End Terminal Ecosystem Check (eco.sh)
# Domain : dev.meticulouscore.net
# Host   : MCORE-FDR-AIS-001 | Dir: /home/mcoreai/mcoreai-gcp-engine
# Path   : Domain -> Cloudflare DNS -> CF Tunnel -> Ingress -> Origin IP:Port -> App
# ==============================================================================
set -euo pipefail

DOMAIN="dev.meticulouscore.net"
BASE_DIR="/home/mcoreai/mcoreai-gcp-engine"
LOG_FILE="${BASE_DIR}/eco-audit-$(date +%Y%m%d-%H%M%S).log"

exec > >(tee -a "${LOG_FILE}") 2>&1

echo "=================================================================="
echo " [ MCORE SOVEREIGN BOX ]  |  dev.meticulouscore.net"
echo " Host: $(hostname) | User: $(whoami) | $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo " Log : ${LOG_FILE}"
echo "=================================================================="

# [1/7] Multi-Interface Host Networking
echo -e "\n=== [1/7] HOST INTERFACES & FIREWALL (UFW) ==="
ip -br addr show | grep -E "lo|eth|br-|docker" || true
if command -v ufw >/dev/null 2>&1; then
  sudo ufw status 2>/dev/null || echo "Note: Run with sudo to inspect ufw rules"
else
  echo "ufw not installed"
fi

# [2/7] Domain -> Cloudflare DNS
echo -e "\n=== [2/7] DOMAIN -> CLOUDFLARE DNS (${DOMAIN}) ==="
if command -v dig >/dev/null 2>&1; then
  echo "A/AAAA : $(dig +short "${DOMAIN}" A AAAA | tr '\n' ' ')"
  echo "CNAME  : $(dig +short "${DOMAIN}" CNAME | tr '\n' ' ')"
else
  getent hosts "${DOMAIN}" || echo "DNS lookup failed"
fi

# [3/7] Docker Containers & Internal Multi-Interface IPs
echo -e "\n=== [3/7] DOCKER CONTAINERS & mcore-net / mcore-edge IPs ==="
if command -v docker >/dev/null 2>&1; then
  docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "NAMES|mcore-" || echo "No mcore-* containers found"
  for c in mcore-cloudflared mcore-py-engine mcore-rs-gateway mcore-webcli; do
    if docker ps -a --format '{{.Names}}' | grep -qx "${c}"; then
      printf "  %-18s -> " "${c}"
      docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}:{{$v.IPAddress}} {{end}}' "${c}"
    fi
  done
else
  echo "Docker not installed or not in PATH"
fi

# [4/7] Cloudflare Tunnel & Ingress Rule Validation
echo -e "\n=== [4/7] CLOUDFLARE TUNNEL & INGRESS VALIDATION ==="
if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -qx "mcore-cloudflared"; then
  docker exec mcore-cloudflared cloudflared tunnel ingress validate 2>&1 || true
  docker logs --tail 8 mcore-cloudflared 2>&1 || true
else
  echo "mcore-cloudflared container is not running"
  if [ -f "${BASE_DIR}/cloudflared/config.yml" ]; then
    echo "Local config.yml found at ${BASE_DIR}/cloudflared/config.yml"
  else
    echo "Missing ${BASE_DIR}/cloudflared/config.yml"
  fi
fi

# [5/7] Origin IP:Port -> Local Microservices
echo -e "\n=== [5/7] ORIGIN IP:PORT -> APPLICATION SERVICES ==="
curl -sf http://127.0.0.1:8001/health && echo " [py-engine :8001 OK]" || echo " [py-engine :8001 DOWN]"
curl -sf http://127.0.0.1:8080/health && echo " [rs-gateway :8080 OK]" || echo " [rs-gateway :8080 DOWN]"
HTTP_WEB=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:3000 || echo "000")
echo " [webcli :3000] HTTP ${HTTP_WEB}"

# [6/7] Public Edge Check via Cloudflare
echo -e "\n=== [6/7] PUBLIC EDGE CHECK (https://${DOMAIN}) ==="
curl -sI --max-time 8 "https://${DOMAIN}" | grep -iE "HTTP/|server:|cf-ray:" || echo "Edge unreachable"
curl -sf --max-time 8 "https://${DOMAIN}/api/health" && echo " [Edge /api/health OK]" || echo " [Edge /api/health pending route]"

# [7/7] Git Repository Sync Status
echo -e "\n=== [7/7] REPOSITORY STATUS ==="
cd "${BASE_DIR}" && git status -sb || true

echo -e "\n=================================================================="
echo " ECO AUDIT COMPLETE — Saved to: ${LOG_FILE}"
echo "=================================================================="
