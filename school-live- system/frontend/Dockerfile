# 前端开发容器：React Scripts Dev Server
FROM node:18-alpine

WORKDIR /app

# 容器内开发环境优化
ENV CI=true
ENV NODE_ENV=development
ENV PORT=3000
# 解决反向代理/容器网络下 WebSocket 注入端口问题
ENV WDS_SOCKET_PORT=0
# 解决宿主机挂载卷在容器内的文件变更监听问题
ENV CHOKIDAR_USEPOLLING=true

# 仅复制依赖清单，利用缓存加速安装
COPY package.json package-lock.json* ./

# 安装依赖（兼容某些包的 peer 依赖告警）
RUN npm install --legacy-peer-deps

# 复制代码（compose 中也会挂载 src/public，复制是为了容器独立可运行）
COPY public ./public
COPY src ./src

EXPOSE 3000

CMD ["npm", "start"]