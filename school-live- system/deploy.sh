#!/bin/bash

# ================================
# 学校直播系统自动部署脚本
# School Live System Auto Deployment Script
# ================================

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 配置变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.ini"
DOCKER_COMPOSE_FILE="${SCRIPT_DIR}/docker-compose.yml"
ENV_FILE="${SCRIPT_DIR}/.env"

# 检查是否为root用户
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_warn "检测到root用户，建议使用普通用户运行此脚本"
        read -p "是否继续? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# 检查系统环境
check_system() {
    log_step "检查系统环境..."
    
    # 检查操作系统
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            DISTRO=$ID
            VERSION=$VERSION_ID
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        DISTRO="macos"
    else
        log_error "不支持的操作系统: $OSTYPE"
        exit 1
    fi
    
    log_info "检测到系统: $OS ($DISTRO)"
}

# 安装依赖
install_dependencies() {
    log_step "安装系统依赖..."
    
    if [[ "$OS" == "linux" ]]; then
        if [[ "$DISTRO" == "ubuntu" ]] || [[ "$DISTRO" == "debian" ]]; then
            sudo apt-get update
            sudo apt-get install -y curl wget git unzip
        elif [[ "$DISTRO" == "centos" ]] || [[ "$DISTRO" == "rhel" ]]; then
            sudo yum update -y
            sudo yum install -y curl wget git unzip
        fi
    elif [[ "$OS" == "macos" ]]; then
        if ! command -v brew &> /dev/null; then
            log_info "安装Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        fi
        brew install curl wget git
    fi
}

# 安装Docker
install_docker() {
    log_step "检查Docker安装状态..."
    
    if ! command -v docker &> /dev/null; then
        log_info "Docker未安装，开始安装..."
        
        if [[ "$OS" == "linux" ]]; then
            curl -fsSL https://get.docker.com -o get-docker.sh
            sudo sh get-docker.sh
            sudo usermod -aG docker $USER
            rm get-docker.sh
        elif [[ "$OS" == "macos" ]]; then
            log_info "请手动安装Docker Desktop for Mac"
            open "https://www.docker.com/products/docker-desktop"
            exit 1
        fi
    else
        log_info "Docker已安装: $(docker --version)"
    fi
    
    # 检查Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_info "安装Docker Compose..."
        sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
        sudo chmod +x /usr/local/bin/docker-compose
    else
        log_info "Docker Compose已安装: $(docker-compose --version)"
    fi
}

# 安装Node.js
install_nodejs() {
    log_step "检查Node.js安装状态..."
    
    if ! command -v node &> /dev/null; then
        log_info "Node.js未安装，开始安装..."
        
        # 安装Node.js 18 LTS
        curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
        sudo apt-get install -y nodejs
    else
        NODE_VERSION=$(node --version)
        log_info "Node.js已安装: $NODE_VERSION"
        
        # 检查版本是否满足要求
        REQUIRED_VERSION="v18"
        if [[ "$NODE_VERSION" < "$REQUIRED_VERSION" ]]; then
            log_warn "Node.js版本过低，建议升级到18.x或更高版本"
        fi
    fi
}

# 读取配置文件
read_config() {
    log_step "读取配置文件..."
    
    if [[ ! -f "$CONFIG_FILE" ]]; then
        log_error "配置文件不存在: $CONFIG_FILE"
        exit 1
    fi
    
    # 解析配置文件
    while IFS='=' read -r key value; do
        # 跳过注释和空行
        [[ $key =~ ^[[:space:]]*# ]] && continue
        [[ -z $key ]] && continue
        [[ $key =~ ^\[.*\]$ ]] && continue
        
        # 移除前后空格
        key=$(echo "$key" | xargs)
        value=$(echo "$value" | xargs)
        
        # 导出环境变量
        export "$key"="$value"
    done < "$CONFIG_FILE"
    
    log_info "配置文件读取完成"
}

# 生成环境变量文件
generate_env_file() {
    log_step "生成环境变量文件..."
    
    cat > "$ENV_FILE" << EOF
# 自动生成的环境变量文件
# Generated Environment Variables File

# 服务器配置
HOST=${HOST:-localhost}
HTTP_PORT=${HTTP_PORT:-80}
HTTPS_PORT=${HTTPS_PORT:-443}
API_PORT=${API_PORT:-8000}
WS_PORT=${WS_PORT:-8001}

# 数据库配置
MONGODB_URI=mongodb://${MONGODB_USERNAME}:${MONGODB_PASSWORD}@mongodb:${MONGODB_PORT}/${MONGODB_DATABASE}
REDIS_URL=redis://:${REDIS_PASSWORD}@redis:${REDIS_PORT}/${REDIS_DB}

# 安全配置
JWT_SECRET=${JWT_SECRET}
JWT_EXPIRES_IN=${JWT_EXPIRES_IN:-3600}
BCRYPT_ROUNDS=${BCRYPT_ROUNDS:-12}

# 流媒体配置
RTMP_PORT=${RTMP_PORT:-1935}
HLS_PORT=${HLS_PORT:-8080}
WEBRTC_PORT=${WEBRTC_PORT:-8000}

# 存储配置
UPLOAD_PATH=${UPLOAD_PATH:-/var/uploads}
RECORDING_PATH=${RECORDING_PATH:-/var/recordings}

# 部署配置
NODE_ENV=${NODE_ENV:-production}
LOG_LEVEL=${LOG_LEVEL:-info}

# 密码配置
MONGO_PASSWORD=${MONGODB_PASSWORD}
REDIS_PASSWORD=${REDIS_PASSWORD}
EOF
    
    log_info "环境变量文件生成完成: $ENV_FILE"
}

# 创建目录结构
create_directories() {
    log_step "创建目录结构..."
    
    # 创建必要的目录
    mkdir -p "${SCRIPT_DIR}/logs"
    mkdir -p "${SCRIPT_DIR}/uploads"
    mkdir -p "${SCRIPT_DIR}/recordings"
    mkdir -p "${SCRIPT_DIR}/ssl"
    mkdir -p "${SCRIPT_DIR}/backups"
    
    # 设置权限
    chmod 755 "${SCRIPT_DIR}/logs"
    chmod 755 "${SCRIPT_DIR}/uploads"
    chmod 755 "${SCRIPT_DIR}/recordings"
    chmod 700 "${SCRIPT_DIR}/ssl"
    chmod 700 "${SCRIPT_DIR}/backups"
    
    log_info "目录结构创建完成"
}

# 配置防火墙
configure_firewall() {
    log_step "配置防火墙..."
    
    if command -v ufw &> /dev/null; then
        # Ubuntu/Debian防火墙配置
        sudo ufw allow ${HTTP_PORT}/tcp
        sudo ufw allow ${HTTPS_PORT}/tcp
        sudo ufw allow ${API_PORT}/tcp
        sudo ufw allow ${RTMP_PORT}/tcp
        sudo ufw allow ${HLS_PORT}/tcp
        sudo ufw allow 22/tcp  # SSH
        
        log_info "UFW防火墙规则已配置"
    elif command -v firewall-cmd &> /dev/null; then
        # CentOS/RHEL防火墙配置
        sudo firewall-cmd --permanent --add-port=${HTTP_PORT}/tcp
        sudo firewall-cmd --permanent --add-port=${HTTPS_PORT}/tcp
        sudo firewall-cmd --permanent --add-port=${API_PORT}/tcp
        sudo firewall-cmd --permanent --add-port=${RTMP_PORT}/tcp
        sudo firewall-cmd --permanent --add-port=${HLS_PORT}/tcp
        sudo firewall-cmd --reload
        
        log_info "Firewalld防火墙规则已配置"
    else
        log_warn "未检测到防火墙管理工具，请手动配置防火墙规则"
    fi
}

# 生成SSL证书
generate_ssl_certificate() {
    log_step "生成SSL证书..."
    
    if [[ -n "$DOMAIN" ]] && [[ "$DOMAIN" != "your-domain.com" ]]; then
        # 使用Let's Encrypt生成证书
        if command -v certbot &> /dev/null; then
            sudo certbot certonly --standalone -d "$DOMAIN" --non-interactive --agree-tos --email "admin@$DOMAIN"
            
            # 复制证书到项目目录
            sudo cp "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" "${SCRIPT_DIR}/ssl/cert.pem"
            sudo cp "/etc/letsencrypt/live/$DOMAIN/privkey.pem" "${SCRIPT_DIR}/ssl/key.pem"
            sudo chown $USER:$USER "${SCRIPT_DIR}/ssl/"*.pem
            
            log_info "SSL证书生成完成"
        else
            log_warn "Certbot未安装，生成自签名证书..."
            generate_self_signed_certificate
        fi
    else
        log_warn "未配置域名，生成自签名证书..."
        generate_self_signed_certificate
    fi
}

# 生成自签名证书
generate_self_signed_certificate() {
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "${SCRIPT_DIR}/ssl/key.pem" \
        -out "${SCRIPT_DIR}/ssl/cert.pem" \
        -subj "/C=CN/ST=State/L=City/O=Organization/CN=${HOST}"
    
    log_info "自签名SSL证书生成完成"
}

# 构建Docker镜像
build_docker_images() {
    log_step "构建Docker镜像..."
    
    cd "$SCRIPT_DIR"
    
    # 构建所有服务的镜像
    docker-compose build --no-cache
    
    log_info "Docker镜像构建完成"
}

# 启动服务
start_services() {
    log_step "启动服务..."
    
    cd "$SCRIPT_DIR"
    
    # 启动所有服务
    docker-compose up -d
    
    # 等待服务启动
    log_info "等待服务启动..."
    sleep 30
    
    # 检查服务状态
    docker-compose ps
    
    log_info "服务启动完成"
}

# 初始化数据库
init_database() {
    log_step "初始化数据库..."
    
    # 等待MongoDB启动
    log_info "等待MongoDB启动..."
    sleep 10
    
    # 执行数据库初始化脚本
    docker-compose exec -T backend npm run db:init
    
    log_info "数据库初始化完成"
}

# 创建管理员账户
create_admin_user() {
    log_step "创建管理员账户..."
    
    echo "请输入管理员账户信息:"
    read -p "用户名: " ADMIN_USERNAME
    read -s -p "密码: " ADMIN_PASSWORD
    echo
    read -p "邮箱: " ADMIN_EMAIL
    
    # 创建管理员账户
    docker-compose exec -T backend npm run admin:create -- \
        --username "$ADMIN_USERNAME" \
        --password "$ADMIN_PASSWORD" \
        --email "$ADMIN_EMAIL"
    
    log_info "管理员账户创建完成"
}

# 健康检查
health_check() {
    log_step "执行健康检查..."
    
    # 检查各个服务的健康状态
    services=("frontend" "backend" "streaming" "mongodb" "redis")
    
    for service in "${services[@]}"; do
        if docker-compose ps "$service" | grep -q "Up"; then
            log_info "✓ $service 服务运行正常"
        else
            log_error "✗ $service 服务运行异常"
        fi
    done
    
    # 检查端口连通性
    ports=("$HTTP_PORT" "$API_PORT" "$RTMP_PORT")
    
    for port in "${ports[@]}"; do
        if nc -z localhost "$port" 2>/dev/null; then
            log_info "✓ 端口 $port 连通正常"
        else
            log_warn "✗ 端口 $port 连通异常"
        fi
    done
}

# 显示部署信息
show_deployment_info() {
    log_step "部署完成！"
    
    echo
    echo "================================"
    echo "学校直播系统部署信息"
    echo "================================"
    echo "前端访问地址: http://${HOST}:${HTTP_PORT}"
    echo "API接口地址: http://${HOST}:${API_PORT}"
    echo "推流地址: rtmp://${HOST}:${RTMP_PORT}/live/{stream_key}"
    echo "播放地址: http://${HOST}:${HLS_PORT}/live/{stream_key}.m3u8"
    echo
    echo "管理命令:"
    echo "  查看服务状态: docker-compose ps"
    echo "  查看日志: docker-compose logs -f [service_name]"
    echo "  重启服务: docker-compose restart [service_name]"
    echo "  停止服务: docker-compose down"
    echo
    echo "配置文件位置:"
    echo "  主配置: $CONFIG_FILE"
    echo "  环境变量: $ENV_FILE"
    echo "  SSL证书: ${SCRIPT_DIR}/ssl/"
    echo
    echo "日志文件位置: ${SCRIPT_DIR}/logs/"
    echo "上传文件位置: ${SCRIPT_DIR}/uploads/"
    echo "录制文件位置: ${SCRIPT_DIR}/recordings/"
    echo "================================"
}

# 清理函数
cleanup() {
    log_info "清理临时文件..."
    # 清理临时文件
    rm -f get-docker.sh
}

# 主函数
main() {
    echo "================================"
    echo "学校直播系统自动部署脚本"
    echo "School Live System Auto Deploy"
    echo "================================"
    echo
    
    # 设置清理陷阱
    trap cleanup EXIT
    
    # 检查参数
    case "${1:-}" in
        "install")
            check_root
            check_system
            install_dependencies
            install_docker
            install_nodejs
            ;;
        "deploy")
            read_config
            generate_env_file
            create_directories
            configure_firewall
            generate_ssl_certificate
            build_docker_images
            start_services
            init_database
            create_admin_user
            health_check
            show_deployment_info
            ;;
        "update")
            log_step "更新系统..."
            docker-compose pull
            docker-compose up -d
            health_check
            ;;
        "backup")
            log_step "备份系统..."
            ./scripts/backup.sh
            ;;
        "restore")
            log_step "恢复系统..."
            ./scripts/restore.sh "$2"
            ;;
        *)
            echo "用法: $0 {install|deploy|update|backup|restore}"
            echo
            echo "命令说明:"
            echo "  install  - 安装系统依赖"
            echo "  deploy   - 部署系统"
            echo "  update   - 更新系统"
            echo "  backup   - 备份系统"
            echo "  restore  - 恢复系统"
            echo
            echo "完整部署流程:"
            echo "  1. $0 install"
            echo "  2. 编辑 config.ini 配置文件"
            echo "  3. $0 deploy"
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"