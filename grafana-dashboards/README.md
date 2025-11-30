# OpenZeppelin Monitor Grafana Dashboard

This directory contains the official Grafana dashboard for visualizing OpenZeppelin Monitor metrics in DAppNode's DMS (DAppNode Monitoring System).

## Dashboard Overview

The dashboard provides comprehensive monitoring of:

### Monitor Application Metrics
- **Active Monitors**: Count of currently active monitors
- **Total Monitors**: Total number of configured monitors
- **Monitors by Network**: Breakdown of monitors per blockchain network
- **Total Networks**: Number of networks being monitored
- **Total Triggers**: Count of configured notification triggers

### System Resource Metrics
- **CPU Usage**: Container CPU utilization percentage
- **Memory Usage**: Container memory utilization percentage
- **Disk Usage**: Container disk utilization percentage

## Prerequisites

1. **DMS Package**: Install the DMS (DAppNode Monitoring System) package from the DAppNode store
2. **OpenZeppelin Monitor**: This package must be installed and running
3. **Metrics Enabled**: The monitor automatically exposes metrics at `http://openzeppelin-monitor.dappnode:8081/metrics`

## Installation Instructions

### Method 1: Manual Import via DMS Grafana UI

1. **Access DMS Grafana**:
   - Open your DAppNode dashboard
   - Navigate to Packages → DMS → UI
   - Or directly access Grafana at `http://dms.dappnode:3000`

2. **Import Dashboard**:
   - Click the "+" icon in the left sidebar
   - Select "Import"
   - Click "Upload JSON file"
   - Upload `openzeppelin-monitor-dashboard.json`
   - Or copy/paste the JSON content directly

3. **Configure Data Source**:
   - Select "Prometheus" as the data source
   - Click "Import"

4. **Access Dashboard**:
   - Navigate to Dashboards → Browse
   - Find "OpenZeppelin Monitor"
   - The dashboard will automatically start displaying metrics

### Method 2: Import via File Manager

1. **Copy Dashboard File**:
   - Use DAppNode File Manager
   - Navigate to DMS package volumes
   - Copy `openzeppelin-monitor-dashboard.json` to `/var/lib/grafana/dashboards/`
   - Grafana will auto-detect and load the dashboard

### Method 3: API Import

```bash
# From your DAppNode terminal or via SSH
curl -X POST http://admin:admin@dms.dappnode:3000/api/dashboards/db \
  -H "Content-Type: application/json" \
  -d @openzeppelin-monitor-dashboard.json
```

## Dashboard Configuration

### Data Source Setup

The dashboard uses the `${DS_PROMETHEUS}` variable for data source selection. When importing:

1. **If prompted**: Select "Prometheus" from the dropdown
2. **Default**: DMS's built-in Prometheus will be used automatically
3. **Custom**: You can change the data source later via Dashboard Settings → Variables

### Refresh Rate

- **Default**: 30 seconds auto-refresh
- **Adjustable**: Use the refresh dropdown in the top-right corner
- **Recommended**: Keep at 30s-1m for real-time monitoring

### Time Range

- **Default**: Last 15 minutes
- **Adjustable**: Use the time picker in the top-right corner
- **Recommended**: 15m-1h for active monitoring, 6h-24h for historical analysis

## Metrics Reference

### OpenZeppelin Monitor Metrics

| Metric Name | Type | Description |
|-------------|------|-------------|
| `monitors_active` | Gauge | Number of currently active monitors |
| `monitors_total` | Gauge | Total number of configured monitors |
| `network_monitors` | Gauge | Monitors grouped by network (with `network` label) |
| `networks_monitored` | Gauge | Total number of networks being monitored |
| `triggers_total` | Gauge | Total number of configured triggers |

### System Resource Metrics

| Metric Name | Type | Description |
|-------------|------|-------------|
| `cpu_usage_percentage` | Gauge | CPU usage percentage (0-100) |
| `memory_usage_percentage` | Gauge | Memory usage percentage (0-100) |
| `disk_usage_percentage` | Gauge | Disk usage percentage (0-100) |

## Troubleshooting

### Dashboard Shows "No Data"

**Check metrics endpoint is accessible:**
```bash
curl http://openzeppelin-monitor.dappnode:8081/metrics
```

**Verify Prometheus is scraping:**
1. Access Prometheus UI: `http://dms.dappnode:9090`
2. Go to Status → Targets
3. Look for OpenZeppelin Monitor target
4. Ensure status is "UP"

**Check DMS configuration:**
```bash
# View DMS logs
docker logs dms.dnp.dappnode.eth

# Check Prometheus config
docker exec dms.dnp.dappnode.eth cat /etc/prometheus/prometheus.yml
```

### Incorrect Data Source

If panels show "Data source not found":

1. Go to Dashboard Settings (gear icon)
2. Select "Variables"
3. Edit `DS_PROMETHEUS` variable
4. Set to your Prometheus data source
5. Save dashboard

### Metrics Not Updating

1. **Check OpenZeppelin Monitor is running:**
   ```bash
   docker ps | grep openzeppelin-monitor
   docker logs openzeppelin-monitor.openzeppelin-monitor.dappnode.eth
   ```

2. **Verify metrics endpoint:**
   ```bash
   curl http://openzeppelin-monitor.dappnode:8081/metrics | grep monitors
   ```

3. **Check Prometheus scrape interval:**
   - Default scrape interval is 15s
   - Metrics should update within 30s

### Empty Panels

If specific panels are empty but others work:

1. **No monitors configured**: Create at least one monitor (see USAGE.md)
2. **No triggers configured**: Enable at least one notification channel
3. **Metrics not exposed**: Ensure `--metrics` flag is enabled (default in this package)

## Customizing the Dashboard

### Adding Panels

1. Click "Add panel" button
2. Select "Add a new panel"
3. Choose visualization type
4. Enter Prometheus query
5. Configure panel settings
6. Save dashboard

### Useful Additional Queries

**Events detected per monitor:**
```promql
rate(events_detected_total[5m])
```

**Trigger execution success rate:**
```promql
rate(triggers_successful_total[5m]) / rate(triggers_total[5m])
```

**RPC endpoint latency:**
```promql
rpc_request_duration_seconds
```

### Modifying Existing Panels

1. Click panel title → Edit
2. Modify query, visualization, or settings
3. Save changes
4. Save dashboard (disk icon in top-right)

## Dashboard Maintenance

### Backup Dashboard

**Export JSON:**
1. Dashboard Settings (gear icon)
2. Select "JSON Model"
3. Copy JSON
4. Save to file

**Via API:**
```bash
curl http://admin:admin@dms.dappnode:3000/api/dashboards/uid/openzeppelin-monitor \
  | jq '.dashboard' > openzeppelin-monitor-backup.json
```

### Update Dashboard

To update to a newer version:

1. Export your current customizations (if any)
2. Delete old dashboard
3. Import new dashboard JSON
4. Re-apply customizations

### Reset to Default

1. Delete current dashboard
2. Re-import `openzeppelin-monitor-dashboard.json`

## Advanced Configuration

### Setting Up Alerts

1. **Create Alert Rule**:
   - Edit a panel
   - Go to "Alert" tab
   - Create alert rule
   - Example: Alert when no monitors are active

2. **Configure Notification Channel**:
   - Go to Alerting → Notification channels
   - Add channel (Email, Slack, etc.)
   - Test notification

3. **Example Alert** - No Active Monitors:
   ```
   Query: monitors_active
   Condition: WHEN last() OF query(A, 5m, now) IS BELOW 1
   ```

### Multi-Instance Monitoring

If running multiple OpenZeppelin Monitor instances:

1. Add instance label to metrics
2. Use Grafana variables for instance selection
3. Modify panel queries to filter by instance

### Integration with Other Dashboards

Link to related DAppNode dashboards:
- Execution client dashboard
- DAppNode system dashboard
- Custom blockchain monitoring dashboards

## Resources

- **OpenZeppelin Monitor Docs**: https://docs.openzeppelin.com/monitor/
- **GitHub Repository**: https://github.com/OpenZeppelin/openzeppelin-monitor
- **Grafana Documentation**: https://grafana.com/docs/
- **DMS Documentation**: https://docs.dappnode.io/docs/user/packages/DMS/

## Support

For issues with:
- **Dashboard**: https://github.com/dappnode/DAppNodePackage-openzeppelin-monitor/issues
- **OpenZeppelin Monitor**: https://github.com/OpenZeppelin/openzeppelin-monitor/issues
- **DMS/Grafana**: https://discourse.dappnode.io/

## License

Dashboard based on official OpenZeppelin Monitor dashboard. Licensed under AGPL-3.0.
