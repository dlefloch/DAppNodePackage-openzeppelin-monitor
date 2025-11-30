#!/bin/bash
# Local end-to-end testing script

set -e

echo "=========================================="
echo "Local End-to-End Testing"
echo "=========================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}⚠${NC} .env file not found"
    echo "Creating .env from .env.example..."
    cp .env.example .env
    echo ""
    echo -e "${RED}IMPORTANT:${NC} Edit .env and add your RPC endpoint:"
    echo "  RPC_ENDPOINT_1=https://mainnet.infura.io/v3/YOUR_KEY"
    echo ""
    echo "Then run this script again."
    exit 1
fi

# Load environment variables
source .env

# Validate RPC endpoint
if [[ "$RPC_ENDPOINT_1" == *"YOUR_INFURA_KEY"* ]] || [[ "$RPC_ENDPOINT_1" == *"YOUR_KEY"* ]]; then
    echo -e "${RED}✗${NC} Please set a valid RPC endpoint in .env"
    echo "  Current: $RPC_ENDPOINT_1"
    exit 1
fi

echo -e "${GREEN}✓${NC} RPC endpoint configured: $RPC_ENDPOINT_1"
echo ""

# Create local test directories
echo "Setting up local test directories..."
mkdir -p local-test-data/data local-test-data/config local-test-data/logs
echo -e "${GREEN}✓${NC} Created local-test-data/"
echo ""

# Build the image using DAppNode SDK (validates manifest and builds)
echo "Building Docker image with DAppNode SDK..."
echo "(This will take 5-10 minutes on first build)"
echo "(Using --skip_save and --skip_upload for local testing)"
echo ""

npx @dappnode/dappnodesdk build --skip_save --skip_upload

if [ $? -ne 0 ]; then
    echo -e "${RED}✗${NC} DAppNode SDK build failed"
    exit 1
fi

echo ""
echo -e "${GREEN}✓${NC} Docker build successful"
echo ""

# Stop any existing container
echo "Stopping any existing test containers..."
docker stop openzeppelin-monitor-local 2>/dev/null || true
docker rm openzeppelin-monitor-local 2>/dev/null || true
echo ""

# Start the container
echo "Starting OpenZeppelin Monitor locally..."
echo ""
echo "==========================================
Command: docker compose -f docker-compose.yml -f docker-compose.local.yml up -d
=========================================="
echo ""

docker compose -f docker-compose.yml -f docker-compose.local.yml up -d

if [ $? -ne 0 ]; then
    echo -e "${RED}✗${NC} Failed to start container"
    exit 1
fi

echo ""
echo -e "${GREEN}✓${NC} Container started"
echo ""

# Wait for container to initialize
echo "Waiting for service to initialize (30 seconds)..."
sleep 5

# Show initial logs
echo ""
echo "=========================================="
echo "Initial Logs"
echo "=========================================="
docker logs openzeppelin-monitor-local 2>&1 | head -50
echo ""

# Wait a bit more
sleep 25

echo "=========================================="
echo "Testing Endpoints"
echo "=========================================="
echo ""

# Test metrics endpoint
echo "1. Testing metrics endpoint..."
METRICS_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8082/metrics)

if [ "$METRICS_RESPONSE" == "200" ]; then
    echo -e "${GREEN}✓${NC} Metrics endpoint responding (HTTP $METRICS_RESPONSE)"
    echo ""
    echo "Sample metrics:"
    curl -s http://localhost:8082/metrics | head -20
else
    echo -e "${RED}✗${NC} Metrics endpoint not responding (HTTP $METRICS_RESPONSE)"
fi

echo ""
echo ""

# Check generated configuration
echo "2. Checking generated configuration..."
echo ""

if docker exec openzeppelin-monitor-local ls /app/config/networks/ethereum_mainnet.json >/dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} Network configuration generated"
    echo "Content:"
    docker exec openzeppelin-monitor-local cat /app/config/networks/ethereum_mainnet.json | jq . 2>/dev/null || \
    docker exec openzeppelin-monitor-local cat /app/config/networks/ethereum_mainnet.json
else
    echo -e "${RED}✗${NC} Network configuration not found"
fi

echo ""

# Check monitors
echo "3. Checking monitors..."
MONITOR_COUNT=$(docker exec openzeppelin-monitor-local ls /app/config/monitors/ 2>/dev/null | wc -l | tr -d ' ')
echo "Monitors found: $MONITOR_COUNT"
if [ $MONITOR_COUNT -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Monitors configured"
    docker exec openzeppelin-monitor-local ls -la /app/config/monitors/
else
    echo -e "${YELLOW}⚠${NC} No monitors found (expected if this is first run)"
fi

echo ""

# Check triggers
echo "4. Checking triggers..."
TRIGGER_COUNT=$(docker exec openzeppelin-monitor-local ls /app/config/triggers/ 2>/dev/null | wc -l | tr -d ' ')
echo "Triggers found: $TRIGGER_COUNT"
if [ $TRIGGER_COUNT -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Triggers configured"
    docker exec openzeppelin-monitor-local ls -la /app/config/triggers/
else
    echo -e "${YELLOW}⚠${NC} No triggers configured (normal if notification channels disabled)"
fi

echo ""
echo ""

# Summary
echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo ""
echo "Container Status:"
docker ps --filter name=openzeppelin-monitor-local --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo ""

echo -e "${BLUE}Useful Commands:${NC}"
echo ""
echo "View live logs:"
echo "  docker logs -f openzeppelin-monitor-local"
echo ""
echo "Check metrics:"
echo "  curl http://localhost:8082/metrics"
echo ""
echo "Access container shell:"
echo "  docker exec -it openzeppelin-monitor-local sh"
echo ""
echo "View configuration:"
echo "  docker exec openzeppelin-monitor-local cat /app/config/networks/ethereum_mainnet.json | jq ."
echo ""
echo "Add a custom monitor:"
echo "  docker exec -it openzeppelin-monitor-local sh"
echo "  cd /app/config/monitors"
echo "  vi my_monitor.json"
echo ""
echo "Stop and remove:"
echo "  docker compose -f docker-compose.yml -f docker-compose.local.yml down"
echo ""
echo "View local data (on host):"
echo "  ls -la local-test-data/"
echo ""

echo "=========================================="
echo ""
echo -e "${GREEN}Local testing setup complete!${NC}"
echo ""
echo "Next steps:"
echo "  1. Monitor logs: docker logs -f openzeppelin-monitor-local"
echo "  2. Create test monitor (see docs/USAGE.md)"
echo "  3. Verify events are detected"
echo "  4. Test notifications (if configured)"
echo ""
