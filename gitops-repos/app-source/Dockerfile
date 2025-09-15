# Stage 1: The Build Stage
# We use a full Rust image to compile our application.
FROM rust:1.82-slim-bookworm AS builder

# Install nightly toolchain to support edition 2024
RUN rustup toolchain install nightly --profile minimal && \
    rustup default nightly

# Declare DATABASE_URL as a build argument.
# This allows us to pass it during the docker build command.
ARG DATABASE_URL

# Set the working directory inside the container
WORKDIR /app

# Install build dependencies for sqlx-cli and your application
# This step is crucial because sqlx-cli and some Rust crates might need a C compiler (gcc) and other
# development tools to build their native dependencies.
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libssl-dev \
    pkg-config \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copy the Cargo.toml and Cargo.lock files
# This allows Docker to cache the build dependencies, as they change less often than source code
COPY Cargo.toml Cargo.lock ./

# Copy the migrations directory
COPY migrations ./migrations

# Copy the source code
COPY src ./src

# Set the DATABASE_URL environment variable for the build stage.
ENV DATABASE_URL=$DATABASE_URL

# Build the application in release mode
RUN cargo build --release

# Stage 2: The Final, Minimal Image
# This stage is for the runtime. We use a minimal Debian image.
# We do not need the Rust compiler or other build tools here, only the compiled binary.
FROM debian:bookworm-slim

# Install ca-certificates, which is needed for secure HTTPS connections (e.g., to PostgreSQL)
# and clean up apt lists to keep the image small.
RUN apt-get update && apt-get install -y ca-certificates && rm -rf /var/lib/apt/lists/*

# Set the working directory for the final image
WORKDIR /app

# Copy the .env file from your local machine into the container.
# This is a common practice for development. For production, consider using Kubernetes Secrets
# or environment variables directly in your deployment manifest.
COPY .env .env

# Copy the compiled executable from the 'builder' stage into the final image.
# The 'from=builder' syntax tells Docker to get the file from the specified build stage.
COPY --from=builder /app/target/release/todolist_api ./todolist_api

# Expose the port your application listens on. This informs Docker that the container listens on this port.
EXPOSE 8080

# The command to run your application when the container starts.
# This ensures your API starts automatically when the Docker container is launched.
CMD ["./todolist_api"]