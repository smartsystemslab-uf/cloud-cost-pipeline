# Cloud Cost Pipeline

A real-time cloud provider cost monitoring and analytics pipeline that processes Cost and Usage Reports (CUR) and visualizes cost data through metrics and dashboards.

## What it does

This project creates an end-to-end pipeline for cloud provider cost monitoring:

1. **Cost Data Collection**: Sets up cloud provider Cost and Usage Reports with hourly granularity
2. **Real-time Processing**: Lambda functions automatically process new CUR files as they arrive
3. **Data Normalization**: Converts raw CUR data into standardized JSON format for analysis
4. **Metrics Pipeline**: Uses OpenTelemetry Collector to ingest cost data via Kafka
5. **Monitoring**: Prometheus stores metrics and Grafana provides visualization dashboards

The pipeline is designed for FinOps teams who need real-time visibility into cloud provider spending patterns and want to set up cost monitoring with minimal operational overhead.

## Architecture

```
cloud provider CUR -> S3 -> Lambda -> Normalized Data -> Kafka -> OpenTelemetry -> Prometheus -> Grafana
```

- **cloud provider Infrastructure** (Terraform): CUR setup, S3 buckets, Lambda functions
- **Local Stack** (Docker): Kafka, OpenTelemetry Collector, Prometheus, Grafana
- **Processing**: Go-based Lambda functions for data transformation

## Local Development Setup

### Prerequisites

- Docker and Docker Compose
- cloud provider CLI configured with appropriate permissions
- Terraform >= 1.0
- Go >= 1.21 (for Lambda development)

### Quick Start

1. **Clone and setup local monitoring stack**:
   ```bash
   git clone <repository-url>
   cd cloud-cost-pipeline
   docker-compose up -d
   ```

2. **Access monitoring interfaces**:
   - Grafana: http://localhost:3000 (admin/admin)
   - Prometheus: http://localhost:9090
   - Kafka UI: http://localhost:8080

3. **Build Lambda functions**:
   ```bash
   cd infra
   ./build.sh
   ```

4. **Deploy cloud provider infrastructure**:
   ```bash
   cd infra
   terraform init
   terraform plan
   terraform apply
   ```

### Local Services

After running `docker-compose up -d`, you'll have:

- **Kafka**: Message broker for cost data streaming (port 9094)
- **Zookeeper**: Kafka coordination service (port 2181)
- **OpenTelemetry Collector**: Metrics processing pipeline (ports 4317, 4318, 8889)
- **Prometheus**: Time-series metrics storage (port 9090)
- **Grafana**: Visualization dashboards (port 3000)
- **Kafka UI**: Web interface for Kafka management (port 8080)

### Testing the Pipeline

1. **Test Lambda function locally**:
   ```bash
   cd infra
   ./test.sh
   ```

2. **Verify data flow**:
   - Check Prometheus targets: http://localhost:9090/targets
   - View metrics: http://localhost:9090/graph
   - Check Grafana dashboards: http://localhost:3000

3. **Monitor Kafka topics**:
   - Use Kafka UI at http://localhost:8080 to see cost data messages

## Configuration

### Environment Variables

Key configuration options in `docker-compose.yml`:

- `KAFKA_CLUSTERS_0_BOOTSTRAPSERVERS`: Kafka connection for OpenTelemetry
- `GF_SECURITY_ADMIN_PASSWORD`: Grafana admin password
- OpenTelemetry Collector config: `otel-config.yaml`
- Prometheus scraping config: `prometheus.yml`

### Terraform Variables

In `infra/variables.tf`:

- `environment`: Deployment environment (default: "dev")
- `project_name`: Resource naming prefix (default: "cost-pipeline")

### Lambda Configuration

Environment variables for the cost processor Lambda:

- `TARGET_BUCKET`: S3 bucket for processed cost data
- `DEBUG_LEVEL`: Logging verbosity

## Cost Optimization

The infrastructure is designed to minimize cloud provider costs:

- **CUR Reports**: Only standard cloud provider charges apply
- **S3 Storage**: Pay-per-use for data storage
- **Lambda**: Falls within free tier for typical usage
- **Athena**: Pay-per-query for cost analysis

Test resources use minimal cloud provider services to keep costs low during development.

## Development

### Adding New Metrics

1. Modify the Lambda function in `infra/lambda/main.go`
2. Update the OpenTelemetry configuration in `otel-config.yaml`
3. Add new Prometheus queries in Grafana dashboards

### Customizing Dashboards

Grafana dashboards are provisioned from `grafana-provisioning/dashboards/`. Modify the JSON files to customize visualizations.

### Extending Data Sources

The pipeline supports multiple cloud providers. Add new receivers in `otel-config.yaml` and corresponding processors in the Lambda functions.

## Troubleshooting

### Common Issues

1. **Lambda deployment fails**: Run `./build.sh` to rebuild Go binaries
2. **No cost data appearing**: Check S3 bucket permissions and CUR report configuration
3. **Grafana shows no data**: Verify Prometheus is scraping OpenTelemetry metrics at port 8889
4. **Kafka connection issues**: Ensure all services are running with `docker-compose ps`

### Logs and Debugging

- Lambda logs: Check CloudWatch logs for the cost processor function
- OpenTelemetry logs: `docker-compose logs otel-collector`
- Kafka logs: `docker-compose logs kafka`
- Prometheus logs: `docker-compose logs prometheus`

### Useful Commands

```bash
# Restart specific service
docker-compose restart <service-name>

# View live logs
docker-compose logs -f <service-name>

# Update Lambda code
cd infra && ./update-lambda.sh

# Clean rebuild
docker-compose down && docker-compose up -d
```

## Contributing

1. Make changes to the appropriate component (Lambda, Terraform, or Docker services)
2. Test locally using the development setup
3. Verify the full pipeline works end-to-end
4. Update documentation as needed
