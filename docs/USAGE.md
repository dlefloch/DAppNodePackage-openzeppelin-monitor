# OpenZeppelin Monitor - Usage Guide

This guide shows you how to add custom monitors and configure notifications for your blockchain monitoring needs.

## Table of Contents

- [Adding Monitors](#adding-monitors)
- [Monitor Examples](#monitor-examples)
- [Linking Monitors to Triggers](#linking-monitors-to-triggers)
- [Testing Your Configuration](#testing-your-configuration)

## Adding Monitors

Monitors are defined in JSON files in the `/app/config/monitors/` directory.

### Access Methods

**Method 1: DAppNode UI (Recommended)**
1. Navigate to package in DAppNode UI
2. Open "Files" tab
3. Browse to `/app/config/monitors/`
4. Create new JSON file or edit existing
5. Restart service for changes to take effect

**Method 2: Docker Exec**
```bash
docker exec -it openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh
cd /app/config/monitors/
vi my_custom_monitor.json
exit
# Restart via DAppNode UI
```

### Monitor Structure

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
          "expressions": ["param1 > 1000", "param2 == '0x...'"]
        }
      ]
    }
  ],
  "triggers": ["trigger_name_1", "trigger_name_2"]
}
```

**Fields:**
- `name`: Human-readable monitor name
- `paused`: `true` to disable, `false` to enable
- `networks`: Array of network slugs (currently: `["ethereum_mainnet"]`)
- `addresses`: Array of contract addresses to monitor
- `events`: Event signatures and filter expressions
- `triggers`: Array of trigger names to execute when conditions match

## Monitor Examples

### Example 1: Monitor Large USDC Transfers

Monitor USDC transfers exceeding $100,000 (100,000 USDC = 100000000000 with 6 decimals):

```json
{
  "name": "Large USDC Transfers",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
      "events": [
        {
          "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
          "expressions": ["value > 100000000000"]
        }
      ]
    }
  ],
  "triggers": ["slack_notifications", "discord_notifications"]
}
```

### Example 2: Monitor ENS Domain Registrations

Track all new ENS domain registrations:

```json
{
  "name": "ENS Domain Registrations",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0x283Af0B28c62C092C9727F1Ee09c02CA627EB7F5",
      "events": [
        {
          "signature": "NameRegistered(string name, bytes32 indexed label, address indexed owner, uint256 cost, uint256 expires)",
          "expressions": []
        }
      ]
    }
  ],
  "triggers": ["telegram_notifications"]
}
```

### Example 3: Monitor Contract Ownership Transfers

Alert when ownership of a specific contract changes:

```json
{
  "name": "Contract Ownership Changes",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0xYourContractAddress",
      "events": [
        {
          "signature": "OwnershipTransferred(address indexed previousOwner, address indexed newOwner)",
          "expressions": []
        }
      ]
    }
  ],
  "triggers": ["slack_notifications", "email_notifications"]
}
```

### Example 4: Monitor Uniswap V3 Large Swaps

Track large swaps on a Uniswap V3 pool:

```json
{
  "name": "Uniswap V3 USDC/ETH Large Swaps",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0x88e6A0c2dDD26FEEb64F039a2c41296FcB3f5640",
      "events": [
        {
          "signature": "Swap(address indexed sender, address indexed recipient, int256 amount0, int256 amount1, uint160 sqrtPriceX96, uint128 liquidity, int24 tick)",
          "expressions": ["amount0 > 1000000000000 || amount1 > 1000000000000000000000"]
        }
      ]
    }
  ],
  "triggers": ["discord_notifications"]
}
```

### Example 5: Monitor Multiple Contracts

Monitor the same event across multiple contracts:

```json
{
  "name": "Stablecoin Transfers Monitor",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
      "events": [
        {
          "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
          "expressions": ["value > 100000000000"]
        }
      ]
    },
    {
      "address": "0xdAC17F958D2ee523a2206206994597C13D831ec7",
      "events": [
        {
          "signature": "Transfer(address indexed from, address indexed to, uint256 value)",
          "expressions": ["value > 100000000000"]
        }
      ]
    }
  ],
  "triggers": ["slack_notifications"]
}
```

### Example 6: Monitor Contract Pauses

Alert when a contract is paused or unpaused:

```json
{
  "name": "Contract Pause Monitor",
  "paused": false,
  "networks": ["ethereum_mainnet"],
  "addresses": [
    {
      "address": "0xYourContractAddress",
      "events": [
        {
          "signature": "Paused(address account)",
          "expressions": []
        },
        {
          "signature": "Unpaused(address account)",
          "expressions": []
        }
      ]
    }
  ],
  "triggers": ["slack_notifications", "email_notifications"]
}
```

## Expression Language

Filter events using expressions:

### Comparison Operators
- `>`, `<`, `>=`, `<=`, `==`, `!=`

### Logical Operators
- `&&` (AND), `||` (OR)

### Examples
```javascript
// Value comparisons
"value > 1000000000000"
"amount >= 100"

// Address comparisons
"to == '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb'"

// Combined conditions
"value > 1000000000000 && from != '0x0000000000000000000000000000000000000000'"

// Multiple conditions
"amount0 > 1000 || amount1 > 1000"
```

## Linking Monitors to Triggers

In your monitor JSON, the `triggers` array references trigger names defined in `/app/config/triggers/`.

**Available Triggers** (configured during installation):
- `slack_notifications` - Slack webhook
- `discord_notifications` - Discord webhook
- `telegram_notifications` - Telegram bot
- `email_notifications` - SMTP email

**Example:**
```json
{
  "triggers": ["slack_notifications", "discord_notifications"]
}
```

This sends alerts to both Slack and Discord when the monitor conditions are met.

## Testing Your Configuration

### 1. Validate JSON Syntax

Ensure your JSON is valid:
```bash
docker exec openzeppelin-monitor.openzeppelin-monitor.dappnode.eth sh -c \
  "cat /app/config/monitors/your_monitor.json | python3 -m json.tool"
```

### 2. Check Logs

Monitor logs for configuration errors:
```bash
docker logs -f openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
```

Look for:
- Configuration loading messages
- Monitor activation status
- Event detection logs
- Trigger execution logs

### 3. Test with Historical Events

To test your monitor quickly:
1. Find a recent transaction that matches your criteria
2. Note the block number
3. Update network config to scan that block range
4. Monitor should detect the event and trigger notification

### 4. Start with Low Thresholds

When testing, use lower thresholds temporarily:
```json
// Testing
"expressions": ["value > 1000"]

// Production
"expressions": ["value > 100000000000"]
```

### 5. Use Paused Mode

Develop monitors in paused mode first:
```json
{
  "paused": true,
  ...
}
```

Unpause after testing:
```json
{
  "paused": false,
  ...
}
```

## Best Practices

### 1. Name Monitors Descriptively
```json
"name": "Large USDC Transfers >$100k"  // Good
"name": "Monitor 1"                     // Bad
```

### 2. Use Comments (via Name)
Since JSON doesn't support comments, use descriptive names:
```json
"name": "USDC Transfers >$100k (paused for testing)"
```

### 3. Test Before Going Live
- Start with `"paused": true`
- Test with low thresholds
- Verify notifications arrive
- Then set production thresholds

### 4. Monitor Resource Usage
- Too many monitors can impact performance
- Use specific addresses rather than monitoring everything
- Use expressions to filter events

### 5. Keep Triggers Organized
- Use consistent trigger names across monitors
- Document which channels are configured
- Test each trigger independently

## Common Issues

### Monitor Not Detecting Events

**Check:**
1. Event signature matches contract ABI exactly
2. Address is checksummed correctly
3. Monitor is not paused
4. Network config has correct RPC endpoint
5. Expressions use correct parameter names

### Notifications Not Arriving

**Check:**
1. Trigger names match between monitor and trigger files
2. Trigger credentials are correct
3. Webhook URLs are valid
4. Email SMTP settings are correct
5. Check logs for trigger execution errors

### High CPU/Memory Usage

**Solutions:**
1. Reduce `max_past_blocks` in network config
2. Increase `cron_schedule` interval
3. Add more specific event filters
4. Use expressions to reduce trigger frequency

## Additional Resources

- [OpenZeppelin Monitor Docs](https://docs.openzeppelin.com/monitor/)
- [Configuration Reference](CONFIGURATION.md)
- [Main README](../README.md)
