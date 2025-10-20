// PM2 Ecosystem Configuration Template
// Copy and customize this file for your applications

module.exports = {
  apps: [
    // API Server
    {
      name: 'api-server',
      script: './server.js',
      instances: 'max', // Use all CPU cores
      exec_mode: 'cluster',
      env: {
        NODE_ENV: 'development',
        PORT: 3000,
        DATABASE_URL: 'mongodb://localhost:27017/myapp',
        JWT_SECRET: 'your-jwt-secret-here',
        REDIS_URL: 'redis://localhost:6379'
      },
      env_production: {
        NODE_ENV: 'production',
        PORT: 3000,
        DATABASE_URL: 'mongodb://localhost:27017/myapp',
        JWT_SECRET: 'your-production-jwt-secret-here',
        REDIS_URL: 'redis://localhost:6379'
      },
      // Logging
      log_file: '/var/log/pm2/api-server.log',
      out_file: '/var/log/pm2/api-server-out.log',
      error_file: '/var/log/pm2/api-server-error.log',
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
      merge_logs: true,
      
      // Memory and restart settings
      max_memory_restart: '1G',
      node_args: '--max-old-space-size=1024',
      
      // Auto restart settings
      autorestart: true,
      watch: false,
      max_restarts: 10,
      min_uptime: '10s',
      
      // Advanced settings
      kill_timeout: 5000,
      wait_ready: true,
      listen_timeout: 3000,
      
      // Environment variables
      env_file: '.env'
    },
    
    // Worker Process
    {
      name: 'worker-process',
      script: './worker.js',
      instances: 2,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        WORKER_TYPE: 'email',
        REDIS_URL: 'redis://localhost:6379'
      },
      log_file: '/var/log/pm2/worker.log',
      out_file: '/var/log/pm2/worker-out.log',
      error_file: '/var/log/pm2/worker-error.log',
      max_memory_restart: '500M',
      autorestart: true,
      watch: false
    },
    
    // Scheduled Jobs
    {
      name: 'scheduler',
      script: './scheduler.js',
      instances: 1,
      exec_mode: 'fork',
      cron_restart: '0 0 * * *', // Restart daily at midnight
      env: {
        NODE_ENV: 'production',
        SCHEDULER_TYPE: 'maintenance'
      },
      log_file: '/var/log/pm2/scheduler.log',
      out_file: '/var/log/pm2/scheduler-out.log',
      error_file: '/var/log/pm2/scheduler-error.log',
      autorestart: true,
      watch: false
    }
  ],
  
  // Deployment configuration
  deploy: {
    production: {
      user: 'deploy',
      host: 'your-server.com',
      ref: 'origin/main',
      repo: 'git@github.com:username/repo.git',
      path: '/var/www/apps/api',
      'pre-deploy-local': '',
      'post-deploy': 'npm install && pm2 reload ecosystem.config.js --env production',
      'pre-setup': ''
    },
    
    staging: {
      user: 'deploy',
      host: 'staging-server.com',
      ref: 'origin/develop',
      repo: 'git@github.com:username/repo.git',
      path: '/var/www/apps/api-staging',
      'post-deploy': 'npm install && pm2 reload ecosystem.config.js --env staging'
    }
  }
};
