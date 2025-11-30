# OpenZeppelin Monitor - Configuration Reference

Complete reference for configuring OpenZeppelin Monitor on DAppNode.

## Table of Contents

- [Configuration Files](#configuration-files)
- [Network Configuration](#network-configuration)
- [Monitor Configuration](#monitor-configuration)
- [Trigger Configuration](#trigger-configuration)
- [Environment Variables](#environment-variables)
- [Advanced Configuration](#advanced-configuration)

## Configuration Files

Configuration files are located in `/app/config/`:

```
/app/config/
├── networks/
│   └── ethereum_mainnet.json    # Network/RPC configuration
├── monitors/
│   ├── monitor1.json            # Monitor definitions
│   └── monitor2.json
└── triggers/
    ├── slack.json               # Notification channel configs
    ├── discord.json
    ├── telegram.json
    └── email.json
```

## Network Configuration

**Location**: `/app/config/networks/ethereum_mainnet.json`

### Structure

```json
{
  "network_type": "EVM",
  "slug": "ethereum_mainnet",
  "name": "Ethereum Mainnet",
  "rpc_urls": [
    {
      "type_": "rpc",
      "url": {
        "type": "plain",
        "value": "http://geth.dappnode:8545"
      },
      "weight": 100
    }
  ],
  "chain_id": 1,
  "block_time_ms": 12000,
  "confirmation_blocks": 3,
  "cron_schedule": "*/30 * * * * *",
  "max_past_blocks": 1000,
  "store_blocks": true
}
```

### Fields

**network_type** (string)
- Type of blockchain network
- Options: `"EVM"`, `"Stellar"`
- Default: `"EVM"`

**slug** (string)
- Unique network identifier
- Used to reference network in monitors
- Example: `"ethereum_mainnet"`

**name** (string)
- Human-readable network name
- Example: `"Ethereum Mainnet"`

**rpc_urls** (array)
- List of RPC endpoints with weights for load balancing
- Higher weight = higher priority
- Example:
  ```json
  [
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "http://geth.dappnode:8545"},
      "weight": 100
    },
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "http://erigon.dnp.dappnode.eth:8545"},
      "weight": 50
    }
  ]
  ```

**chain_id** (number)
- Ethereum chain ID
- Mainnet: `1`
- Sepolia: `11155111`
- Holesky: `17000`

**block_time_ms** (number)
- Average block time in milliseconds
- Ethereum: `12000` (12 seconds)
- Used for polling optimization

**confirmation_blocks** (number)
- Number of confirmations before processing events
- Higher = more secure but slower
- Recommended: `3` for mainnet

**cron_schedule** (string)
- Cron expression for polling frequency
- `"*/30 * * * * *"` = every 30 seconds
- `"*/60 * * * * *"` = every 60 seconds
- Format: `seconds minutes hours day month weekday`

**max_past_blocks** (number)
- Maximum blocks to look back when catching up
- Higher = more history but more resource usage
- Recommended: `1000` for normal usage

**store_blocks** (boolean)
- Whether to store processed blocks to disk
- `true` = persist state (recommended)
- `false` = don't persist (testing only)

## Monitor Configuration

**Location**: `/app/config/monitors/*.json`

### Full Structure

```json
{
  "name": "Monitor Name",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0x...",
      "events": [
        {
          "signature": "EventName(type param1, type indexed param2)",
          "expressions": ["condition1", "condition2"]
        }
      ],
      "function_calls": [
        {
          "signature": "functionName(type param1, type param2)",
          "expressions": ["condition"]
        }
      ],
      "transactions": {
        "expressions": ["value > 1000000000000000000"]
      }
    }
  ],
  "triggers": ["trigger_name"]
}
```

### Fields

**name** (string, required)
- Human-readable monitor name
- Appears in logs and notifications

**paused** (boolean, required)
- `true`: Monitor is disabled
- `false`: Monitor is active

**networks** (array, required)
- Array of network slugs to monitor
- Example: `["ethereum_mainnet"]`

**addresses** (array, required)
- Contracts/addresses to monitor
- Can monitor multiple addresses per monitor

**events** (array, optional)
- Event signatures to match
- Use `indexed` keyword for indexed parameters
- Signature must match contract ABI exactly

**function_calls** (array, optional)
- Function calls to monitor
- Useful for tracking specific contract interactions

**transactions** (object, optional)
- Monitor native transactions (ETH transfers)
- Use expressions to filter by value

**expressions** (array, optional)
- Filter conditions using comparison operators
- Empty array `[]` = match all events of this type

**triggers** (array, required)
- Names of triggers to execute when conditions match
- References trigger files in `/app/config/triggers/`

### Event Signature Format

Format: `EventName(type param1, type indexed param2, ...)`

**Examples:**
```
Transfer(address indexed from, address indexed to, uint256 value)
Approval(address indexed owner, address indexed spender, uint256 value)
OwnershipTransferred(address indexed previousOwner, address indexed newOwner)
Swap(address indexed sender, address indexed recipient, int256 amount0, int256 amount1, uint160 sqrtPriceX96, uint128 liquidity, int24 tick)
```

**Important:**
- Include `indexed` keyword for indexed parameters
- Match spacing and capitalization exactly as in ABI
- Use full Solidity types (e.g., `uint256` not `uint`)

### Expression Syntax

**Operators:**
- Comparison: `>`, `<`, `>=`, `<=`, `==`, `!=`
- Logical: `&&` (AND), `||` (OR)
- Parentheses: `(` `)` for grouping

**Examples:**
```
"value > 1000000000000"
"amount >= 100 && amount <= 1000"
"to == '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb'"
"from != '0x0000000000000000000000000000000000000000' && value > 0"
"(amount0 > 1000 || amount1 > 1000) && sender != '0x...'"
```

## Trigger Configuration

**Location**: `/app/config/triggers/*.json`

### Slack

```json
{
  "name": "slack_notifications",
  "trigger_type": "slack",
  "config": {
    "webhook_url": "https://hooks.slack.com/services/...",
    "message": {
      "title": "🔔 Alert Title",
      "body": "Message with {{variables}}"
    }
  }
}
```

### Discord

```json
{
  "name": "discord_notifications",
  "trigger_type": "discord",
  "config": {
    "webhook_url": "https://discord.com/api/webhooks/...",
    "message": {
      "title": "🔔 Alert Title",
      "body": "Message with **markdown**"
    }
  }
}
```

### Telegram

```json
{
  "name": "telegram_notifications",
  "trigger_type": "telegram",
  "config": {
    "bot_token": "123456789:ABCdefGHIjklMNOpqrsTUVwxyz",
    "chat_id": "123456789",
    "message": {
      "title": "🔔 Alert Title",
      "body": "Message with *markdown*"
    }
  }
}
```

### Email

```json
{
  "name": "email_notifications",
  "trigger_type": "email",
  "config": {
    "smtp_host": "smtp.gmail.com",
    "smtp_port": 587,
    "smtp_username": "your-email@gmail.com",
    "smtp_password": "app-specific-password",
    "from_email": "your-email@gmail.com",
    "to_email": "recipient@example.com",
    "message": {
      "subject": "Alert: {{monitor.name}}",
      "body": "Plain text or HTML body"
    }
  }
}
```

### Webhook (Generic)

```json
{
  "name": "custom_webhook",
  "trigger_type": "webhook",
  "config": {
    "url": "https://your-endpoint.com/webhook",
    "method": "POST",
    "headers": {
      "Authorization": "Bearer your-token",
      "Content-Type": "application/json"
    },
    "body": {
      "custom": "payload",
      "monitor": "{{monitor.name}}",
      "transaction": "{{transaction.hash}}"
    }
  }
}
```

### Message Variables

Use template variables in message bodies:

**Available Variables:**
- `{{monitor.name}}` - Monitor name
- `{{network.name}}` - Network name
- `{{network.slug}}` - Network identifier
- `{{block.number}}` - Block number
- `{{block.hash}}` - Block hash
- `{{block.timestamp}}` - Block timestamp
- `{{transaction.hash}}` - Transaction hash
- `{{transaction.from}}` - Sender address
- `{{transaction.to}}` - Recipient address
- `{{event.name}}` - Event name
- `{{event.params}}` - Event parameters (JSON)

**Example:**
```
Monitor: {{monitor.name}}
Network: {{network.name}}
Transaction: {{transaction.hash}}
Block: {{block.number}}
Timestamp: {{block.timestamp}}
```

## Environment Variables

Set via DAppNode package configuration:

### RPC Configuration
- `RPC_ENDPOINT_1` - Primary RPC endpoint (default: `http://geth.dappnode:8545`)
- `RPC_ENDPOINT_2` - Backup RPC endpoint (optional)

### Logging
- `RUST_LOG` - Log level: `trace`, `debug`, `info`, `warn`, `error` (default: `info`)
- `LOG_MODE` - `stdout` or `file` (default: `stdout`)
- `LOG_DATA_DIR` - Log directory (default: `/app/logs`)

### Notification Channels
- `ENABLE_SLACK` - `true`/`false`
- `SLACK_WEBHOOK_URL` - Slack webhook URL
- `ENABLE_DISCORD` - `true`/`false`
- `DISCORD_WEBHOOK_URL` - Discord webhook URL
- `ENABLE_TELEGRAM` - `true`/`false`
- `TELEGRAM_BOT_TOKEN` - Telegram bot token
- `TELEGRAM_CHAT_ID` - Telegram chat ID
- `ENABLE_EMAIL` - `true`/`false`
- `EMAIL_SMTP_HOST` - SMTP server hostname
- `EMAIL_SMTP_PORT` - SMTP port (default: `587`)
- `EMAIL_SMTP_USERNAME` - SMTP username
- `EMAIL_SMTP_PASSWORD` - SMTP password
- `EMAIL_FROM` - From email address
- `EMAIL_TO` - To email address

## Advanced Configuration

### Adjusting Performance

**Reduce Resource Usage:**
```json
{
  "cron_schedule": "*/60 * * * * *",  // Poll every 60s instead of 30s
  "max_past_blocks": 500,              // Reduce history lookback
  "store_blocks": false                // Disable block storage
}
```

**Increase Responsiveness:**
```json
{
  "cron_schedule": "*/10 * * * * *",  // Poll every 10s
  "confirmation_blocks": 1             // Lower confirmations (less secure)
}
```

### Multiple RPC Endpoints

Add redundancy with multiple endpoints:

```json
{
  "rpc_urls": [
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "http://geth.dappnode:8545"},
      "weight": 100
    },
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY"},
      "weight": 80
    },
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "https://mainnet.infura.io/v3/YOUR_KEY"},
      "weight": 60
    }
  ]
}
```

### Custom Network

Add support for other EVM networks:

```json
{
  "network_type": "EVM",
  "slug": "arbitrum_one",
  "name": "Arbitrum One",
  "rpc_urls": [
    {
      "type_": "rpc",
      "url": {"type": "plain", "value": "https://arb1.arbitrum.io/rpc"},
      "weight": 100
    }
  ],
  "chain_id": 42161,
  "block_time_ms": 250,
  "confirmation_blocks": 10,
  "cron_schedule": "*/5 * * * * *",
  "max_past_blocks": 5000,
  "store_blocks": true
}
```

## File Access Methods

### Via Docker Exec

```bash
docker exec -it openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh
cd /app/config
ls -la networks/ monitors/ triggers/
vi monitors/my_monitor.json
exit
```

### Via DAppNode UI

1. Navigate to package
2. Click "Files" tab
3. Browse to `/app/config/`
4. Edit or create files
5. Restart service

### Via Volume Mount (Development)

Mount config directory for local editing:
```yaml
volumes:
  - ./local-config:/app/config
```

## Validation

### JSON Validation

Validate JSON syntax before restarting:

```bash
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh -c \
  "cat /app/config/monitors/your_monitor.json | python3 -m json.tool"
```

### Configuration Check

OpenZeppelin Monitor validates configs on startup. Check logs:

```bash
docker logs openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
```

Look for:
- `✓ Configuration loaded successfully`
- `ERROR: Invalid configuration` (with details)

## Backup and Restore

### Files to Backup

**Critical:**
- `/app/config/` - All configuration files
- `/app/data/` - Blockchain state and checkpoints

**Optional:**
- `/app/logs/` - Historical logs

### Backup via DAppNode

Use DAppNode's built-in backup feature:
1. Navigate to package
2. Click "Backup" tab
3. Download backup archive

### Manual Backup

```bash
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh -c \
  "tar -czf /tmp/config-backup.tar.gz /app/config"
docker cp openzeppelin-monitor.openzeppelin-monitor.dappnode.eth:/tmp/config-backup.tar.gz ./
```

## Resources

- [OpenZeppelin Monitor Documentation](https://docs.openzeppelin.com/monitor/)
- [Usage Examples](USAGE.md)
- [Main README](../README.md)
