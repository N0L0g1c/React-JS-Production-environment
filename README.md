# JavaScript/React Production Server Setup

A comprehensive suite of scripts and configurations to transform a fresh Linux server into a production-ready environment for JavaScript and React applications.

## 🚀 Overview

This toolkit provides everything needed to deploy and manage JavaScript/React applications in production, including:

- **Node.js** runtime with PM2 process management
- **Nginx** reverse proxy with SSL support
- **Docker** containerization support
- **Monitoring** and logging systems
- **Deployment** automation scripts
- **Security** hardening configurations

## 📁 Project Structure

```
React-JS-Production-environment/
├── setup_production_server.sh     # Main setup script
├── nginx-templates/               # Nginx configuration templates
│   ├── react-app.conf            # React application config
│   └── node-api.conf             # Node.js API config
├── pm2-templates/                # PM2 configuration templates
│   └── ecosystem.config.js       # PM2 ecosystem config
├── docker-templates/             # Docker configuration templates
│   ├── docker-compose.yml        # Multi-service Docker setup
│   ├── Dockerfile.api            # Node.js API Dockerfile
│   └── Dockerfile.react          # React app Dockerfile
├── scripts/                      # Utility scripts
│   ├── deploy.sh                 # Deployment automation
│   └── monitor.sh                # System monitoring
└── README.md                     # This file
```

## 🛠️ Quick Start

### 1. Run the Setup Script

```bash
# Make the script executable
chmod +x setup_production_server.sh

# Run the setup (requires root/sudo)
sudo ./setup_production_server.sh
```

### 2. Deploy Your Application

```bash
# Deploy a React application
sudo ./scripts/deploy.sh my-react-app production https://github.com/N0L0g1c/react-app.git

# Deploy a Node.js API
sudo ./scripts/deploy.sh my-api production https://github.com/N0L0g1c/api.git
```

### 3. Monitor Your Server

```bash
# Check server status
sudo ./scripts/monitor.sh

# Generate detailed report
sudo ./scripts/monitor.sh --report
```

## 🔧 What Gets Installed

### Core Components
- **Node.js 20** - Latest LTS version
- **NPM/Yarn/PNPM** - Package managers
- **PM2** - Process manager with clustering
- **Nginx** - Reverse proxy and web server
- **Docker & Docker Compose** - Containerization
- **Certbot** - SSL certificate management

### Development Tools
- **TypeScript** - Type checking
- **ESLint & Prettier** - Code quality
- **Create React App** - React boilerplate
- **Vue CLI** - Vue.js development
- **Next.js CLI** - Next.js framework

### Security & Monitoring
- **UFW Firewall** - Network security
- **Fail2ban** - Intrusion prevention
- **Log rotation** - Log management
- **Health checks** - Application monitoring

## 📋 Prerequisites

- **Ubuntu/Debian** Linux distribution
- **Root/sudo** access
- **Internet** connection
- **Minimum 2GB RAM** (4GB+ recommended)
- **20GB+ disk space**

## 🚀 Features

### Production-Ready Setup
- ✅ **Node.js 20** with optimized configuration
- ✅ **PM2 clustering** for maximum performance
- ✅ **Nginx reverse proxy** with SSL termination
- ✅ **Docker support** for containerized deployments
- ✅ **Automatic SSL** certificate management
- ✅ **Process monitoring** and auto-restart
- ✅ **Log management** and rotation
- ✅ **Security hardening** configurations

### Deployment Automation
- ✅ **Git-based deployments** with rollback support
- ✅ **Environment management** (dev/staging/prod)
- ✅ **Automated backups** with retention policies
- ✅ **Health checks** and monitoring
- ✅ **Zero-downtime deployments**

### Monitoring & Maintenance
- ✅ **System resource monitoring**
- ✅ **Application health checks**
- ✅ **Log error detection**
- ✅ **SSL certificate monitoring**
- ✅ **Automated alerting**
- ✅ **Performance metrics**

## 📖 Detailed Usage

### Setup Script Options

The main setup script installs and configures:

```bash
sudo ./setup_production_server.sh
```

**What it does:**
1. Updates system packages
2. Installs Node.js, Nginx, PM2, Docker
3. Configures security settings
4. Sets up monitoring and logging
5. Creates sample applications
6. Configures firewall rules

### Deployment Script

Deploy applications with the deployment script:

```bash
# Basic deployment
sudo ./scripts/deploy.sh <app-name> <environment> <repo-url> [branch]

# With options
sudo ./scripts/deploy.sh my-app production https://github.com/N0L0g1c/repo.git main --backup --no-build
```

**Options:**
- `--backup` - Create backup before deployment
- `--no-build` - Skip build process
- `--no-restart` - Skip PM2 restart
- `--help` - Show help information

### Monitoring Script

Monitor your server health:

```bash
# Full system check
sudo ./scripts/monitor.sh

# Specific checks
sudo ./scripts/monitor.sh --memory
sudo ./scripts/monitor.sh --cpu
sudo ./scripts/monitor.sh --pm2
sudo ./scripts/monitor.sh --nginx
sudo ./scripts/monitor.sh --ssl
sudo ./scripts/monitor.sh --logs

# Generate report
sudo ./scripts/monitor.sh --report
```

## 🔧 Configuration Templates

### Nginx Templates

**React Application** (`nginx-templates/react-app.conf`):
- SSL termination
- Static file serving
- API proxy configuration
- Security headers
- Gzip compression

**Node.js API** (`nginx-templates/node-api.conf`):
- Load balancing
- CORS configuration
- Rate limiting
- Health check endpoints
- SSL security

### PM2 Templates

**Ecosystem Configuration** (`pm2-templates/ecosystem.config.js`):
- Cluster mode setup
- Environment variables
- Logging configuration
- Memory limits
- Auto-restart policies

### Docker Templates

**Multi-Service Setup** (`docker-templates/docker-compose.yml`):
- React frontend
- Node.js API
- MongoDB database
- Redis cache
- Nginx proxy
- Monitoring stack

## 🛡️ Security Features

### Network Security
- **UFW firewall** with restrictive rules
- **Fail2ban** intrusion prevention
- **Rate limiting** on API endpoints
- **DDoS protection** configurations

### Application Security
- **Security headers** (HSTS, CSP, XSS protection)
- **SSL/TLS** encryption
- **CORS** configuration
- **Input validation** helpers

### System Security
- **User isolation** for processes
- **File permission** hardening
- **Log monitoring** for suspicious activity
- **Automatic updates** for security patches

## 📊 Monitoring & Logging

### System Monitoring
- **Resource usage** (CPU, memory, disk)
- **Service status** checks
- **Network connectivity** monitoring
- **SSL certificate** expiration alerts

### Application Monitoring
- **PM2 process** health
- **Nginx response** times
- **Error rate** tracking
- **Performance metrics**

### Log Management
- **Centralized logging** with rotation
- **Error detection** and alerting
- **Log retention** policies
- **Structured logging** formats

## 🔄 Backup & Recovery

### Automated Backups
- **Daily backups** of applications
- **Configuration backups** (Nginx, PM2)
- **Database backups** (if applicable)
- **Compressed archives** with retention

### Recovery Procedures
- **Rollback deployments** via Git
- **Configuration restoration** from backups
- **Database recovery** procedures
- **Disaster recovery** documentation

## 🚨 Troubleshooting

### Common Issues

**1. PM2 Applications Not Starting**
```bash
# Check PM2 status
pm2 status

# View logs
pm2 logs <app-name>

# Restart application
pm2 restart <app-name>
```

**2. Nginx Configuration Errors**
```bash
# Test configuration
nginx -t

# Reload configuration
systemctl reload nginx

# Check error logs
tail -f /var/log/nginx/error.log
```

**3. SSL Certificate Issues**
```bash
# Renew certificates
certbot renew

# Check certificate status
certbot certificates

# Test SSL configuration
openssl s_client -connect yourdomain.com:443
```

**4. High Resource Usage**
```bash
# Check system resources
htop

# Monitor PM2 processes
pm2 monit

# Check disk usage
df -h
```

### Log Locations
- **System logs**: `/var/log/syslog`
- **Nginx logs**: `/var/log/nginx/`
- **PM2 logs**: `/var/log/pm2/`
- **Application logs**: `/var/www/apps/*/logs/`
- **Setup logs**: `/var/log/js-production-setup.log`

## 📚 Advanced Configuration

### Environment Variables
Set up environment-specific configurations:

```bash
# Create environment file
sudo ./scripts/setup-env.sh my-app /path/to/.env

# Environment variables are loaded by PM2
```

### Custom Nginx Configuration
Add custom Nginx configurations:

```bash
# Copy template
sudo cp nginx-templates/react-app.conf /etc/nginx/sites-available/my-app

# Edit configuration
sudo nano /etc/nginx/sites-available/my-app

# Enable site
sudo ln -s /etc/nginx/sites-available/my-app /etc/nginx/sites-enabled/

# Test and reload
sudo nginx -t && sudo systemctl reload nginx
```

### Docker Deployment
Use Docker for containerized deployments:

```bash
# Copy Docker templates
cp -r docker-templates/* /path/to/your/project/

# Customize configurations
nano docker-compose.yml

# Deploy with Docker
docker-compose up -d
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project is provided as-is for educational and production purposes. Use at your own risk.

## 🆘 Support

For issues and questions:
1. Check the troubleshooting section
2. Review log files
3. Check system status with monitoring script
4. Create an issue with detailed information

---

**Ready to deploy your JavaScript/React applications to production?** 🚀

Run `sudo ./setup_production_server.sh` and follow the prompts!
