# OpenZeppelin Monitor - DAppNode Package

Monitor blockchain activities and receive real-time notifications based on configurable conditions. Track smart contract events, transactions, and on-chain activity with alerts delivered via Slack, Discord, Telegram, or Email.

## Features

- **Real-time Monitoring**: Watch Ethereum Mainnet for specific events and transactions
- **Flexible Alerts**: Configure notifications via Slack, Discord, Telegram, or Email
- **Auto-Discovery**: Automatically detects and connects to your DAppNode execution client
- **DMS Integration**: Metrics automatically appear in DAppNode Monitoring System (DMS) Grafana
- **Easy Configuration**: User-friendly setup wizard for initial configuration
- **Extensible**: Add custom monitors by editing JSON configuration files

## Quick Start

### 1. Installation

Install this package from the DAppNode store. During installation, the setup wizard will guide you through:

- **RPC Endpoint**: Auto-discovers your local execution client (Geth, Erigon, Nethermind, Besu)
- **Notification Channels**: Configure Slack, Discord, Telegram, and/or Email alerts

### 2. Prerequisites

- **Execution Client**: Ensure you have an Ethereum Mainnet execution client running (Geth, Erigon, Nethermind, or Besu)
- **DMS Package** (Optional): Install DAppNode Monitoring System to view metrics in Grafana

### 3. Post-Installation

After installation:

1. **Metrics Endpoint**: Available at `http://openzeppelin-monitor.dappnode:8081/metrics`
2. **View Metrics**: Install DMS package and access its Grafana dashboard
3. **Add Monitors**: Create custom monitor configurations (see [USAGE.md](docs/USAGE.md))

## Architecture

This package runs a single service that:
- Polls Ethereum RPC endpoint for new blocks
- Matches events against configured monitors
- Triggers notifications when conditions are met
- Exposes Prometheus metrics for DMS

```
┌─────────────────────┐
│ OpenZeppelin Monitor│
│  - Event matching   │──┐
│  - Notifications    │  │ Metrics (:8081)
│  - RPC polling      │  │
└─────────────────────┘  │
                         ▼
                    ┌─────────┐     ┌─────────┐
                    │   DMS   │────▶│ Grafana │
                    │Prometheus│     │Dashboard│
                    └─────────┘     └─────────┘
```

## Configuration

### Notification Channels

Configure notification channels during installation or update settings later:

**Slack:**
- Get webhook URL from Slack workspace → Settings → Incoming Webhooks

**Discord:**
- Get webhook URL from Discord channel → Settings → Integrations → Webhooks

**Telegram:**
- Create bot with @BotFather to get bot token
- Get chat ID from @userinfobot

**Email:**
- Provide SMTP server details (host, port, username, password)
- Use app-specific passwords for Gmail

### Adding Custom Monitors

See [USAGE.md](docs/USAGE.md) for detailed examples of creating custom monitors.

Quick example - Monitor large USDC transfers:

```json
{
  "name": "Large USDC Transfers",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [{
    "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "events": [{
      "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
      "expressions": ["value > 100000000000"]
    }]
  }],
  "triggers": ["slack_notifications"]
}
```

Save to `/app/config/monitors/usdc_large_transfers.json` and restart the service.

## Viewing Metrics

### Via DMS (Recommended)

1. Install the DMS (DAppNode Monitoring System) package
2. Import the official Grafana dashboard from `grafana-dashboards/openzeppelin-monitor-dashboard.json`
3. Access DMS Grafana at `http://dms.dappnode:3000`
4. View the "OpenZeppelin Monitor" dashboard

**Dashboard includes:**
- Active and total monitors
- Monitors by network
- Trigger counts
- System resource usage (CPU, memory, disk)

See [grafana-dashboards/README.md](grafana-dashboards/README.md) for detailed dashboard setup and usage instructions.

### Metrics Available

- Monitor execution status and event counts
- Trigger success/failure rates
- RPC endpoint health and latency
- Block processing metrics
- Resource usage (CPU, memory, disk)

## Troubleshooting

### RPC Connection Issues

**Problem**: Monitor can't connect to execution client

**Solution**:
1. Verify execution client is running and synced
2. Check RPC endpoint in package configuration
3. Test endpoint manually:
   ```bash
   curl -X POST -H "Content-Type: application/json" \
     --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
     http://geth.dappnode:8545
   ```

### Notifications Not Working

**Problem**: Alerts not being delivered

**Solution**:
1. Check trigger configuration in `/app/config/triggers/`
2. Verify webhook URLs and credentials are correct
3. Ensure monitor's `triggers` array references correct trigger names
4. Check logs: `docker logs openzeppelin-monitor.openzeppelin-monitor.dappnode.eth`

### Monitor Not Detecting Events

**Problem**: Events happening but no alerts

**Solution**:
1. Verify monitor is not paused (`"paused": false`)
2. Check event signature matches contract ABI
3. Verify address is correct (checksummed)
4. Test expressions with lower thresholds
5. Check monitor references correct network

## File Locations

- **Data**: `/app/data` - Blockchain state and checkpoints
- **Config**: `/app/config` - Networks, monitors, and triggers
- **Logs**: `/app/logs` - Application logs
- **Monitors**: `/app/config/monitors/*.json`
- **Triggers**: `/app/config/triggers/*.json`
- **Networks**: `/app/config/networks/*.json`

## Development & Testing

### Quick Validation

Run fast validation checks before building:

```bash
./test-quick.sh
```

Validates files, JSON/YAML syntax, and package configuration (~5 seconds).

### Local End-to-End Testing

Test the complete package locally with Docker:

```bash
# 1. Configure RPC endpoint
cp .env.example .env
# Edit .env and add your Infura/Alchemy endpoint

# 2. Run full test
./test-local.sh
```

Builds, runs, and validates the complete package (~10 minutes). See [docs/LOCAL-TESTING.md](docs/LOCAL-TESTING.md) for details.

### Building Package

```bash
# Build for DAppNode deployment
npx @dappnode/dappnodesdk build

# Install via IPFS hash from build output
```

See [docs/TESTING.md](docs/TESTING.md) for comprehensive testing guide.

## Resources

- **OpenZeppelin Monitor Docs**: https://docs.openzeppelin.com/monitor/
- **GitHub Repository**: https://github.com/OpenZeppelin/openzeppelin-monitor
- **Usage Guide**: [docs/USAGE.md](docs/USAGE.md)
- **Configuration Reference**: [docs/CONFIGURATION.md](docs/CONFIGURATION.md)
- **DAppNode Forum**: https://discourse.dappnode.io/

## Support

For issues and questions:
- **Package Issues**: https://github.com/dappnode/DAppNodePackage-openzeppelin-monitor/issues
- **OpenZeppelin Monitor**: https://github.com/OpenZeppelin/openzeppelin-monitor/issues
- **DAppNode Support**: https://discourse.dappnode.io/

## License

This DAppNode package wraps OpenZeppelin Monitor, which is licensed under AGPL-3.0.
