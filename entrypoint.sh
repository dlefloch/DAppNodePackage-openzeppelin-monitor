#!/bin/bash
set -e

# Ensure all required directories exist (especially for mounted volumes)
mkdir -p /app/data /app/config /app/logs \
    /app/config/networks /app/config/monitors /app/config/triggers

echo "=========================================="
echo "OpenZeppelin Monitor - DAppNode Package"
echo "=========================================="
echo ""

# List of possible DAppNode execution clients
POSSIBLE_CLIENTS=(
  "http://geth.dappnode:8545"
  "http://erigon.dnp.dappnode.eth:8545"
  "http://nethermind.public.dappnode.eth:8545"
  "http://besu.public.dappnode.eth:8545"
)

# Function to check if RPC endpoint is responsive
check_rpc_endpoint() {
  local endpoint=$1
  curl -sf -X POST -H "Content-Type: application/json" \
    --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
    --connect-timeout 5 \
    "$endpoint" > /dev/null 2>&1
  return $?
}

# ====================================
# RPC Endpoint Auto-Discovery
# ====================================
echo "RPC Endpoint Configuration:"
echo "  Primary: $RPC_ENDPOINT_1"

# Auto-discover if using default Geth endpoint
if [[ "$RPC_ENDPOINT_1" == "http://geth.dappnode:8545" ]]; then
  echo "  Attempting auto-discovery of local execution client..."

  for client in "${POSSIBLE_CLIENTS[@]}"; do
    echo "    Checking $client..."
    if check_rpc_endpoint "$client"; then
      echo "    ✓ Found responsive execution client: $client"
      export RPC_ENDPOINT_1="$client"
      break
    else
      echo "    ✗ Not responding"
    fi
  done
fi

# Validate final RPC endpoint
echo ""
echo "Validating RPC endpoint: $RPC_ENDPOINT_1"
if ! check_rpc_endpoint "$RPC_ENDPOINT_1"; then
  echo "ERROR: RPC endpoint $RPC_ENDPOINT_1 is not responsive"
  echo ""
  echo "Please configure a valid RPC endpoint in package settings."
  echo "The endpoint should be an Ethereum Mainnet JSON-RPC endpoint."
  exit 1
fi

echo "✓ RPC endpoint validated successfully"
echo ""

# ====================================
# Generate Network Configuration
# ====================================
echo "Generating network configuration..."

# Build RPC URLs array
RPC_URLS_JSON='[{"type_": "rpc", "url": {"type": "plain", "value": "'"$RPC_ENDPOINT_1"'"}, "weight": 100}'

# Add backup endpoint if provided
if [[ -n "$RPC_ENDPOINT_2" ]]; then
  RPC_URLS_JSON="${RPC_URLS_JSON}, {\"type_\": \"rpc\", \"url\": {\"type\": \"plain\", \"value\": \"$RPC_ENDPOINT_2\"}, \"weight\": 50}"
  echo "  Using backup RPC endpoint: $RPC_ENDPOINT_2"
fi

RPC_URLS_JSON="${RPC_URLS_JSON}]"

# Generate network config using envsubst
export RPC_URLS_JSON
envsubst < /app/config-templates/networks/ethereum_mainnet.json.template \
  > /app/config/networks/ethereum_mainnet.json

echo "✓ Network configuration created: /app/config/networks/ethereum_mainnet.json"
echo ""

# ====================================
# Generate Trigger Configurations
# ====================================
echo "Generating trigger configurations..."

TRIGGERS_CREATED=0

# Slack
if [[ "$ENABLE_SLACK" == "true" ]] && [[ -n "$SLACK_WEBHOOK_URL" ]]; then
  echo "  Configuring Slack notifications..."
  envsubst < /app/config-templates/triggers/slack.json.template \
    > /app/config/triggers/slack.json
  echo "  ✓ Slack trigger created"
  TRIGGERS_CREATED=$((TRIGGERS_CREATED + 1))
fi

# Discord
if [[ "$ENABLE_DISCORD" == "true" ]] && [[ -n "$DISCORD_WEBHOOK_URL" ]]; then
  echo "  Configuring Discord notifications..."
  envsubst < /app/config-templates/triggers/discord.json.template \
    > /app/config/triggers/discord.json
  echo "  ✓ Discord trigger created"
  TRIGGERS_CREATED=$((TRIGGERS_CREATED + 1))
fi

# Telegram
if [[ "$ENABLE_TELEGRAM" == "true" ]] && [[ -n "$TELEGRAM_BOT_TOKEN" ]] && [[ -n "$TELEGRAM_CHAT_ID" ]]; then
  echo "  Configuring Telegram notifications..."
  envsubst < /app/config-templates/triggers/telegram.json.template \
    > /app/config/triggers/telegram.json
  echo "  ✓ Telegram trigger created"
  TRIGGERS_CREATED=$((TRIGGERS_CREATED + 1))
fi

# Email
if [[ "$ENABLE_EMAIL" == "true" ]] && [[ -n "$EMAIL_SMTP_HOST" ]]; then
  echo "  Configuring Email notifications..."
  envsubst < /app/config-templates/triggers/email.json.template \
    > /app/config/triggers/email.json
  echo "  ✓ Email trigger created"
  TRIGGERS_CREATED=$((TRIGGERS_CREATED + 1))
fi

if [[ $TRIGGERS_CREATED -eq 0 ]]; then
  echo "  ⚠ No notification channels configured"
  echo "  Configure notification channels in package settings to receive alerts"
else
  echo "✓ $TRIGGERS_CREATED notification channel(s) configured"
fi

echo ""

# ====================================
# Configuration Summary
# ====================================
echo "=========================================="
echo "Configuration Summary:"
echo "=========================================="
echo "  RPC Endpoint: $RPC_ENDPOINT_1"
echo "  Notification Channels: $TRIGGERS_CREATED"
echo "  Monitors: $(ls -1 /app/config/monitors/*.json 2>/dev/null | wc -l | tr -d ' ')"
echo "  Data Directory: /app/data"
echo "  Metrics Endpoint: http://0.0.0.0:8081/metrics"
echo "=========================================="
echo ""

# ====================================
# Start OpenZeppelin Monitor
# ====================================
echo "Starting OpenZeppelin Monitor..."
echo ""

# Set environment variables
export RUST_LOG=${RUST_LOG:-info}
export MONITOR_DATA_DIR=/app/data
export LOG_DATA_DIR=/app/logs

# Execute the monitor with metrics enabled on all interfaces
# EXTRA_OPTS allows users to add custom flags via DAppNode UI
exec /app/openzeppelin-monitor \
  --metrics \
  --metrics-address 0.0.0.0:8081 \
  $EXTRA_OPTS
