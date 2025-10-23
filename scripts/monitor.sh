#!/bin/bash
# Monitoring script for JavaScript/React production server
# Provides comprehensive system and application monitoring

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
LOG_FILE="/var/log/server-monitor.log"
ALERT_EMAIL="admin@yourdomain.com"
MEMORY_THRESHOLD=80
CPU_THRESHOLD=80
DISK_THRESHOLD=85

# Logging
log() { echo -e "${GREEN}[$(date +'%H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"; }
warn() { echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"; }
error() { echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"; }
info() { echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"; }

# System monitoring functions
check_memory() {
    local memory_usage=$(free | grep Mem | awk '{printf "%.0f", $3/$2 * 100.0}')
    if [ "$memory_usage" -gt "$MEMORY_THRESHOLD" ]; then
        warn "High memory usage: ${memory_usage}%"
        return 1
    else
        info "Memory usage: ${memory_usage}%"
        return 0
    fi
}

check_cpu() {
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | awk -F'%' '{print $1}')
    if (( $(echo "$cpu_usage > $CPU_THRESHOLD" | bc -l) )); then
        warn "High CPU usage: ${cpu_usage}%"
        return 1
    else
        info "CPU usage: ${cpu_usage}%"
        return 0
    fi
}

check_disk() {
    local disk_usage=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
    if [ "$disk_usage" -gt "$DISK_THRESHOLD" ]; then
        warn "High disk usage: ${disk_usage}%"
        return 1
    else
        info "Disk usage: ${disk_usage}%"
        return 0
    fi
}

check_services() {
    local services=("nginx" "pm2" "docker")
    local failed_services=()
    
    for service in "${services[@]}"; do
        if systemctl is-active --quiet "$service"; then
            info "$service is running"
        else
            error "$service is not running"
            failed_services+=("$service")
        fi
    done
    
    if [ ${#failed_services[@]} -gt 0 ]; then
        return 1
    else
        return 0
    fi
}

check_pm2_apps() {
    local failed_apps=()
    
    while IFS= read -r line; do
        local app_name=$(echo "$line" | awk '{print $2}')
        local status=$(echo "$line" | awk '{print $10}')
        
        if [ "$status" = "online" ]; then
            info "PM2 app $app_name is online"
        else
            error "PM2 app $app_name is $status"
            failed_apps+=("$app_name")
        fi
    done < <(pm2 jlist | jq -r '.[] | "\(.pm_id) \(.name) \(.status)"' | grep -v "id name status")
    
    if [ ${#failed_apps[@]} -gt 0 ]; then
        return 1
    else
        return 0
    fi
}

check_nginx_status() {
    if curl -s -o /dev/null -w "%{http_code}" http://localhost >/dev/null 2>&1; then
        info "Nginx is responding"
        return 0
    else
        error "Nginx is not responding"
        return 1
    fi
}

check_ssl_certificates() {
    local cert_dirs=("/etc/letsencrypt/live" "/etc/ssl/certs")
    local expired_certs=()
    
    for cert_dir in "${cert_dirs[@]}"; do
        if [ -d "$cert_dir" ]; then
            find "$cert_dir" -name "*.pem" -type f | while read -r cert; do
                if openssl x509 -checkend 2592000 -noout -in "$cert" >/dev/null 2>&1; then
                    info "Certificate $cert is valid"
                else
                    warn "Certificate $cert expires soon or is invalid"
                    expired_certs+=("$cert")
                fi
            done
        fi
    done
    
    if [ ${#expired_certs[@]} -gt 0 ]; then
        return 1
    else
        return 0
    fi
}

check_log_errors() {
    local error_count=0
    local log_files=("/var/log/nginx/error.log" "/var/log/pm2/*.log")
    
    for log_pattern in "${log_files[@]}"; do
        for log_file in $log_pattern; do
            if [ -f "$log_file" ]; then
                local errors=$(tail -100 "$log_file" | grep -i error | wc -l)
                if [ "$errors" -gt 0 ]; then
                    warn "Found $errors errors in $log_file"
                    error_count=$((error_count + errors))
                fi
            fi
        done
    done
    
    if [ "$error_count" -gt 0 ]; then
        return 1
    else
        return 0
    fi
}

# Generate system report
generate_report() {
    local report_file="/tmp/server-report-$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "=== Server Monitoring Report ==="
        echo "Date: $(date)"
        echo "Hostname: $(hostname)"
        echo "Uptime: $(uptime)"
        echo ""
        
        echo "=== System Resources ==="
        echo "Memory:"
        free -h
        echo ""
        echo "Disk Usage:"
        df -h
        echo ""
        echo "CPU Load:"
        cat /proc/loadavg
        echo ""
        
        echo "=== Services Status ==="
        systemctl status nginx --no-pager -l
        echo ""
        systemctl status docker --no-pager -l
        echo ""
        
        echo "=== PM2 Status ==="
        pm2 status
        echo ""
        
        echo "=== Network Connections ==="
        ss -tuln | grep -E ":(80|443|3000|3001|8080)"
        echo ""
        
        echo "=== Recent Logs ==="
        echo "Nginx Access Log (last 10 lines):"
        tail -10 /var/log/nginx/access.log
        echo ""
        echo "Nginx Error Log (last 10 lines):"
        tail -10 /var/log/nginx/error.log
        echo ""
        
    } > "$report_file"
    
    echo "Report generated: $report_file"
}

# Send alert
send_alert() {
    local subject="Server Alert - $(hostname)"
    local message="$1"
    
    if command -v mail >/dev/null 2>&1; then
        echo "$message" | mail -s "$subject" "$ALERT_EMAIL"
        log "Alert sent to $ALERT_EMAIL"
    else
        warn "Mail command not available, cannot send alert"
    fi
}

# Main monitoring function
main() {
    log "Starting server monitoring..."
    
    local alerts=()
    
    # Run all checks
    check_memory || alerts+=("High memory usage")
    check_cpu || alerts+=("High CPU usage")
    check_disk || alerts+=("High disk usage")
    check_services || alerts+=("Service failures")
    check_pm2_apps || alerts+=("PM2 application issues")
    check_nginx_status || alerts+=("Nginx not responding")
    check_ssl_certificates || alerts+=("SSL certificate issues")
    check_log_errors || alerts+=("Log errors detected")
    
    # Generate report
    generate_report
    
    # Handle alerts
    if [ ${#alerts[@]} -gt 0 ]; then
        error "Issues detected:"
        for alert in "${alerts[@]}"; do
            error "  - $alert"
        done
        
        # Send alert if configured
        if [ -n "$ALERT_EMAIL" ]; then
            local alert_message="Server monitoring detected the following issues:\n\n"
            for alert in "${alerts[@]}"; do
                alert_message+="- $alert\n"
            done
            alert_message+="\nPlease check the server immediately."
            send_alert "$alert_message"
        fi
        
        exit 1
    else
        success "All checks passed - server is healthy"
        exit 0
    fi
}

# Command line options
case "${1:-}" in
    --memory)
        check_memory
        ;;
    --cpu)
        check_cpu
        ;;
    --disk)
        check_disk
        ;;
    --services)
        check_services
        ;;
    --pm2)
        check_pm2_apps
        ;;
    --nginx)
        check_nginx_status
        ;;
    --ssl)
        check_ssl_certificates
        ;;
    --logs)
        check_log_errors
        ;;
    --report)
        generate_report
        ;;
    --help)
        echo "Usage: $0 [option]"
        echo ""
        echo "Options:"
        echo "  --memory    Check memory usage"
        echo "  --cpu       Check CPU usage"
        echo "  --disk      Check disk usage"
        echo "  --services  Check system services"
        echo "  --pm2       Check PM2 applications"
        echo "  --nginx     Check Nginx status"
        echo "  --ssl       Check SSL certificates"
        echo "  --logs      Check for log errors"
        echo "  --report    Generate system report"
        echo "  --help      Show this help"
        echo ""
        echo "Run without options to perform all checks"
        ;;
    *)
        main
        ;;
esac
