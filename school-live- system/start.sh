#!/bin/bash
# 学校直播系统启动脚本

# 显示彩色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== 学校直播系统启动脚本 ===${NC}"
echo -e "${YELLOW}正在启动所有服务...${NC}"

# 检查 Docker 是否安装
if ! command -v docker &> /dev/null; then
    echo -e "${RED}错误: Docker 未安装，请先安装 Docker${NC}"
    exit 1
fi

# 检查 Docker Compose 是否安装
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}错误: Docker Compose 未安装，请先安装 Docker Compose${NC}"
    exit 1
fi

# 检查 .env 文件是否存在
if [ ! -f .env ]; then
    echo -e "${YELLOW}警告: .env 文件不存在，将使用默认配置${NC}"
fi

# 创建必要的目录
mkdir -p uploads recordings ssl

# 启动服务
echo -e "${GREEN}启动 Docker 容器...${NC}"
docker-compose up -d

# 检查服务状态
echo -e "${GREEN}检查服务状态...${NC}"
sleep 5
docker-compose ps

# 显示访问信息
echo -e "\n${GREEN}=== 服务已启动 ===${NC}"
echo -e "前端访问地址: ${YELLOW}http://localhost:${HTTP_PORT:-80}${NC}"
echo -e "API 地址: ${YELLOW}http://localhost:${HTTP_PORT:-80}/api${NC}"
echo -e "流媒体服务: ${YELLOW}rtmp://localhost:${RTMP_PORT:-1935}/live${NC}"
echo -e "HLS 播放地址: ${YELLOW}http://localhost:${HTTP_PORT:-80}/hls/[流名称].m3u8${NC}"
echo -e "Grafana 监控: ${YELLOW}http://localhost:${GRAFANA_PORT:-3001}${NC}"
echo -e "RabbitMQ 管理: ${YELLOW}http://localhost:15672${NC}"
echo -e "MinIO 控制台: ${YELLOW}http://localhost:9001${NC}"

echo -e "\n${GREEN}使用以下命令查看日志:${NC}"
echo -e "  docker-compose logs -f [服务名]"
echo -e "  例如: docker-compose logs -f backend"

echo -e "\n${GREEN}使用以下命令停止服务:${NC}"
echo -e "  docker-compose down"