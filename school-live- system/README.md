# 学校直播系统技术架构文档

## 项目概述

学校直播系统是一个面向教育场景的实时音视频直播平台，支持大规模并发直播、互动教学、录播回放等功能。系统采用现代化微服务架构，具备高可用、高并发、易扩展的特性。

## 目录结构

```
school-live-system/
├── docs/                          # 架构文档
│   ├── architecture/              # 架构图
│   ├── api/                       # API文档
│   └── deployment/                # 部署文档
├── frontend/                      # 前端应用
├── backend/                       # 后端服务
├── database/                      # 数据库脚本
├── infrastructure/                # 基础设施配置
└── docker/                        # Docker配置
```

## 核心特性

- 🎥 **实时直播**: 支持RTMP/WebRTC多协议直播推流
- 👥 **大规模并发**: 支持万级用户同时在线观看
- 🔐 **安全认证**: JWT + OAuth2.0双重认证机制
- 📱 **多端适配**: Web/移动端/小程序全平台支持
- 🎯 **智能调度**: 自动故障转移至腾讯会议备用方案
- 📊 **实时监控**: 完整的系统监控和告警机制
- 🚀 **弹性扩展**: 基于Kubernetes的自动扩缩容

## 技术栈

### 前端技术栈
- **框架**: React 18 + TypeScript 4.9
- **状态管理**: Redux Toolkit + RTK Query
- **UI组件**: Ant Design + Styled Components
- **直播播放**: Video.js + WebRTC
- **构建工具**: Vite + ESBuild

### 后端技术栈
- **运行时**: Node.js 18 LTS
- **框架**: Express.js + TypeScript
- **数据库**: MongoDB 6.0 + Redis 7.0
- **消息队列**: RabbitMQ 3.11
- **流媒体**: FFmpeg + SRS (Simple Realtime Server)
- **认证**: JWT + Passport.js

### 基础设施
- **容器化**: Docker + Docker Compose
- **编排**: Kubernetes 1.27
- **监控**: Prometheus + Grafana + ELK Stack
- **CDN**: 腾讯云CDN + 七牛云存储
- **负载均衡**: Nginx + HAProxy

## 快速开始

详细的部署和开发指南请参考：
- [系统架构设计](./docs/architecture/system-architecture.md)
- [部署指南](./docs/deployment/deployment-guide.md)
- [开发指南](./docs/development/development-guide.md)