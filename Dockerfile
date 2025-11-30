# Multi-stage Dockerfile for OpenZeppelin Monitor
# Stage 1: Builder - Compile Rust application
FROM rust:1.90-bookworm AS builder

# Install build dependencies
RUN apt-get update && apt-get install -y \
    pkg-config \
    libssl-dev \
    libffi-dev \
    libyaml-dev \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /build

# Clone OpenZeppelin Monitor repository
ARG MONITOR_VERSION=v1.1.0
RUN git clone --branch ${MONITOR_VERSION} --depth 1 \
    https://github.com/OpenZeppelin/openzeppelin-monitor.git .

# Build release binary with optimizations
RUN cargo build --release

# Stage 2: Runtime - Minimal image with only necessary dependencies
FROM debian:bookworm-slim

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    ca-certificates \
    libssl3 \
    curl \
    gettext-base \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -m -u 1000 monitor

# Set working directory
WORKDIR /app

# Create necessary directories
RUN mkdir -p /app/data /app/config /app/logs \
    /app/config/networks /app/config/monitors /app/config/triggers \
    && chown -R monitor:monitor /app

# Copy binary from builder stage
COPY --from=builder /build/target/release/openzeppelin-monitor /app/openzeppelin-monitor

# Copy entrypoint script and configuration templates
COPY entrypoint.sh /app/entrypoint.sh
COPY config-templates /app/config-templates

# Make entrypoint executable
RUN chmod +x /app/entrypoint.sh && \
    chown -R monitor:monitor /app

# Switch to non-root user
USER monitor

# Expose metrics port
EXPOSE 8081

# Set entrypoint
ENTRYPOINT ["/app/entrypoint.sh"]
