#!/bin/bash
# JavaScript/React Production Server Setup Script
# Comprehensive setup for production-ready Node.js and React applications

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
LOG_FILE="/var/log/js-production-setup.log"
NODE_VERSION="20"
NGINX_VERSION="1.24"
PM2_VERSION="latest"
PROJECT_DIR="/var/www"
NGINX_DIR="/etc/nginx"
PM2_DIR="/etc/pm2"

# Logging functions
log() { echo -e "${GREEN}[$(date +'%H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"; }
warn() { echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"; }
error() { echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"; }
info() { echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"; }

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    error "Please run as root (use sudo)"
    exit 1
fi

log "Starting JavaScript/React Production Server Setup..."

# Update system
log "Updating system packages..."
apt update && apt upgrade -y

# Install essential packages
log "Installing essential packages..."
apt install -y \
    curl \
    wget \
    git \
    unzip \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    build-essential \
    python3 \
    python3-pip \
    ufw \
    fail2ban \
    htop \
    nano \
    vim \
    tree \
    jq

# Install Node.js using NodeSource repository
log "Installing Node.js $NODE_VERSION..."
curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION}.x | bash -
apt install -y nodejs

# Verify Node.js installation
NODE_VER=$(node --version)
NPM_VER=$(npm --version)
log "Node.js version: $NODE_VER"
log "NPM version: $NPM_VER"

# Install global npm packages
log "Installing global npm packages..."
npm install -g \
    pm2 \
    pm2-logrotate \
    @vue/cli \
    create-react-app \
    create-next-app \
    yarn \
    pnpm \
    nodemon \
    typescript \
    ts-node \
    @types/node \
    eslint \
    prettier \
    concurrently

# Install Nginx
log "Installing Nginx..."
apt install -y nginx

# Configure Nginx
log "Configuring Nginx..."
cat > /etc/nginx/nginx.conf << 'EOF'
user www-data;
worker_processes auto;
pid /run/nginx.pid;
include /etc/nginx/modules-enabled/*.conf;

events {
    worker_connections 1024;
    use epoll;
    multi_accept on;
}

http {
    # Basic Settings
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    server_tokens off;

    # MIME Types
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    # Logging
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';
    access_log /var/log/nginx/access.log main;
    error_log /var/log/nginx/error.log;

    # Gzip Settings
    gzip on;
    gzip_vary on;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;

    # Rate Limiting
    limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;
    limit_req_zone $binary_remote_addr zone=login:10m rate=1r/s;

    # Security Headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;

    # Include server configurations
    include /etc/nginx/conf.d/*.conf;
    include /etc/nginx/sites-enabled/*;
}
EOF

# Create default site configuration
log "Creating default site configuration..."
cat > /etc/nginx/sites-available/default << 'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    
    root /var/www/html;
    index index.html index.htm index.nginx-debian.html;
    
    server_name _;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    
    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;
    
    # Static files caching
    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    # API proxy (uncomment and configure as needed)
    # location /api/ {
    #     proxy_pass http://localhost:3000;
    #     proxy_http_version 1.1;
    #     proxy_set_header Upgrade $http_upgrade;
    #     proxy_set_header Connection 'upgrade';
    #     proxy_set_header Host $host;
    #     proxy_set_header X-Real-IP $remote_addr;
    #     proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    #     proxy_set_header X-Forwarded-Proto $scheme;
    #     proxy_cache_bypass $http_upgrade;
    # }
}
EOF

# Enable and start Nginx
systemctl enable nginx
systemctl start nginx

# Configure PM2
log "Configuring PM2..."
npm install -g pm2@$PM2_VERSION

# Create PM2 ecosystem file
cat > /etc/pm2/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [
    {
      name: 'api-server',
      script: './server.js',
      instances: 'max',
      exec_mode: 'cluster',
      env: {
        NODE_ENV: 'production',
        PORT: 3000
      },
      env_production: {
        NODE_ENV: 'production',
        PORT: 3000
      },
      log_file: '/var/log/pm2/api-server.log',
      out_file: '/var/log/pm2/api-server-out.log',
      error_file: '/var/log/pm2/api-server-error.log',
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
      merge_logs: true,
      max_memory_restart: '1G',
      node_args: '--max-old-space-size=1024'
    }
  ]
};
EOF

# Create PM2 startup script
pm2 startup systemd -u root --hp /root
pm2 save

# Configure PM2 log rotation
pm2 install pm2-logrotate
pm2 set pm2-logrotate:max_size 10M
pm2 set pm2-logrotate:retain 30
pm2 set pm2-logrotate:compress true

# Create project directory structure
log "Creating project directory structure..."
mkdir -p $PROJECT_DIR/{apps,backups,logs,ssl}
mkdir -p $PROJECT_DIR/apps/{api,frontend,admin}
mkdir -p /var/log/pm2

# Set proper permissions
chown -R www-data:www-data $PROJECT_DIR
chmod -R 755 $PROJECT_DIR

# Install SSL certificate tools
log "Installing SSL certificate tools..."
apt install -y certbot python3-certbot-nginx

# Configure firewall
log "Configuring firewall..."
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 3000/tcp
ufw --force enable

# Install Docker (optional)
log "Installing Docker..."
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker $USER
systemctl enable docker
systemctl start docker

# Install Docker Compose
log "Installing Docker Compose..."
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Create deployment script
log "Creating deployment utilities..."
cat > /usr/local/bin/deploy-app.sh << 'EOF'
#!/bin/bash
# Deployment script for JavaScript/React applications

APP_NAME=$1
APP_DIR=$2
REPO_URL=$3

if [ -z "$APP_NAME" ] || [ -z "$APP_DIR" ] || [ -z "$REPO_URL" ]; then
    echo "Usage: deploy-app.sh <app-name> <app-directory> <repository-url>"
    exit 1
fi

echo "Deploying $APP_NAME..."

# Clone or update repository
if [ -d "$APP_DIR" ]; then
    cd "$APP_DIR"
    git pull origin main
else
    git clone "$REPO_URL" "$APP_DIR"
    cd "$APP_DIR"
fi

# Install dependencies
if [ -f "package.json" ]; then
    npm ci --production
fi

# Build application
if [ -f "package.json" ] && grep -q '"build"' package.json; then
    npm run build
fi

# Restart PM2 process
pm2 restart "$APP_NAME" || pm2 start ecosystem.config.js --name "$APP_NAME"

echo "Deployment completed for $APP_NAME"
EOF

chmod +x /usr/local/bin/deploy-app.sh

# Create monitoring script
cat > /usr/local/bin/server-status.sh << 'EOF'
#!/bin/bash
# Server status monitoring script

echo "=== JavaScript/React Production Server Status ==="
echo "Date: $(date)"
echo ""

echo "=== System Resources ==="
echo "Uptime: $(uptime)"
echo "Memory: $(free -h | grep Mem)"
echo "Disk: $(df -h / | tail -1)"
echo "Load: $(cat /proc/loadavg)"
echo ""

echo "=== Node.js Status ==="
echo "Node.js: $(node --version)"
echo "NPM: $(npm --version)"
echo "Yarn: $(yarn --version 2>/dev/null || echo 'Not installed')"
echo "PNPM: $(pnpm --version 2>/dev/null || echo 'Not installed')"
echo ""

echo "=== PM2 Status ==="
pm2 status
echo ""

echo "=== Nginx Status ==="
systemctl is-active nginx
echo ""

echo "=== Running Applications ==="
pm2 list
echo ""

echo "=== Network Connections ==="
ss -tuln | grep -E ":(80|443|3000|3001|8080)"
echo ""

echo "=== Recent Logs ==="
tail -5 /var/log/nginx/access.log
echo ""
tail -5 /var/log/nginx/error.log
EOF

chmod +x /usr/local/bin/server-status.sh

# Create backup script
cat > /usr/local/bin/backup-apps.sh << 'EOF'
#!/bin/bash
# Backup script for applications

BACKUP_DIR="/var/www/backups"
DATE=$(date +%Y%m%d_%H%M%S)

echo "Creating backup at $DATE..."

# Create backup directory
mkdir -p "$BACKUP_DIR/$DATE"

# Backup applications
cp -r /var/www/apps/* "$BACKUP_DIR/$DATE/" 2>/dev/null || true

# Backup PM2 configurations
cp -r /etc/pm2/* "$BACKUP_DIR/$DATE/pm2/" 2>/dev/null || true

# Backup Nginx configurations
cp -r /etc/nginx/sites-available/* "$BACKUP_DIR/$DATE/nginx/" 2>/dev/null || true

# Create compressed archive
cd "$BACKUP_DIR"
tar -czf "backup_$DATE.tar.gz" "$DATE"
rm -rf "$DATE"

echo "Backup completed: backup_$DATE.tar.gz"
EOF

chmod +x /usr/local/bin/backup-apps.sh

# Create systemd service for automatic backups
cat > /etc/systemd/system/backup-apps.service << 'EOF'
[Unit]
Description=Backup Applications
After=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/backup-apps.sh
User=root

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/backup-apps.timer << 'EOF'
[Unit]
Description=Run backup daily
Requires=backup-apps.service

[Timer]
OnCalendar=daily
Persistent=true

[Install]
WantedBy=timers.target
EOF

systemctl enable backup-apps.timer
systemctl start backup-apps.timer

# Create sample React app
log "Creating sample React application..."
cd $PROJECT_DIR/apps/frontend
npx create-react-app sample-app --template typescript
cd sample-app
npm run build

# Create sample API server
log "Creating sample API server..."
cat > $PROJECT_DIR/apps/api/server.js << 'EOF'
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');

const app = express();
const PORT = process.env.PORT || 3000;

// Security middleware
app.use(helmet());
app.use(cors());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100 // limit each IP to 100 requests per windowMs
});
app.use(limiter);

// Body parsing
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Routes
app.get('/', (req, res) => {
  res.json({ 
    message: 'API Server is running!',
    timestamp: new Date().toISOString(),
    version: '1.0.0'
  });
});

app.get('/health', (req, res) => {
  res.json({ 
    status: 'healthy',
    uptime: process.uptime(),
    memory: process.memoryUsage()
  });
});

// Error handling
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Something went wrong!' });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: 'Route not found' });
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
EOF

# Install API dependencies
cd $PROJECT_DIR/apps/api
npm init -y
npm install express cors helmet express-rate-limit

# Create PM2 configuration for API
cat > $PROJECT_DIR/apps/api/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'api-server',
    script: 'server.js',
    instances: 'max',
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    }
  }]
};
EOF

# Start API server with PM2
cd $PROJECT_DIR/apps/api
pm2 start ecosystem.config.js

# Create Nginx configuration for API
cat > /etc/nginx/sites-available/api << 'EOF'
server {
    listen 80;
    server_name api.yourdomain.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }
}
EOF

# Enable API site
ln -sf /etc/nginx/sites-available/api /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx

# Create environment setup script
cat > /usr/local/bin/setup-env.sh << 'EOF'
#!/bin/bash
# Environment setup script

APP_NAME=$1
ENV_FILE=$2

if [ -z "$APP_NAME" ] || [ -z "$ENV_FILE" ]; then
    echo "Usage: setup-env.sh <app-name> <env-file>"
    exit 1
fi

# Copy environment file
cp "$ENV_FILE" "/var/www/apps/$APP_NAME/.env"

# Restart PM2 process
pm2 restart "$APP_NAME"

echo "Environment configured for $APP_NAME"
EOF

chmod +x /usr/local/bin/setup-env.sh

# Final system check
log "Performing final system check..."

# Check services
systemctl is-active nginx >/dev/null && success "Nginx is running" || error "Nginx failed to start"
systemctl is-active docker >/dev/null && success "Docker is running" || warn "Docker not started"

# Check PM2
pm2 status >/dev/null && success "PM2 is running" || error "PM2 not running"

# Check Node.js
node --version >/dev/null && success "Node.js installed: $(node --version)" || error "Node.js not installed"

# Create final summary
log "=== Setup Complete ==="
echo ""
echo "✅ JavaScript/React Production Server Setup Complete!"
echo ""
echo "=== Installed Components ==="
echo "• Node.js $(node --version)"
echo "• NPM $(npm --version)"
echo "• PM2 $(pm2 --version)"
echo "• Nginx $(nginx -v 2>&1)"
echo "• Docker $(docker --version 2>/dev/null || echo 'Installed')"
echo "• Docker Compose $(docker-compose --version 2>/dev/null || echo 'Installed')"
echo ""
echo "=== Available Commands ==="
echo "• server-status.sh - Check server status"
echo "• deploy-app.sh <name> <dir> <repo> - Deploy application"
echo "• backup-apps.sh - Create backup"
echo "• setup-env.sh <app> <env-file> - Setup environment"
echo ""
echo "=== Project Structure ==="
echo "• /var/www/apps/ - Application directory"
echo "• /etc/nginx/sites-available/ - Nginx configurations"
echo "• /etc/pm2/ - PM2 configurations"
echo "• /var/log/pm2/ - PM2 logs"
echo ""
echo "=== Next Steps ==="
echo "1. Configure your domain in Nginx sites"
echo "2. Set up SSL certificates: certbot --nginx"
echo "3. Deploy your applications using deploy-app.sh"
echo "4. Monitor with server-status.sh"
echo ""
echo "Setup log saved to: $LOG_FILE"
