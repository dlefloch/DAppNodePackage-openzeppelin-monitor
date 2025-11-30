# Testing Guide for OpenZeppelin Monitor DAppNode Package

Complete guide for testing the package at different stages of development.

## Table of Contents

- [Quick Validation](#quick-validation)
- [Local Docker Testing](#local-docker-testing)
- [DAppNode SDK Build](#dappnode-sdk-build)
- [Install on DAppNode](#install-on-dappnode)
- [Functional Testing](#functional-testing)
- [Debugging](#debugging)

---

## Quick Validation

### 1. Validate JSON Files

```bash
# Validate dappnode_package.json
cat dappnode_package.json | jq . > /dev/null && echo "✓ Valid JSON" || echo "✗ Invalid JSON"

# Validate docker compose.yml
docker compose config > /dev/null && echo "✓ Valid docker compose" || echo "✗ Invalid docker compose"

# Validate setup-wizard.yml
python3 -c "import yaml, sys; yaml.safe_load(open('setup-wizard.yml'))" && echo "✓ Valid YAML" || echo "✗ Invalid YAML"
```

### 2. Check File Permissions

```bash
# entrypoint.sh must be executable
chmod +x entrypoint.sh

# Verify
ls -l entrypoint.sh
```

### 3. Validate Configuration Templates

```bash
# Check all templates exist
for file in config-templates/networks/*.template \
            config-templates/monitors/*.template \
            config-templates/triggers/*.template; do
  echo "Checking $file..."
  [ -f "$file" ] && echo "  ✓ Exists" || echo "  ✗ Missing"
done
```

**Expected output:**
```
Checking config-templates/networks/ethereum_mainnet.json.template...
  ✓ Exists
Checking config-templates/monitors/example_monitor.json.template...
  ✓ Exists
...
```

---

## Local Docker Testing

Test the Docker image build without DAppNode SDK.

### 1. Build Docker Image

```bash
# Build with default version
docker build -t openzeppelin-monitor-test:latest .

# Build with specific version
docker build --build-arg MONITOR_VERSION=v0.2.0 -t openzeppelin-monitor-test:0.2.0 .
```

**Expected:**
- Build completes without errors
- Takes 5-10 minutes on first build
- Final image size ~150MB

### 2. Test Build Output

```bash
# Check image exists
docker images | grep openzeppelin-monitor-test

# Inspect image layers
docker history openzeppelin-monitor-test:latest

# Check image size
docker images openzeppelin-monitor-test:latest --format "{{.Size}}"
```

### 3. Test Entrypoint Script

Test the entrypoint without starting the full service:

```bash
# Test entrypoint script syntax
docker run --rm openzeppelin-monitor-test:latest bash -n /app/entrypoint.sh
echo $?  # Should be 0

# Test with dry-run (will fail at RPC check, but that's expected)
docker run --rm \
  -e RPC_ENDPOINT_1=http://localhost:8545 \
  -e ENABLE_SLACK=false \
  openzeppelin-monitor-test:latest /bin/bash -c "cat /app/entrypoint.sh"
```

### 4. Test with Mock RPC

Run with environment variables but expect RPC failure (normal without real endpoint):

```bash
docker run --rm \
  -e RPC_ENDPOINT_1=http://invalid-endpoint:8545 \
  -e RUST_LOG=debug \
  -e ENABLE_SLACK=false \
  -e ENABLE_DISCORD=false \
  -e ENABLE_TELEGRAM=false \
  -e ENABLE_EMAIL=false \
  openzeppelin-monitor-test:latest
```

**Expected output:**
```
==========================================
OpenZeppelin Monitor - DAppNode Package
==========================================

RPC Endpoint Configuration:
  Primary: http://invalid-endpoint:8545
  Attempting auto-discovery of local execution client...
    Checking http://geth.dappnode:8545...
    ✗ Not responding
    ...
ERROR: RPC endpoint http://invalid-endpoint:8545 is not responsive
```

This is **expected** - proves entrypoint script works!

---

## DAppNode SDK Build

Build the complete DAppNode package.

### 1. Build Package

```bash
# Full build (creates IPFS release)
dappnodesdk build

# Quick build (skip upload, for testing)
dappnodesdk build --skip_upload

# Fastest build (skip save and upload)
dappnodesdk build --skip_save --skip_upload
```

**Expected output:**
```
Building DAppNode package...
✔ Validating manifest
✔ Building Docker image
✔ Creating package
✔ Uploading to IPFS
✔ Package built successfully

IPFS hash: /ipfs/QmXXXXXXXXXXXXXXXXXXXXXXXXX
```

### 2. Check Build Artifacts

```bash
# List build artifacts
ls -lh build_*

# Check contents
tar -tzf build_*.tar.xz | head -20
```

**Expected files:**
```
build_0.1.0/
  docker-compose.yml
  openzeppelin-monitor.dnp.dappnode.eth_0.1.0_linux-amd64.txz
  openzeppelin-monitor.dnp.dappnode.eth_0.1.0_linux-arm64.txz
  dappnode_package.json
  avatar.png
  setup-wizard.json
```

### 3. Validate Build Manifest

```bash
# Extract and check manifest
tar -xzf build_*/openzeppelin-monitor.dnp.dappnode.eth_*.tar.xz -O dappnode_package.json | jq .

# Verify version matches
cat dappnode_package.json | jq -r .version
```

---

## Install on DAppNode

Install and test on actual DAppNode.

### 1. Install via IPFS Hash

**From DAppNode UI:**
1. Go to "Packages" → "Install"
2. Select "Install via IPFS"
3. Paste IPFS hash from build output
4. Click "Install"

**From CLI:**
```bash
# Using DAppNode CLI
dappnodesdk publish --ipfs_hash QmXXXXXXXXXXXXXXXXXXXXXXXXX
```

### 2. Configure During Installation

Setup wizard will prompt for:

**Test with minimal config:**
- RPC Endpoint: Leave default (auto-discovery)
- Slack: Disabled
- Discord: Disabled
- Telegram: Disabled
- Email: Disabled

### 3. Verify Installation

```bash
# Check container is running
docker ps | grep openzeppelin-monitor

# Check logs
docker logs -f openzeppelin-monitor.openzeppelin-monitor.dappnode.eth

# Check metrics endpoint
curl http://openzeppelin-monitor.dappnode:8081/metrics
```

**Expected logs:**
```
==========================================
OpenZeppelin Monitor - DAppNode Package
==========================================

RPC Endpoint Configuration:
  Primary: http://geth.dappnode:8545
  Attempting auto-discovery of local execution client...
    Checking http://geth.dappnode:8545...
    ✓ Found responsive execution client: http://geth.dappnode:8545

✓ RPC endpoint validated successfully

Generating network configuration...
✓ Network configuration created: /app/config/networks/ethereum_mainnet.json

Generating trigger configurations...
  ⚠ No notification channels configured

Configuration Summary:
==========================================
  RPC Endpoint: http://geth.dappnode:8545
  Notification Channels: 0
  Monitors: 1
  Metrics Endpoint: http://0.0.0.0:8081/metrics
==========================================

Starting OpenZeppelin Monitor...
```

---

## Functional Testing

Test actual monitoring functionality.

### 1. Test RPC Connection

```bash
# From within container
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  http://geth.dappnode:8545
```

**Expected:**
```json
{"jsonrpc":"2.0","id":1,"result":"0x123456"}
```

### 2. Test Configuration Generation

```bash
# Check generated network config
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  cat /app/config/networks/ethereum_mainnet.json | jq .

# Check monitors
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  ls -la /app/config/monitors/

# Check triggers
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  ls -la /app/config/triggers/
```

### 3. Test Metrics Endpoint

```bash
# Check metrics are exposed
curl http://openzeppelin-monitor.dappnode:8081/metrics

# Or from within DAppNode
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  curl localhost:8081/metrics
```

**Expected output:**
```
# HELP monitor_events_detected Total events detected by monitors
# TYPE monitor_events_detected counter
monitor_events_detected{monitor="example"} 0

# HELP monitor_triggers_executed Total trigger executions
# TYPE monitor_triggers_executed counter
monitor_triggers_executed{trigger="slack"} 0
...
```

### 4. Test DMS Integration

**Prerequisites:** DMS package installed

```bash
# Check DMS can scrape metrics
docker exec dms.dnp.dappnode.eth curl \
  http://openzeppelin-monitor.dappnode:8081/metrics
```

**In DMS Grafana:**
1. Navigate to DMS Grafana (port 3000)
2. Go to "Explore"
3. Query: `monitor_events_detected`
4. Should see OpenZeppelin Monitor metrics

### 5. Test Custom Monitor

Create a test monitor that will trigger immediately:

```bash
# Create test monitor via docker exec
docker exec -it openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh -c '
cat > /app/config/monitors/test_usdc.json <<EOF
{
  "name": "Test USDC Monitor",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [{
    "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "events": [{
      "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
      "expressions": []
    }]
  }],
  "triggers": []
}
EOF
'

# Restart service
docker restart openzeppelin-monitor.openzeppelin-monitor.dappnode.eth

# Watch logs for events
docker logs -f openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
```

### 6. Test Notification Channels

**Test Slack:**
```bash
# Update config via DAppNode UI:
# - Enable Slack
# - Add webhook URL
# - Restart service

# Or via CLI:
docker exec -it openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh -c '
export ENABLE_SLACK=true
export SLACK_WEBHOOK_URL=https://hooks.slack.com/services/YOUR/WEBHOOK/URL
/app/entrypoint.sh
'
```

**Create monitor with Slack trigger:**
```json
{
  "name": "Test Monitor with Slack",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [{
    "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "events": [{
      "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
      "expressions": ["value > 1000000"]
    }]
  }],
  "triggers": ["slack_notifications"]
}
```

---

## Debugging

### Common Issues and Solutions

#### 1. Build Fails - Rust Compilation Error

**Symptom:**
```
error: could not compile `openzeppelin-monitor`
```

**Solutions:**
```bash
# Check Rust version in Dockerfile
grep "FROM rust:" Dockerfile

# Try with specific Rust version
docker build --build-arg RUST_VERSION=1.90 .

# Check OpenZeppelin Monitor version
docker build --build-arg MONITOR_VERSION=v0.2.0 .
```

#### 2. Container Exits Immediately

**Check logs:**
```bash
docker logs openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
```

**Common causes:**
- RPC endpoint not accessible
- Invalid configuration
- Missing environment variables

**Debug:**
```bash
# Run with shell instead of entrypoint
docker run -it --rm --entrypoint /bin/bash openzeppelin-monitor-test:latest

# Check files exist
ls -la /app/
ls -la /app/config-templates/

# Test RPC manually
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  http://geth.dappnode:8545
```

#### 3. Metrics Not Available

**Check metrics endpoint:**
```bash
# Test from host
curl http://openzeppelin-monitor.dappnode:8081/metrics

# Test from container
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  curl localhost:8081/metrics

# Check port is exposed
docker port openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
```

**Check firewall/network:**
```bash
# Check container is on correct network
docker inspect openzeppelin-monitor.openzeppelin-monitor.dappnode.eth | jq '.[0].NetworkSettings.Networks'
```

#### 4. Configuration Not Generated

**Check entrypoint script execution:**
```bash
# View entrypoint logs
docker logs openzeppelin-monitor.openzeppelin-monitor.dappnode.eth 2>&1 | grep "Generating"

# Check generated files exist
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  ls -la /app/config/networks/ /app/config/monitors/ /app/config/triggers/

# Verify environment variables
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth env | grep -E "(RPC_|ENABLE_|SLACK_|DISCORD_)"
```

#### 5. DMS Not Scraping Metrics

**Check DMS configuration:**
```bash
# Check Prometheus targets
# Access DMS Prometheus: http://prometheus.dms.dnp.dappnode.eth:9090/targets

# Test scrape manually from DMS
docker exec dms.dnp.dappnode.eth curl \
  http://openzeppelin-monitor.dappnode:8081/metrics
```

**Check service discovery:**
```bash
# DNS resolution from DMS
docker exec dms.dnp.dappnode.eth \
  nslookup openzeppelin-monitor.openzeppelin-monitor.dappnode
```

---

## Testing Checklist

Use this checklist for complete testing:

### Build Phase
- [ ] `dappnode_package.json` is valid JSON
- [ ] `docker compose.yml` is valid YAML
- [ ] `setup-wizard.yml` is valid YAML
- [ ] `entrypoint.sh` has execute permissions
- [ ] All config templates exist
- [ ] Docker image builds successfully
- [ ] Final image size is reasonable (~150MB)

### Installation Phase
- [ ] Package installs without errors
- [ ] Setup wizard displays correctly
- [ ] Container starts successfully
- [ ] RPC auto-discovery works
- [ ] Configuration files are generated

### Functional Phase
- [ ] Metrics endpoint responds (`:8081/metrics`)
- [ ] RPC connection works
- [ ] Example monitor is created
- [ ] DMS can scrape metrics (if DMS installed)
- [ ] Custom monitor can be added
- [ ] Service survives restart

### Notification Phase
- [ ] Slack notifications work (if configured)
- [ ] Discord notifications work (if configured)
- [ ] Telegram notifications work (if configured)
- [ ] Email notifications work (if configured)

### Integration Phase
- [ ] Metrics visible in DMS Grafana
- [ ] Real events are detected
- [ ] Triggers execute successfully
- [ ] Logs are accessible
- [ ] Backup/restore works

---

## Performance Testing

### Resource Usage

Monitor resource consumption:

```bash
# Check CPU and memory usage
docker stats openzeppelin-monitor.openzeppelin-monitor.dappnode.eth

# Check disk usage
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  du -sh /app/data /app/logs

# Check file descriptor usage
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth \
  sh -c "ls -1 /proc/self/fd | wc -l"
```

**Expected:**
- CPU: 1-5% average
- Memory: 500MB-1GB
- Disk: 100MB-1GB (depends on block storage)
- File descriptors: < 1000

### Load Testing

Test with high event volume:

1. Monitor multiple active contracts
2. Lower thresholds to trigger more events
3. Monitor resource usage
4. Check no events are missed

---

## Automated Testing Scripts

Two testing scripts are provided for different purposes:

### Quick Validation (test-quick.sh)

Fast validation script (~5 seconds) for pre-build checks:

```bash
./test-quick.sh
```

**What it checks:**
- Required files exist (Dockerfile, docker-compose.yml, etc.)
- JSON/YAML syntax validity
- File permissions (entrypoint.sh executable)
- Docker compose configuration
- DAppNode package manifest
- Documentation files

**Use when:** Before committing changes or building package

### End-to-End Testing (test-local.sh)

Complete local testing script (~10 minutes) with real RPC endpoint:

```bash
# Configure RPC endpoint first
cp .env.example .env
# Edit .env and add your RPC endpoint

# Run full test
./test-local.sh
```

**What it does:**
- Builds Docker image using DAppNode SDK
- Starts container locally
- Tests metrics endpoint
- Verifies configuration generation
- Checks monitor and trigger setup
- Shows logs and status

**Use when:** Before deploying to DAppNode

See [LOCAL-TESTING.md](LOCAL-TESTING.md) for detailed end-to-end testing guide.

---

## Next Steps After Testing

Once testing is complete:

1. **Build final package**: `npx @dappnode/dappnodesdk build`
2. **Test on production DAppNode** (install via IPFS hash)
3. **Import Grafana dashboard** from `grafana-dashboards/` directory
4. **Create GitHub release**
5. **Submit to DAppNode registry**

For questions or issues, refer to:
- [DAppNode Developer Docs](https://docs.dappnode.io/docs/dev/)
- [OpenZeppelin Monitor Docs](https://docs.openzeppelin.com/monitor/)
