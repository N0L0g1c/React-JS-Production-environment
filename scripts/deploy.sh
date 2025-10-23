#!/bin/bash
# Deployment script for JavaScript/React applications
# Usage: ./deploy.sh <app-name> <environment> [options]

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
APP_NAME=$1
ENVIRONMENT=$2
REPO_URL=$3
BRANCH=${4:-main}
DEPLOY_DIR="/var/www/apps/$APP_NAME"
BACKUP_DIR="/var/www/backups"

# Logging
log() { echo -e "${GREEN}[$(date +'%H:%M:%S')]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }
info() { echo -e "${BLUE}[INFO]${NC} $1"; }

# Help function
show_help() {
    echo "Usage: $0 <app-name> <environment> <repo-url> [branch]"
    echo ""
    echo "Arguments:"
    echo "  app-name     Name of the application"
    echo "  environment  Environment (production, staging, development)"
    echo "  repo-url     Git repository URL"
    echo "  branch       Git branch (default: main)"
    echo ""
    echo "Examples:"
    echo "  $0 my-app production https://github.com/N0L0g1c/repo.git"
    echo "  $0 my-app staging https://github.com/N0L0g1c/repo.git develop"
    echo ""
    echo "Options:"
    echo "  --backup     Create backup before deployment"
    echo "  --no-build   Skip build process"
    echo "  --no-restart Skip PM2 restart"
    echo "  --help       Show this help message"
}

# Parse arguments
BACKUP=false
NO_BUILD=false
NO_RESTART=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --backup)
            BACKUP=true
            shift
            ;;
        --no-build)
            NO_BUILD=true
            shift
            ;;
        --no-restart)
            NO_RESTART=true
            shift
            ;;
        --help)
            show_help
            exit 0
            ;;
        *)
            shift
            ;;
    esac
done

# Validate arguments
if [ -z "$APP_NAME" ] || [ -z "$ENVIRONMENT" ] || [ -z "$REPO_URL" ]; then
    error "Missing required arguments"
    show_help
    exit 1
fi

log "Starting deployment of $APP_NAME ($ENVIRONMENT)..."

# Create backup if requested
if [ "$BACKUP" = true ]; then
    log "Creating backup..."
    BACKUP_FILE="$BACKUP_DIR/${APP_NAME}_$(date +%Y%m%d_%H%M%S).tar.gz"
    if [ -d "$DEPLOY_DIR" ]; then
        tar -czf "$BACKUP_FILE" -C "$DEPLOY_DIR" .
        log "Backup created: $BACKUP_FILE"
    else
        warn "No existing deployment found to backup"
    fi
fi

# Create deployment directory
mkdir -p "$DEPLOY_DIR"
cd "$DEPLOY_DIR"

# Clone or update repository
if [ -d ".git" ]; then
    log "Updating existing repository..."
    git fetch origin
    git reset --hard "origin/$BRANCH"
    git clean -fd
else
    log "Cloning repository..."
    git clone -b "$BRANCH" "$REPO_URL" .
fi

# Install dependencies
if [ -f "package.json" ]; then
    log "Installing dependencies..."
    npm ci --production
else
    warn "No package.json found, skipping dependency installation"
fi

# Build application
if [ "$NO_BUILD" = false ] && [ -f "package.json" ]; then
    if grep -q '"build"' package.json; then
        log "Building application..."
        npm run build
    else
        info "No build script found in package.json"
    fi
fi

# Setup environment
if [ -f ".env.example" ] && [ ! -f ".env" ]; then
    log "Creating environment file..."
    cp .env.example .env
    warn "Please update .env file with your configuration"
fi

# Configure PM2
if [ -f "ecosystem.config.js" ]; then
    log "Configuring PM2..."
    pm2 delete "$APP_NAME" 2>/dev/null || true
    pm2 start ecosystem.config.js --env "$ENVIRONMENT"
    pm2 save
elif [ -f "server.js" ] || [ -f "app.js" ] || [ -f "index.js" ]; then
    log "Starting with PM2..."
    pm2 delete "$APP_NAME" 2>/dev/null || true
    pm2 start server.js --name "$APP_NAME" --env "$ENVIRONMENT"
    pm2 save
else
    warn "No PM2 configuration or server file found"
fi

# Restart PM2 if not disabled
if [ "$NO_RESTART" = false ]; then
    log "Restarting PM2 processes..."
    pm2 restart "$APP_NAME" 2>/dev/null || true
fi

# Health check
log "Performing health check..."
sleep 5

if pm2 list | grep -q "$APP_NAME.*online"; then
    success "Deployment completed successfully!"
    log "Application status:"
    pm2 show "$APP_NAME"
else
    error "Deployment failed - application not running"
    log "PM2 logs:"
    pm2 logs "$APP_NAME" --lines 20
    exit 1
fi

# Cleanup old backups (keep last 5)
if [ -d "$BACKUP_DIR" ]; then
    log "Cleaning up old backups..."
    cd "$BACKUP_DIR"
    ls -t ${APP_NAME}_*.tar.gz | tail -n +6 | xargs -r rm
fi

log "Deployment completed for $APP_NAME ($ENVIRONMENT)"
