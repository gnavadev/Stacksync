FROM python:3.11-slim AS builder

# Install build-time system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    pkg-config \
    protobuf-compiler \
    libnl-route-3-dev \
    libnl-3-dev \
    libprotobuf-dev \
    git \
    make \
    flex \
    bison \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Clone, build, and install nsjail from source
RUN git clone https://github.com/google/nsjail.git /tmp/nsjail \
    && cd /tmp/nsjail \
    && git checkout 3.4 \
    && make \
    && cp nsjail /usr/local/bin/

FROM python:3.11-slim

# Install nsjail's runtime dependencies. These are required by the nsjail binary.
RUN apt-get update && apt-get install -y --no-install-recommends \
    libprotobuf32 \
    libnl-route-3-200 \
    libnl-3-200 \
    && rm -rf /var/lib/apt/lists/*

# Copy the nsjail binary from the builder stage
COPY --from=builder /usr/local/bin/nsjail /usr/local/bin/nsjail

# Install only the necessary Python runtime dependencies
RUN pip install --no-cache-dir \
    flask==2.3.3 \
    pandas==2.1.1 \
    numpy==1.24.3 \
    gunicorn==21.2.0

# Create app directory
WORKDIR /app

# Copy application code
COPY app.py .

# Create a non-root user for running the app.
RUN useradd -m -u 1001 appuser && chown -R appuser:appuser /app
USER appuser

# Expose the port the app runs on
EXPOSE 8080

# Run the application with gunicorn
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "1", "--timeout", "60", "app:app"]