# Local End-to-End Testing Guide

Test the complete OpenZeppelin Monitor package locally using Docker before deploying to DAppNode.

## Quick Start

### 1. Get an RPC Endpoint

Get a free Ethereum Mainnet RPC endpoint from:
- **Infura**: https://infura.io/ (recommended)
- **Alchemy**: https://www.alchemy.com/
- **QuickNode**: https://www.quicknode.com/

Example endpoint format:
```
https://mainnet.infura.io/v3/YOUR_PROJECT_ID
```

### 2. Configure Environment

```bash
# Copy example environment file
cp .env.example .env

# Edit .env and add your RPC endpoint
nano .env  # or vim, code, etc.
```

Update this line in `.env`:
```bash
RPC_ENDPOINT_1=https://mainnet.infura.io/v3/YOUR_ACTUAL_KEY_HERE
```

### 3. Run Automated Test

```bash
# Run the automated local testing script
./test-local.sh
```

This script will:
- ✅ Build the Docker image (5-10 minutes)
- ✅ Start the container with your RPC endpoint
- ✅ Verify configuration generation
- ✅ Test metrics endpoint
- ✅ Show initial logs

## Manual Testing

### Build and Run

```bash
# Build the image
docker build -t openzeppelin-monitor-local:test .

# Start with docker compose
docker compose -f docker-compose.yml -f docker-compose.local.yml up -d

# View logs
docker logs -f openzeppelin-monitor-local
```

### Expected Output

**Successful startup logs:**
```
==========================================
OpenZeppelin Monitor - DAppNode Package
==========================================

RPC Endpoint Configuration:
  Primary: https://mainnet.infura.io/v3/...
  Attempting auto-discovery of local execution client...
    Checking http://geth.dappnode:8545...
    ✗ Not responding
    ...
  Using configured endpoint: https://mainnet.infura.io/v3/...

✓ RPC endpoint validated successfully

Generating network configuration...
✓ Network configuration created

Configuration Summary:
==========================================
  RPC Endpoint: https://mainnet.infura.io/v3/...
  Notification Channels: 0
  Monitors: 1
  Metrics Endpoint: http://0.0.0.0:8081/metrics
==========================================

Starting OpenZeppelin Monitor...
[INFO] Monitor service started
[INFO] Polling ethereum_mainnet every 30 seconds
```

## Testing Scenarios

### Scenario 1: Basic Functionality

**Verify service is running:**
```bash
# Check container status
docker ps | grep openzeppelin-monitor-local

# Check metrics endpoint
curl http://localhost:8081/metrics

# View logs
docker logs -f openzeppelin-monitor-local
```

**Expected metrics:**
```
# HELP monitor_events_detected Total events detected
# TYPE monitor_events_detected counter
monitor_events_detected{monitor="example"} 0

# HELP rpc_requests_total Total RPC requests
# TYPE rpc_requests_total counter
rpc_requests_total{network="ethereum_mainnet"} 42
```

### Scenario 2: Test with Real Monitor

Create a monitor for USDC transfers:

```bash
# Access container shell
docker exec -it openzeppelin-monitor-local sh

# Create monitor
cat > /app/config/monitors/usdc_test.json << 'EOF'
{
  "name": "USDC Transfers >$10k",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [{
    "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "events": [{
      "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
      "expressions": ["value > 10000000000"]
    }]
  }],
  "triggers": []
}
EOF

# Exit and restart
exit
docker restart openzeppelin-monitor-local

# Watch for events
docker logs -f openzeppelin-monitor-local
```

**Expected:**
- Monitor starts processing blocks
- Events detected and logged
- Metrics updated with event counts

### Scenario 3: Test with Notifications

**Enable Slack notifications:**

1. Get Slack webhook URL from your workspace
2. Update `.env`:
   ```bash
   ENABLE_SLACK=true
   SLACK_WEBHOOK_URL=https://hooks.slack.com/services/YOUR/WEBHOOK/URL
   ```
3. Restart container:
   ```bash
   docker compose -f docker-compose.yml -f docker-compose.local.yml down
   docker compose -f docker-compose.yml -f docker-compose.local.yml up -d
   ```
4. Update monitor to use Slack trigger:
   ```json
   "triggers": ["slack_notifications"]
   ```

### Scenario 4: Performance Testing

Monitor resource usage:

```bash
# Watch resource consumption
docker stats openzeppelin-monitor-local

# Check disk usage
du -sh local-test-data/
```

**Expected:**
- CPU: 1-5% average
- Memory: 500MB-1GB
- Disk: 100MB-500MB

## Inspecting Local Data

All data is stored in `local-test-data/`:

```bash
# View directory structure
tree local-test-data/

# Check network configuration
cat local-test-data/config/networks/ethereum_mainnet.json | jq .

# Check monitors
ls -la local-test-data/config/monitors/

# Check logs
tail -f local-test-data/logs/*.log  # if LOG_MODE=file

# Check block data
ls -la local-test-data/data/
```

## Advanced Testing

### Test Different Networks

Modify `.env` to test other networks:

```bash
# Test with Sepolia testnet
RPC_ENDPOINT_1=https://sepolia.infura.io/v3/YOUR_KEY
```

Then update `config-templates/networks/ethereum_mainnet.json.template` to:
```json
{
  "chain_id": 11155111,
  "name": "Sepolia Testnet",
  ...
}
```

### Test with Multiple RPC Endpoints

```bash
# Add backup endpoint
RPC_ENDPOINT_2=https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY
```

The entrypoint script will configure both endpoints with weights.

### Test High Frequency Monitoring

Edit `config-templates/networks/ethereum_mainnet.json.template`:
```json
{
  "cron_schedule": "*/10 * * * * *",  // Poll every 10 seconds
  "max_past_blocks": 100               // Reduce lookback
}
```

### Test with Historical Events

To quickly test event detection:

1. Find a recent large USDC transfer on Etherscan
2. Note the block number (e.g., 18500000)
3. Temporarily modify network config:
   ```json
   {
     "max_past_blocks": 10000,  // Scan back 10k blocks
     ...
   }
   ```
4. Start monitor - should detect historical events

## Debugging

### Container Won't Start

**Check logs:**
```bash
docker logs openzeppelin-monitor-local
```

**Common issues:**
- Invalid RPC endpoint → Check URL and API key
- RPC rate limit → Use paid tier or add delays
- Port 8081 in use → Change port mapping in docker-compose.local.yml

### RPC Connection Issues

**Test RPC manually:**
```bash
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  https://mainnet.infura.io/v3/YOUR_KEY
```

**Expected response:**
```json
{"jsonrpc":"2.0","id":1,"result":"0x123abc"}
```

### Configuration Not Generated

**Check entrypoint execution:**
```bash
docker logs openzeppelin-monitor-local 2>&1 | grep -A 10 "Generating"
```

**Manually inspect:**
```bash
docker exec openzeppelin-monitor-local sh
ls -la /app/config/
cat /app/config/networks/ethereum_mainnet.json
```

### Metrics Endpoint Not Responding

**Check port mapping:**
```bash
docker port openzeppelin-monitor-local
```

**Test from inside container:**
```bash
docker exec openzeppelin-monitor-local curl localhost:8081/metrics
```

## Cleanup

### Stop and Remove Container

```bash
# Stop container
docker compose -f docker-compose.yml -f docker-compose.local.yml down

# Remove local data (optional)
rm -rf local-test-data/

# Remove built image (optional)
docker rmi openzeppelin-monitor-local:test
```

### Complete Reset

```bash
# Remove everything
docker compose -f docker-compose.yml -f docker-compose.local.yml down -v
rm -rf local-test-data/
docker system prune -f
```

## Testing Checklist

Before deploying to DAppNode:

- [ ] Build completes successfully
- [ ] Container starts without errors
- [ ] RPC connection works
- [ ] Configuration files generated correctly
- [ ] Metrics endpoint responds
- [ ] Example monitor loads
- [ ] Custom monitor can be added
- [ ] Events are detected (if monitoring active contracts)
- [ ] Notifications work (if configured)
- [ ] Resource usage is acceptable
- [ ] Service survives restart

## Next Steps

After successful local testing:

1. **Build DAppNode package:**
   ```bash
   dappnodesdk build
   ```

2. **Install on test DAppNode:**
   - Use IPFS hash from build output
   - Test with actual DAppNode execution client
   - Verify DMS integration

3. **Production deployment:**
   - Full functional testing
   - Monitor for several days
   - Publish to DAppNode registry

## Useful Commands Reference

```bash
# View logs (live)
docker logs -f openzeppelin-monitor-local

# View logs (last 100 lines)
docker logs --tail 100 openzeppelin-monitor-local

# Access shell
docker exec -it openzeppelin-monitor-local sh

# Check metrics
curl http://localhost:8081/metrics | grep monitor_

# Restart container
docker restart openzeppelin-monitor-local

# Check resource usage
docker stats openzeppelin-monitor-local --no-stream

# View generated config
docker exec openzeppelin-monitor-local cat /app/config/networks/ethereum_mainnet.json | jq .

# List monitors
docker exec openzeppelin-monitor-local ls -la /app/config/monitors/

# Copy file from container
docker cp openzeppelin-monitor-local:/app/config/monitors/example.json ./

# Copy file to container
docker cp ./my_monitor.json openzeppelin-monitor-local:/app/config/monitors/
```
