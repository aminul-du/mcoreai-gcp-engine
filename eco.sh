#!/usr/bin/env bash
set -euo pipefail

DOMAIN="${MCORE_DOMAIN:-dev.meticulouscore.net}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="${MCORE_ENGINE_DIR:-$SCRIPT_DIR}"
LOG_DIR="${MCORE_LOG_DIR:-${HOME}/.local/share/mcore/eco-logs}"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/eco-audit-$(date -u +%Y%m%d-%H%M%S).log"

exec > >(tee -a "${LOG_FILE}") 2>&1

echo "=================================================================="
echo " [ MCORE SOVEREIGN BOX ]  |  ${DOMAIN}"
echo " Host: $(hostname) | User: $(whoami) | $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo " Dir : ${BASE_DIR}"
echo " Log : ${LOG_FILE}"
echo "=================================================================="

echo -e "\n=== [1/7] HOST INTERFACES & FIREWALL (UFW) ==="
ip -br addr show | grep -E "lo|eth|br-|docker" || true
if command -v ufw >/dev/null 2>&1; then
  if sudo -n true 2>/dev/null; then
    sudo -n ufw status || true
  else
    echo "Note: non-interactive sudo unavailable; skipping ufw status"
  fi
else
  echo "ufw not installed"
fi

echo -e "\n=== [2/7] DOMAIN -> CLOUDFLARE DNS (${DOMAIN}) ==="
if command -v dig >/dev/null 2>&1; then
  echo "A/AAAA : $(dig +short "${DOMAIN}" A AAAA | tr '\n' ' ')"
  echo "CNAME  : $(dig +short "${DOMAIN}" CNAME | tr '\n' ' ')"
else
  getent hosts "${DOMAIN}" || echo "DNS lookup failed"
fi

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

echo -e "\n=== [5/7] ORIGIN IP:PORT -> APPLICATION SERVICES ==="
curl -sf http://127.0.0.1:8001/health && echo " [py-engine :8001 OK]" || echo " [py-engine :8001 DOWN]"
curl -sf http://127.0.0.1:8080/health && echo " [rs-gateway :8080 OK]" || echo " [rs-gateway :8080 DOWN]"
HTTP_WEB=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:3000 || echo "000")
echo " [webcli :3000] HTTP ${HTTP_WEB}"

echo -e "\n=== [6/7] PUBLIC EDGE CHECK (https://${DOMAIN}) ==="
curl -sI --max-time 8 "https://${DOMAIN}" | grep -iE "HTTP/|server:|cf-ray:" || echo "Edge unreachable"
curl -sf --max-time 8 "https://${DOMAIN}/api/health" && echo " [Edge /api/health OK]" || echo " [Edge /api/health pending route]"

echo -e "\n=== [7/7] REPOSITORY STATUS ==="
git -C "${BASE_DIR}" status -sb || true

echo -e "\n=================================================================="
echo " ECO AUDIT COMPLETE — Saved to: ${LOG_FILE}"
echo "=================================================================="
