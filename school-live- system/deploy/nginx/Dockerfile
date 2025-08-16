# 前端构建阶段
FROM node:18-alpine AS builder
WORKDIR /app

# 仅拷贝前端依赖清单，利用缓存
COPY frontend/package.json frontend/package-lock.json* /app/frontend/
WORKDIR /app/frontend
RUN npm ci --legacy-peer-deps || npm install --legacy-peer-deps

# 拷贝源码
COPY frontend /app/frontend

# 构建期环境变量（注入 React）
ARG REACT_APP_API_URL
ARG REACT_APP_WS_URL
ARG REACT_APP_STREAM_URL
ENV REACT_APP_API_URL=$REACT_APP_API_URL
ENV REACT_APP_WS_URL=$REACT_APP_WS_URL
ENV REACT_APP_STREAM_URL=$REACT_APP_STREAM_URL

# 产出静态文件
RUN npm run build

# 运行阶段：Nginx 托管静态资源
FROM nginx:alpine
# 覆盖默认站点配置
COPY deploy/nginx/conf.d/app.conf /etc/nginx/conf.d/default.conf
# 拷贝前端构建产物
COPY --from=builder /app/frontend/build /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]