#!/bin/bash

# Uptime Guardian Agent - One-Line Installer
# Usage: curl -sSL https://raw.githubusercontent.com/leozw/uptime-guardian/main/scripts/install-agent.sh | bash

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Banner
echo -e "${BLUE}"
cat << 'EOF'
╔══════════════════════════════════════════════════════════════╗
║                                                              ║
║              🚀 Uptime Guardian Agent                        ║
║                    Quick Installer                           ║
║                                                              ║
╚══════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Check Docker
if ! command -v docker >/dev/null 2>&1; then
    print_error "Docker is not installed. Please install Docker first."
    print_info "Visit: https://docs.docker.com/get-docker/"
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    print_error "Docker is not running. Please start Docker first."
    exit 1
fi

print_success "Docker is available and running"

# Get user input
print_info "Please provide the following information:"
echo

read -p "Agent ID (e.g., agent-prod-001): " AGENT_ID
if [ -z "$AGENT_ID" ]; then
    print_error "Agent ID is required!"
    exit 1
fi

read -p "Tenant ID (provided by your administrator): " AGENT_TENANT_ID
if [ -z "$AGENT_TENANT_ID" ]; then
    print_error "Tenant ID is required!"
    exit 1
fi

read -p "API Key (provided by your administrator): " AGENT_API_KEY
if [ -z "$AGENT_API_KEY" ]; then
    print_error "API Key is required!"
    exit 1
fi

read -p "Region (default: local): " AGENT_REGION
AGENT_REGION=${AGENT_REGION:-local}

read -p "Server URL (default: https://uptime-guardian.elvenobservability.com): " AGENT_SERVER_URL
AGENT_SERVER_URL=${AGENT_SERVER_URL:-https://uptime-guardian.elvenobservability.com}

echo
print_info "Configuration summary:"
print_info "  Agent ID: $AGENT_ID"
print_info "  Tenant ID: $AGENT_TENANT_ID"
print_info "  Region: $AGENT_REGION"
print_info "  Server URL: $AGENT_SERVER_URL"
echo

read -p "Continue with installation? (y/N): " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    print_info "Installation cancelled."
    exit 0
fi

# Create directory and setup
print_info "Setting up Uptime Guardian Agent..."

mkdir -p uptime-agent
cd uptime-agent

# Download docker-compose file
print_info "Downloading agent configuration..."
curl -s -o agent-docker-compose.yml https://raw.githubusercontent.com/leozw/uptime-guardian/main/deployments/agent-docker-compose.yml

# Create .env file
print_info "Creating environment configuration..."
cat > .env << EOF
# Uptime Guardian Agent Configuration
# Generated on $(date)

# Server Configuration
AGENT_SERVER_URL=$AGENT_SERVER_URL
AGENT_INSECURE_TLS=false

# Agent Identity
AGENT_ID=$AGENT_ID
AGENT_TENANT_ID=$AGENT_TENANT_ID
AGENT_API_KEY=$AGENT_API_KEY
AGENT_REGION=$AGENT_REGION

# Agent Behavior
AGENT_POLL_INTERVAL=30
AGENT_MAX_CONCURRENT=5

# Docker Image Configuration
AGENT_IMAGE_TAG=latest

# Logging
LOG_LEVEL=info
LOG_FORMAT=json

# Optional: Custom DNS servers
DNS_SERVERS=8.8.8.8,1.1.1.1

# Optional: Proxy configuration
HTTP_PROXY=
HTTPS_PROXY=
NO_PROXY=localhost,127.0.0.1
EOF

# Deploy agent
print_info "Pulling latest agent image..."
docker pull ghcr.io/leozw/uptime-guardian-agent:latest

print_info "Starting agent..."
if command -v docker-compose >/dev/null 2>&1; then
    docker-compose -f agent-docker-compose.yml up -d
else
    docker compose -f agent-docker-compose.yml up -d
fi

print_success "🎉 Uptime Guardian Agent installed successfully!"

echo
print_info "Agent Status:"
if command -v docker-compose >/dev/null 2>&1; then
    docker-compose -f agent-docker-compose.yml ps
else
    docker compose -f agent-docker-compose.yml ps
fi

echo
print_info "Next Steps:"
print_info "1. The agent is now running and will start monitoring"
print_info "2. Check agent logs: docker-compose -f agent-docker-compose.yml logs -f"
print_info "3. Check agent status: docker-compose -f agent-docker-compose.yml ps"
print_info "4. Stop agent: docker-compose -f agent-docker-compose.yml down"
echo

print_info "Agent Configuration:"
print_info "  - Agent ID: $AGENT_ID"
print_info "  - Tenant ID: $AGENT_TENANT_ID"
print_info "  - Region: $AGENT_REGION"
print_info "  - Server: $AGENT_SERVER_URL"
print_info "  - Directory: $(pwd)"
echo

print_warning "Important:"
print_warning "- Keep this directory safe - it contains your agent configuration"
print_warning "- The agent will automatically restart if the system reboots"
print_warning "- Contact your administrator if you need to modify the configuration"