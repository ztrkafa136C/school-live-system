# 学校直播系统架构设计

## 1. 系统分层架构

### 1.1 整体架构图

```mermaid
graph TB
    subgraph "客户端层 (Client Layer)"
        A1[Web前端<br/>React + TypeScript]
        A2[移动端App<br/>React Native]
        A3[小程序<br/>微信/支付宝]
    end
    
    subgraph "网关层 (Gateway Layer)"
        B1[API Gateway<br/>Kong/Nginx]
        B2[负载均衡器<br/>HAProxy]
        B3[CDN<br/>腾讯云CDN]
    end
    
    subgraph "应用服务层 (Application Layer)"
        C1[用户服务<br/>User Service]
        C2[直播服务<br/>Live Service]
        C3[认证服务<br/>Auth Service]
        C4[通知服务<br/>Notification Service]
        C5[文件服务<br/>File Service]
    end
    
    subgraph "流媒体层 (Media Layer)"
        D1[推流服务<br/>SRS Server]
        D2[转码服务<br/>FFmpeg Cluster]
        D3[录制服务<br/>Recording Service]
    end
    
    subgraph "数据层 (Data Layer)"
        E1[MongoDB<br/>主数据库]
        E2[Redis<br/>缓存/会话]
        E3[RabbitMQ<br/>消息队列]
        E4[MinIO<br/>对象存储]
    end
    
    subgraph "基础设施层 (Infrastructure Layer)"
        F1[Kubernetes<br/>容器编排]
        F2[Prometheus<br/>监控告警]
        F3[ELK Stack<br/>日志分析]
        F4[Consul<br/>服务发现]
    end
    
    A1 --> B1
    A2 --> B1
    A3 --> B1
    B1 --> B2
    B2 --> C1
    B2 --> C2
    B2 --> C3
    B2 --> C4
    B2 --> C5
    C2 --> D1
    C2 --> D2
    C2 --> D3
    C1 --> E1
    C2 --> E1
    C3 --> E2
    C4 --> E3
    C5 --> E4
    
    F1 --> C1
    F1 --> C2
    F1 --> C3
    F1 --> C4
    F1 --> C5
    F2 --> F1
    F3 --> F1
    F4 --> F1
```

### 1.2 技术架构分层说明

#### 客户端层 (Client Layer)
- **Web前端**: 基于React 18 + TypeScript的SPA应用
- **移动端**: React Native跨平台应用
- **小程序**: 微信/支付宝小程序，轻量级观看体验

#### 网关层 (Gateway Layer)
- **API Gateway**: 统一API入口，处理路由、限流、认证
- **负载均衡**: 请求分发和故障转移
- **CDN**: 静态资源和视频流分发加速

#### 应用服务层 (Application Layer)
- **微服务架构**: 按业务域拆分的独立服务
- **服务间通信**: RESTful API + 消息队列
- **数据一致性**: 分布式事务和最终一致性

#### 流媒体层 (Media Layer)
- **推流接收**: RTMP/WebRTC协议支持
- **实时转码**: 多码率自适应转码
- **录制存储**: 自动录制和云存储

#### 数据层 (Data Layer)
- **主数据库**: MongoDB集群，存储业务数据
- **缓存层**: Redis集群，会话和热点数据缓存
- **消息队列**: RabbitMQ，异步任务处理
- **对象存储**: MinIO，文件和视频存储

#### 基础设施层 (Infrastructure Layer)
- **容器编排**: Kubernetes集群管理
- **监控告警**: Prometheus + Grafana
- **日志分析**: ELK Stack
- **服务发现**: Consul服务注册与发现

## 2. 详细技术组件说明

### 2.1 前端技术架构

#### 2.1.1 React + TypeScript 技术栈

```typescript
// 项目结构
src/
├── components/          # 通用组件
│   ├── LivePlayer/     # 直播播放器组件
│   ├── ChatRoom/       # 聊天室组件
│   └── UserAuth/       # 用户认证组件
├── pages/              # 页面组件
│   ├── LiveRoom/       # 直播间页面
│   ├── Dashboard/      # 管理面板
│   └── Profile/        # 用户中心
├── hooks/              # 自定义Hooks
├── services/           # API服务层
├── store/              # Redux状态管理
├── utils/              # 工具函数
└── types/              # TypeScript类型定义
```

#### 2.1.2 核心技术选型

| 技术 | 版本 | 用途 | 选择理由 |
|------|------|------|----------|
| React | 18.2.0 | 前端框架 | 生态成熟，性能优秀，支持并发特性 |
| TypeScript | 4.9.5 | 类型系统 | 提供类型安全，提升开发效率 |
| Redux Toolkit | 1.9.5 | 状态管理 | 简化Redux使用，内置最佳实践 |
| Ant Design | 5.6.2 | UI组件库 | 企业级组件，设计规范统一 |
| Video.js | 8.3.0 | 视频播放 | 支持多种格式，插件丰富 |
| Socket.io | 4.7.1 | 实时通信 | WebSocket封装，兼容性好 |

#### 2.1.3 直播播放器实现

```typescript
// LivePlayer组件核心实现
interface LivePlayerProps {
  streamUrl: string;
  autoplay?: boolean;
  controls?: boolean;
  onPlayerReady?: (player: any) => void;
}

const LivePlayer: React.FC<LivePlayerProps> = ({
  streamUrl,
  autoplay = true,
  controls = true,
  onPlayerReady
}) => {
  const videoRef = useRef<HTMLVideoElement>(null);
  const playerRef = useRef<any>(null);

  useEffect(() => {
    if (videoRef.current) {
      // 初始化Video.js播放器
      playerRef.current = videojs(videoRef.current, {
        autoplay,
        controls,
        responsive: true,
        fluid: true,
        sources: [{
          src: streamUrl,
          type: 'application/x-mpegURL' // HLS格式
        }],
        plugins: {
          // WebRTC插件配置
          webrtc: {
            servers: ['wss://live.example.com/webrtc']
          }
        }
      });

      onPlayerReady?.(playerRef.current);
    }

    return () => {
      if (playerRef.current) {
        playerRef.current.dispose();
      }
    };
  }, [streamUrl]);

  return (
    <div className="live-player-container">
      <video
        ref={videoRef}
        className="video-js vjs-default-skin"
        data-setup="{}"
      />
    </div>
  );
};
```

### 2.2 后端技术架构

#### 2.2.1 Node.js + Express 模块化设计

```
backend/
├── src/
│   ├── controllers/        # 控制器层
│   │   ├── auth.controller.ts
│   │   ├── live.controller.ts
│   │   └── user.controller.ts
│   ├── services/          # 业务逻辑层
│   │   ├── auth.service.ts
│   │   ├── live.service.ts
│   │   └── streaming.service.ts
│   ├── models/            # 数据模型层
│   │   ├── User.model.ts
│   │   ├── LiveRoom.model.ts
│   │   └── StreamSession.model.ts
│   ├── middleware/        # 中间件
│   │   ├── auth.middleware.ts
│   │   ├── validation.middleware.ts
│   │   └── rateLimit.middleware.ts
│   ├── routes/            # 路由定义
│   │   ├── auth.routes.ts
│   │   ├── live.routes.ts
│   │   └── api.routes.ts
│   ├── utils/             # 工具函数
│   │   ├── jwt.util.ts
│   │   ├── encryption.util.ts
│   │   └── streaming.util.ts
│   ├── config/            # 配置文件
│   │   ├── database.config.ts
│   │   ├── redis.config.ts
│   │   └── streaming.config.ts
│   └── app.ts             # 应用入口
├── tests/                 # 测试文件
├── docker/                # Docker配置
└── package.json
```

#### 2.2.2 核心服务模块

```typescript
// 直播服务核心实现
@Service()
export class LiveService {
  constructor(
    private liveRoomRepository: LiveRoomRepository,
    private streamingService: StreamingService,
    private notificationService: NotificationService
  ) {}

  async createLiveRoom(userId: string, roomData: CreateLiveRoomDto): Promise<LiveRoom> {
    // 1. 创建直播间记录
    const liveRoom = await this.liveRoomRepository.create({
      ...roomData,
      hostId: userId,
      status: LiveRoomStatus.PREPARING,
      createdAt: new Date()
    });

    // 2. 生成推流地址
    const streamKey = this.generateStreamKey(liveRoom.id);
    const pushUrl = `rtmp://live.example.com/live/${streamKey}`;
    const playUrl = `https://live.example.com/hls/${streamKey}.m3u8`;

    // 3. 更新直播间流媒体信息
    await this.liveRoomRepository.update(liveRoom.id, {
      streamKey,
      pushUrl,
      playUrl
    });

    // 4. 初始化流媒体服务
    await this.streamingService.initializeStream(streamKey);

    // 5. 发送通知
    await this.notificationService.notifyRoomCreated(liveRoom);

    return liveRoom;
  }

  async startLive(roomId: string, userId: string): Promise<void> {
    const room = await this.liveRoomRepository.findById(roomId);
    
    if (!room || room.hostId !== userId) {
      throw new UnauthorizedException('无权限操作此直播间');
    }

    // 1. 检查推流状态
    const isStreamActive = await this.streamingService.checkStreamStatus(room.streamKey);
    if (!isStreamActive) {
      throw new BadRequestException('推流未开始，无法开始直播');
    }

    // 2. 更新直播间状态
    await this.liveRoomRepository.update(roomId, {
      status: LiveRoomStatus.LIVE,
      startTime: new Date()
    });

    // 3. 启动录制
    await this.streamingService.startRecording(room.streamKey);

    // 4. 发送开播通知
    await this.notificationService.notifyLiveStarted(room);
  }

  private generateStreamKey(roomId: string): string {
    const timestamp = Date.now();
    const random = Math.random().toString(36).substring(2);
    return `${roomId}_${timestamp}_${random}`;
  }
}
```

### 2.3 数据库设计

#### 2.3.1 MongoDB 数据模型关系图

```mermaid
erDiagram
    User ||--o{ LiveRoom : hosts
    User ||--o{ ViewRecord : watches
    User ||--o{ ChatMessage : sends
    LiveRoom ||--o{ ViewRecord : has
    LiveRoom ||--o{ ChatMessage : contains
    LiveRoom ||--o{ StreamSession : generates
    LiveRoom ||--o{ Recording : produces
    
    User {
        ObjectId _id PK
        string username
        string email
        string password_hash
        string avatar_url
        enum role
        datetime created_at
        datetime updated_at
        boolean is_active
    }
    
    LiveRoom {
        ObjectId _id PK
        ObjectId host_id FK
        string title
        string description
        string cover_image
        enum status
        string stream_key
        string push_url
        string play_url
        datetime start_time
        datetime end_time
        int viewer_count
        datetime created_at
        datetime updated_at
    }
    
    ViewRecord {
        ObjectId _id PK
        ObjectId user_id FK
        ObjectId room_id FK
        datetime join_time
        datetime leave_time
        int duration
        string ip_address
        string user_agent
    }
    
    ChatMessage {
        ObjectId _id PK
        ObjectId user_id FK
        ObjectId room_id FK
        string content
        enum message_type
        datetime created_at
        boolean is_deleted
    }
    
    StreamSession {
        ObjectId _id PK
        ObjectId room_id FK
        string session_id
        enum protocol
        string client_ip
        datetime start_time
        datetime end_time
        long bytes_sent
        long bytes_received
    }
    
    Recording {
        ObjectId _id PK
        ObjectId room_id FK
        string file_path
        string file_url
        long file_size
        int duration
        enum status
        datetime created_at
        datetime processed_at
    }
```

#### 2.3.2 数据模型定义

```typescript
// User模型
export interface User {
  _id: ObjectId;
  username: string;
  email: string;
  passwordHash: string;
  avatarUrl?: string;
  role: UserRole;
  profile: {
    realName?: string;
    phone?: string;
    department?: string;
    studentId?: string;
  };
  permissions: string[];
  isActive: boolean;
  lastLoginAt?: Date;
  createdAt: Date;
  updatedAt: Date;
}

// LiveRoom模型
export interface LiveRoom {
  _id: ObjectId;
  hostId: ObjectId;
  title: string;
  description?: string;
  coverImage?: string;
  category: string;
  tags: string[];
  status: LiveRoomStatus;
  streamConfig: {
    streamKey: string;
    pushUrl: string;
    playUrl: string;
    protocol: StreamProtocol;
    quality: StreamQuality[];
  };
  statistics: {
    viewerCount: number;
    peakViewers: number;
    totalViews: number;
    duration: number;
  };
  settings: {
    isPublic: boolean;
    allowChat: boolean;
    allowRecord: boolean;
    maxViewers?: number;
  };
  schedule?: {
    startTime: Date;
    endTime: Date;
    isRecurring: boolean;
    recurringPattern?: string;
  };
  createdAt: Date;
  updatedAt: Date;
}

// 枚举定义
export enum UserRole {
  STUDENT = 'student',
  TEACHER = 'teacher',
  ADMIN = 'admin',
  SUPER_ADMIN = 'super_admin'
}

export enum LiveRoomStatus {
  PREPARING = 'preparing',
  SCHEDULED = 'scheduled',
  LIVE = 'live',
  ENDED = 'ended',
  CANCELLED = 'cancelled'
}

export enum StreamProtocol {
  RTMP = 'rtmp',
  WEBRTC = 'webrtc',
  HLS = 'hls',
  DASH = 'dash'
}
```

### 2.4 流媒体技术实现

#### 2.4.1 直播推流/拉流架构

```mermaid
graph LR
    subgraph "推流端 (Publisher)"
        A1[OBS Studio]
        A2[移动端推流]
        A3[Web推流]
    end
    
    subgraph "流媒体服务器"
        B1[SRS Server<br/>RTMP接收]
        B2[FFmpeg<br/>转码集群]
        B3[HLS切片<br/>生成器]
        B4[WebRTC<br/>信令服务器]
    end
    
    subgraph "CDN分发"
        C1[腾讯云CDN]
        C2[七牛云CDN]
        C3[边缘节点]
    end
    
    subgraph "播放端 (Player)"
        D1[Web播放器]
        D2[移动端播放器]
        D3[小程序播放器]
    end
    
    A1 -->|RTMP推流| B1
    A2 -->|RTMP推流| B1
    A3 -->|WebRTC推流| B4
    
    B1 --> B2
    B2 --> B3
    B3 -->|HLS流| C1
    B4 -->|WebRTC流| D1
    
    C1 --> C3
    C2 --> C3
    C3 --> D1
    C3 --> D2
    C3 --> D3
```

#### 2.4.2 SRS服务器配置

```nginx
# SRS配置文件 srs.conf
listen              1935;
max_connections     10000;
srs_log_tank        file;
srs_log_file        ./objs/srs.log;

http_api {
    enabled         on;
    listen          1985;
    crossdomain     on;
}

http_server {
    enabled         on;
    listen          8080;
    dir             ./objs/nginx/html;
}

rtc_server {
    enabled on;
    listen 8000;
    candidate $CANDIDATE;
}

vhost __defaultVhost__ {
    # RTMP转HLS
    hls {
        enabled         on;
        hls_path        ./objs/nginx/html;
        hls_fragment    2;
        hls_window      60;
        hls_on_error    ignore;
    }
    
    # WebRTC配置
    rtc {
        enabled     on;
        bframe      discard;
    }
    
    # 录制配置
    dvr {
        enabled      on;
        dvr_path     ./objs/nginx/html/[app]/[stream].[timestamp].flv;
        dvr_plan     session;
    }
    
    # 转码配置
    transcode {
        enabled     on;
        ffmpeg      ./objs/ffmpeg/bin/ffmpeg;
        engine ff {
            enabled         on;
            vfilter {
                v               quiet;
                vf              scale=1280:720;
            }
            vcodec          libx264;
            vbitrate        2000;
            vfps            25;
            vwidth          1280;
            vheight         720;
            vthreads        4;
            vprofile        main;
            vpreset         medium;
            acodec          aac;
            abitrate        128;
            asample_rate    44100;
            achannels       2;
            output          rtmp://127.0.0.1:[port]/[app]?vhost=[vhost]/[stream]_720p;
        }
    }
    
    # 推流认证
    refer {
        enabled         on;
        all             off;
        publish         rtmp://live.example.com;
        play            http://live.example.com;
    }
}
```

#### 2.4.3 FFmpeg转码服务

```typescript
// 转码服务实现
@Service()
export class TranscodingService {
  private ffmpegPool: FFmpegPool;

  constructor() {
    this.ffmpegPool = new FFmpegPool({
      maxWorkers: 4,
      timeout: 30000
    });
  }

  async transcodeStream(inputUrl: string, outputConfigs: TranscodeConfig[]): Promise<string[]> {
    const outputUrls: string[] = [];

    for (const config of outputConfigs) {
      const outputUrl = await this.createTranscodeTask(inputUrl, config);
      outputUrls.push(outputUrl);
    }

    return outputUrls;
  }

  private async createTranscodeTask(inputUrl: string, config: TranscodeConfig): Promise<string> {
    const outputUrl = `rtmp://127.0.0.1:1935/live/${config.streamKey}`;
    
    const ffmpegArgs = [
      '-i', inputUrl,
      '-c:v', 'libx264',
      '-preset', 'veryfast',
      '-tune', 'zerolatency',
      '-profile:v', 'baseline',
      '-level', '3.0',
      '-s', `${config.width}x${config.height}`,
      '-b:v', `${config.videoBitrate}k`,
      '-maxrate', `${config.videoBitrate * 1.2}k`,
      '-bufsize', `${config.videoBitrate * 2}k`,
      '-r', config.fps.toString(),
      '-g', (config.fps * 2).toString(),
      '-c:a', 'aac',
      '-b:a', `${config.audioBitrate}k`,
      '-ar', '44100',
      '-ac', '2',
      '-f', 'flv',
      outputUrl
    ];

    await this.ffmpegPool.execute(ffmpegArgs);
    return outputUrl;
  }
}

// 转码配置接口
interface TranscodeConfig {
  streamKey: string;
  width: number;
  height: number;
  videoBitrate: number; // kbps
  audioBitrate: number; // kbps
  fps: number;
  quality: 'low' | 'medium' | 'high' | 'ultra';
}

// 预设转码配置
export const TRANSCODE_PRESETS: Record<string, TranscodeConfig> = {
  '360p': {
    streamKey: '',
    width: 640,
    height: 360,
    videoBitrate: 800,
    audioBitrate: 96,
    fps: 25,
    quality: 'low'
  },
  '720p': {
    streamKey: '',
    width: 1280,
    height: 720,
    videoBitrate: 2000,
    audioBitrate: 128,
    fps: 30,
    quality: 'medium'
  },
  '1080p': {
    streamKey: '',
    width: 1920,
    height: 1080,
    videoBitrate: 4000,
    audioBitrate: 192,
    fps: 30,
    quality: 'high'
  }
};
```

## 3. 关键业务流程时序图

### 3.1 用户认证流程

```mermaid
sequenceDiagram
    participant C as 客户端
    participant G as API Gateway
    participant A as 认证服务
    participant R as Redis
    participant D as MongoDB
    participant T as 腾讯会议API

    Note over C,T: 用户登录认证流程
    
    C->>G: 1. 登录请求 (username, password)
    G->>A: 2. 转发登录请求
    A->>D: 3. 查询用户信息
    D-->>A: 4. 返回用户数据
    
    alt 用户存在且密码正确
        A->>A: 5. 验证密码
        A->>A: 6. 生成JWT Token
        A->>R: 7. 存储会话信息
        A->>T: 8. 获取腾讯会议Token
        T-->>A: 9. 返回会议Token
        A-->>G: 10. 返回认证成功
        G-->>C: 11. 返回Token和用户信息
    else 认证失败
        A-->>G: 10. 返回认证失败
        G-->>C: 11. 返回错误信息
    end
    
    Note over C,T: Token刷新流程
    
    C->>G: 12. 刷新Token请求
    G->>A: 13. 验证Refresh Token
    A->>R: 14. 检查Token状态
    R-->>A: 15. 返回Token信息
    A->>A: 16. 生成新的Access Token
    A->>R: 17. 更新会话信息
    A-->>G: 18. 返回新Token
    G-->>C: 19. 返回新Token
```

### 3.2 直播创建与管理流程

```mermaid
sequenceDiagram
    participant T as 教师端
    participant G as API Gateway
    participant L as 直播服务
    participant S as 流媒体服务
    participant D as MongoDB
    participant N as 通知服务
    participant CDN as CDN服务

    Note over T,CDN: 创建直播间流程
    
    T->>G: 1. 创建直播间请求
    G->>L: 2. 转发创建请求
    L->>D: 3. 创建直播间记录
    D-->>L: 4. 返回直播间ID
    L->>S: 5. 生成推流地址
    S-->>L: 6. 返回推流配置
    L->>CDN: 7. 配置CDN分发
    CDN-->>L: 8. 返回播放地址
    L->>D: 9. 更新直播间配置
    L->>N: 10. 发送创建通知
    L-->>G: 11. 返回直播间信息
    G-->>T: 12. 返回创建结果
    
    Note over T,CDN: 开始直播流程
    
    T->>T: 13. 开始推流 (OBS/移动端)
    S->>S: 14. 检测到推流
    S->>L: 15. 推流状态回调
    L->>D: 16. 更新直播状态
    L->>S: 17. 启动转码任务
    S->>CDN: 18. 推送多码率流
    L->>N: 19. 发送开播通知
    N->>N: 20. 推送给订阅用户
    
    Note over T,CDN: 直播监控流程
    
    loop 直播过程中
        S->>L: 21. 推流状态监控
        L->>D: 22. 更新观看统计
        L->>L: 23. 检查直播健康状态
    end
    
    Note over T,CDN: 结束直播流程
    
    T->>T: 24. 停止推流
    S->>L: 25. 推流断开回调
    L->>D: 26. 更新直播状态为已结束
    L->>S: 27. 停止录制和转码
    S-->>L: 28. 返回录制文件信息
    L->>D: 29. 保存录制记录
    L->>N: 30. 发送直播结束通知
```

### 3.3 腾讯会议备用方案触发机制

```mermaid
sequenceDiagram
    participant M as 监控系统
    participant L as 直播服务
    participant T as 腾讯会议API
    participant N as 通知服务
    participant U as 用户端
    participant D as MongoDB

    Note over M,D: 故障检测与切换流程
    
    M->>M: 1. 监控直播流状态
    M->>M: 2. 检测到推流异常
    
    alt 推流中断超过30秒
        M->>L: 3. 触发故障告警
        L->>L: 4. 执行故障恢复策略
        
        alt 自动恢复失败
            L->>T: 5. 创建腾讯会议
            T-->>L: 6. 返回会议信息
            L->>D: 7. 更新直播间备用方案
            L->>N: 8. 发送切换通知
            N->>U: 9. 推送会议链接
            U->>T: 10. 跳转到腾讯会议
        else 自动恢复成功
            L->>M: 5. 恢复正常监控
            L->>N: 6. 发送恢复通知
        end
    end
    
    Note over M,D: 手动切换流程
    
    U->>L: 11. 手动请求切换到会议
    L->>T: 12. 创建或获取会议信息
    T-->>L: 13. 返回会议详情
    L->>D: 14. 记录切换日志
    L-->>U: 15. 返回会议链接
    U->>T: 16. 加入腾讯会议
```

## 4. 部署架构

### 4.1 Docker容器化部署方案

#### 4.1.1 容器架构图

```mermaid
graph TB
    subgraph "Docker Compose 开发环境"
        subgraph "应用容器"
            A1[frontend:latest<br/>Nginx + React]
            A2[backend:latest<br/>Node.js + Express]
            A3[streaming:latest<br/>SRS + FFmpeg]
        end
        
        subgraph "数据容器"
            B1[mongodb:6.0<br/>主数据库]
            B2[redis:7.0<br/>缓存服务]
            B3[rabbitmq:3.11<br/>消息队列]
            B4[minio:latest<br/>对象存储]
        end
        
        subgraph "基础设施容器"
            C1[nginx:alpine<br/>反向代理]
            C2[prometheus:latest<br/>监控收集]
            C3[grafana:latest<br/>监控面板]
        end
    end
    
    A1 --> C1
    A2 --> C1
    A3 --> C1
    A2 --> B1
    A2 --> B2
    A2 --> B3
    A2 --> B4
    C2 --> A2
    C2 --> A3
    C3 --> C2
```

#### 4.1.2 Docker Compose 配置

```yaml
# docker-compose.yml
version: '3.8'

services:
  # 前端服务
  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: school-live-frontend
    ports:
      - "3000:80"
    volumes:
      - ./frontend/nginx.conf:/etc/nginx/nginx.conf
    depends_on:
      - backend
    networks:
      - school-live-network

  # 后端服务
  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: school-live-backend
    ports:
      - "8000:8000"
    environment:
      - NODE_ENV=production
      - MONGODB_URI=mongodb://mongodb:27017/school_live
      - REDIS_URL=redis://redis:6379
      - RABBITMQ_URL=amqp://rabbitmq:5672
      - JWT_SECRET=${JWT_SECRET}
    volumes:
      - ./backend/uploads:/app/uploads
      - ./backend/logs:/app/logs
    depends_on:
      - mongodb
      - redis
      - rabbitmq
    networks:
      - school-live-network

  # 流媒体服务
  streaming:
    build:
      context: ./streaming
      dockerfile: Dockerfile
    container_name: school-live-streaming
    ports:
      - "1935:1935"  # RTMP
      - "8080:8080"  # HTTP-FLV
      - "1985:1985"  # API
      - "8000:8000"  # WebRTC
    volumes:
      - ./streaming/srs.conf:/usr/local/srs/conf/srs.conf
      - ./streaming/recordings:/usr/local/srs/objs/nginx/html
    networks:
      - school-live-network

  # MongoDB数据库
  mongodb:
    image: mongo:6.0
    container_name: school-live-mongodb
    ports:
      - "27017:27017"
    environment:
      - MONGO_INITDB_ROOT_USERNAME=admin
      - MONGO_INITDB_ROOT_PASSWORD=${MONGO_PASSWORD}
      - MONGO_INITDB_DATABASE=school_live
    volumes:
      - mongodb_data:/data/db
      - ./database/init:/docker-entrypoint-initdb.d
    networks:
      - school-live-network

  # Redis缓存
  redis:
    image: redis:7.0-alpine
    container_name: school-live-redis
    ports:
      - "6379:6379"
    command: redis-server --requirepass ${REDIS_PASSWORD}
    volumes:
      - redis_data:/data
    networks:
      - school-live-network

  # RabbitMQ消息队列
  rabbitmq:
    image: rabbitmq:3.11-management
    container_name: school-live-rabbitmq
    ports:
      - "5672:5672"
      - "15672:15672"
    environment:
      - RABBITMQ_DEFAULT_USER=admin
      - RABBITMQ_DEFAULT_PASS=${RABBITMQ_PASSWORD}
    volumes:
      - rabbitmq_data:/var/lib/rabbitmq
    networks:
      - school-live-network

  # MinIO对象存储
  minio:
    image: minio/minio:latest
    container_name: school-live-minio
    ports:
      - "9000:9000"
      - "9001:9001"
    environment:
      - MINIO_ROOT_USER=admin
      - MINIO_ROOT_PASSWORD=${MINIO_PASSWORD}
    command: server /data --console-address ":9001"
    volumes:
      - minio_data:/data
    networks:
      - school-live-network

  # Nginx反向代理
  nginx:
    image: nginx:alpine
    container_name: school-live-nginx
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf
      - ./nginx/ssl:/etc/nginx/ssl
    depends_on:
      - frontend
      - backend
      - streaming
    networks:
      - school-live-network

  # Prometheus监控
  prometheus:
    image: prom/prometheus:latest
    container_name: school-live-prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./monitoring/prometheus.yml:/etc/prometheus/prometheus.yml
      - prometheus_data:/prometheus
    networks:
      - school-live-network

  # Grafana监控面板
  grafana:
    image: grafana/grafana:latest
    container_name: school-live-grafana
    ports:
      - "3001:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=${GRAFANA_PASSWORD}
    volumes:
      - grafana_data:/var/lib/grafana
      - ./monitoring/grafana/dashboards:/etc/grafana/provisioning/dashboards
    networks:
      - school-live-network

volumes:
  mongodb_data:
  redis_data:
  rabbitmq_data:
  minio_data:
  prometheus_data:
  grafana_data:

networks:
  school-live-network:
    driver: bridge
```

### 4.2 生产环境网络拓扑

```mermaid
graph TB
    subgraph "外部网络"
        U1[学生用户]
        U2[教师用户]
        U3[管理员]
        CDN[腾讯云CDN]
    end
    
    subgraph "DMZ区域"
        LB[负载均衡器<br/>HAProxy]
        WAF[Web应用防火墙]
        SSL[SSL终端]
    end
    
    subgraph "Kubernetes集群"
        subgraph "Web层 Namespace"
            W1[Frontend Pod 1]
            W2[Frontend Pod 2]
            W3[Frontend Pod 3]
        end
        
        subgraph "应用层 Namespace"
            A1[Backend Pod 1]
            A2[Backend Pod 2]
            A3[Backend Pod 3]
            S1[Streaming Pod 1]
            S2[Streaming Pod 2]
        end
        
        subgraph "数据层 Namespace"
            D1[MongoDB Primary]
            D2[MongoDB Secondary]
            D3[MongoDB Arbiter]
            R1[Redis Master]
            R2[Redis Slave]
            MQ[RabbitMQ Cluster]
        end
    end
    
    subgraph "存储层"
        NFS[NFS共享存储]
        OSS[对象存储服务]
    end
    
    subgraph "监控层"
        MON[Prometheus集群]
        LOG[ELK Stack]
        ALERT[AlertManager]
    end
    
    U1 --> CDN
    U2 --> CDN
    U3 --> SSL
    CDN --> LB
    SSL --> WAF
    WAF --> LB
    
    LB --> W1
    LB --> W2
    LB --> W3
    
    W1 --> A1
    W2 --> A2
    W3 --> A3
    
    A1 --> D1
    A2 --> D1
    A3 --> D1
    A1 --> R1
    A2 --> R1
    A3 --> R1
    A1 --> MQ
    A2 --> MQ
    A3 --> MQ
    
    S1 --> OSS
    S2 --> OSS
    
    D1 --> D2
    D2 --> D3
    R1 --> R2
    
    MON --> A1
    MON --> A2
    MON --> A3
    LOG --> A1
    LOG --> A2
    LOG --> A3
```

### 4.3 高可用性设计

#### 4.3.1 服务高可用架构

```mermaid
graph TB
    subgraph "多可用区部署"
        subgraph "可用区A"
            AZ_A1[Web服务器 x2]
            AZ_A2[应用服务器 x2]
            AZ_A3[数据库主节点]
            AZ_A4[Redis主节点]
        end
        
        subgraph "可用区B"
            AZ_B1[Web服务器 x2]
            AZ_B2[应用服务器 x2]
            AZ_B3[数据库从节点]
            AZ_B4[Redis从节点]
        end
        
        subgraph "可用区C"
            AZ_C1[Web服务器 x1]
            AZ_C2[应用服务器 x1]
            AZ_C3[数据库仲裁节点]
            AZ_C4[Redis哨兵]
        end
    end
    
    subgraph "负载均衡层"
        LB1[主负载均衡器]
        LB2[备负载均衡器]
    end
    
    subgraph "存储层"
        STORAGE1[主存储集群]
        STORAGE2[备存储集群]
    end
    
    LB1 --> AZ_A1
    LB1 --> AZ_B1
    LB1 --> AZ_C1
    LB2 --> AZ_A1
    LB2 --> AZ_B1
    LB2 --> AZ_C1
    
    AZ_A2 --> AZ_A3
    AZ_B2 --> AZ_A3
    AZ_C2 --> AZ_A3
    
    AZ_A3 --> AZ_B3
    AZ_B3 --> AZ_C3
    
    AZ_A4 --> AZ_B4
    AZ_B4 --> AZ_C4
    
    AZ_A2 --> STORAGE1
    AZ_B2 --> STORAGE1
    STORAGE1 --> STORAGE2
```

#### 4.3.2 故障转移机制

```typescript
// 健康检查和故障转移服务
@Service()
export class HealthCheckService {
  private healthChecks: Map<string, HealthCheck> = new Map();
  private failoverStrategies: Map<string, FailoverStrategy> = new Map();

  constructor(
    private notificationService: NotificationService,
    private loadBalancerService: LoadBalancerService
  ) {
    this.initializeHealthChecks();
    this.initializeFailoverStrategies();
  }

  private initializeHealthChecks(): void {
    // 数据库健康检查
    this.healthChecks.set('mongodb', {
      name: 'MongoDB',
      checkInterval: 30000, // 30秒
      timeout: 5000,
      retryCount: 3,
      checkFunction: this.checkMongoDBHealth.bind(this)
    });

    // Redis健康检查
    this.healthChecks.set('redis', {
      name: 'Redis',
      checkInterval: 15000, // 15秒
      timeout: 3000,
      retryCount: 2,
      checkFunction: this.checkRedisHealth.bind(this)
    });

    // 流媒体服务健康检查
    this.healthChecks.set('streaming', {
      name: 'Streaming Service',
      checkInterval: 10000, // 10秒
      timeout: 5000,
      retryCount: 3,
      checkFunction: this.checkStreamingHealth.bind(this)
    });
  }

  private initializeFailoverStrategies(): void {
    // MongoDB故障转移策略
    this.failoverStrategies.set('mongodb', {
      name: 'MongoDB Failover',
      priority: 1,
      autoFailover: true,
      failoverFunction: this.mongoDBFailover.bind(this)
    });

    // 流媒体服务故障转移策略
    this.failoverStrategies.set('streaming', {
      name: 'Streaming Failover',
      priority: 2,
      autoFailover: true,
      failoverFunction: this.streamingFailover.bind(this)
    });
  }

  async startHealthMonitoring(): Promise<void> {
    for (const [key, healthCheck] of this.healthChecks) {
      setInterval(async () => {
        await this.performHealthCheck(key, healthCheck);
      }, healthCheck.checkInterval);
    }
  }

  private async performHealthCheck(key: string, healthCheck: HealthCheck): Promise<void> {
    let retryCount = 0;
    let isHealthy = false;

    while (retryCount < healthCheck.retryCount && !isHealthy) {
      try {
        isHealthy = await Promise.race([
          healthCheck.checkFunction(),
          new Promise<boolean>((_, reject) => 
            setTimeout(() => reject(new Error('Health check timeout')), healthCheck.timeout)
          )
        ]);
      } catch (error) {
        retryCount++;
        if (retryCount >= healthCheck.retryCount) {
          await this.handleHealthCheckFailure(key, healthCheck, error);
        }
      }
    }

    if (isHealthy) {
      await this.handleHealthCheckSuccess(key, healthCheck);
    }
  }

  private async handleHealthCheckFailure(
    key: string, 
    healthCheck: HealthCheck, 
    error: any
  ): Promise<void> {
    console.error(`Health check failed for ${healthCheck.name}:`, error);
    
    // 发送告警通知
    await this.notificationService.sendAlert({
      type: 'HEALTH_CHECK_FAILED',
      service: healthCheck.name,
      error: error.message,
      timestamp: new Date()
    });

    // 执行故障转移
    const failoverStrategy = this.failoverStrategies.get(key);
    if (failoverStrategy && failoverStrategy.autoFailover) {
      await failoverStrategy.failoverFunction();
    }
  }

  private async mongoDBFailover(): Promise<void> {
    console.log('Executing MongoDB failover...');
    
    // 1. 检查副本集状态
    const replicaSetStatus = await this.checkReplicaSetStatus();
    
    // 2. 如果主节点故障，触发选举
    if (!replicaSetStatus.primary) {
      await this.triggerReplicaSetElection();
    }
    
    // 3. 更新应用程序连接字符串
    await this.updateDatabaseConnection();
    
    // 4. 发送故障转移完成通知
    await this.notificationService.sendAlert({
      type: 'FAILOVER_COMPLETED',
      service: 'MongoDB',
      message: 'MongoDB failover completed successfully',
      timestamp: new Date()
    });
  }

  private async streamingFailover(): Promise<void> {
    console.log('Executing streaming service failover...');
    
    // 1. 检查备用流媒体服务器状态
    const backupServers = await this.getBackupStreamingServers();
    
    // 2. 选择最佳备用服务器
    const bestBackup = this.selectBestBackupServer(backupServers);
    
    // 3. 迁移活跃流到备用服务器
    await this.migrateActiveStreams(bestBackup);
    
    // 4. 更新负载均衡器配置
    await this.loadBalancerService.updateUpstreamServers('streaming', [bestBackup]);
    
    // 5. 通知用户切换到腾讯会议（如果需要）
    await this.triggerTencentMeetingBackup();
  }
}

// 健康检查接口定义
interface HealthCheck {
  name: string;
  checkInterval: number;
  timeout: number;
  retryCount: number;
  checkFunction: () => Promise<boolean>;
}

interface FailoverStrategy {
  name: string;
  priority: number;
  autoFailover: boolean;
  failoverFunction: () => Promise<void>;
}
```

## 5. 安全架构

### 5.1 JWT认证流程

```mermaid
sequenceDiagram
    participant C as 客户端
    participant G as API Gateway
    participant A as 认证服务
    participant R as Redis
    participant RS as 资源服务器

    Note over C,RS: JWT认证完整流程
    
    C->>G: 1. 登录请求 (credentials)
    G->>A: 2. 转发认证请求
    A->>A: 3. 验证用户凭据
    A->>A: 4. 生成JWT Token
    
    Note right of A: Access Token (15分钟)<br/>Refresh Token (7天)
    
    A->>R: 5. 存储Token元数据
    A-->>G: 6. 返回Token
    G-->>C: 7. 返回认证结果
    
    Note over C,RS: 访问受保护资源
    
    C->>G: 8. API请求 + JWT Token
    G->>G: 9. 验证Token签名
    G->>R: 10. 检查Token状态
    R-->>G: 11. 返回Token信息
    
    alt Token有效
        G->>RS: 12. 转发请求
        RS-->>G: 13. 返回资源
        G-->>C: 14. 返回响应
    else Token无效/过期
        G-->>C: 12. 返回401未授权
        C->>G: 13. 刷新Token请求
        G->>A: 14. 验证Refresh Token
        A->>A: 15. 生成新Access Token
        A-->>G: 16. 返回新Token
        G-->>C: 17. 返回新Token
    end
```

### 5.2 数据加密策略

#### 5.2.1 加密架构图

```mermaid
graph TB
    subgraph "传输层加密"
        TLS[TLS 1.3<br/>端到端加密]
        CERT[SSL证书<br/>Let's Encrypt]
    end
    
    subgraph "应用层加密"
        JWT_ENC[JWT Token<br/>RS256签名]
        API_ENC[API数据<br/>AES-256加密]
        PWD_ENC[密码加密<br/>bcrypt + salt]
    end
    
    subgraph "数据库加密"
        DB_ENC[MongoDB<br/>字段级加密]
        BACKUP_ENC[备份加密<br/>AES-256]
    end
    
    subgraph "存储加密"
        FILE_ENC[文件存储<br/>服务端加密]
        STREAM_ENC[流媒体<br/>HLS加密]
    end
    
    subgraph "密钥管理"
        KMS[密钥管理服务<br/>HashiCorp Vault]
        KEY_ROTATION[密钥轮换<br/>自动化]
    end
    
    TLS --> API_ENC
    CERT --> TLS
    JWT_ENC --> KMS
    API_ENC --> KMS
    PWD_ENC --> KMS
    DB_ENC --> KMS
    BACKUP_ENC --> KMS
    FILE_ENC --> KMS
    STREAM_ENC --> KMS
    KMS --> KEY_ROTATION
```

#### 5.2.2 加密实现

```typescript
// 加密服务实现
@Service()
export class EncryptionService {
  private readonly algorithm = 'aes-256-gcm';
  private readonly keyLength = 32;
  private readonly ivLength = 16;
  private readonly tagLength = 16;

  constructor(
    private vaultService: VaultService,
    private configService: ConfigService
  ) {}

  // 对称加密
  async encrypt(plaintext: string, keyId: string): Promise<EncryptedData> {
    const key = await this.vaultService.getKey(keyId);
    const iv = crypto.randomBytes(this.ivLength);
    
    const cipher = crypto.createCipher(this.algorithm, key);
    cipher.setAAD(Buffer.from(keyId));
    
    let encrypted = cipher.update(plaintext, 'utf8', 'hex');
    encrypted += cipher.final('hex');
    
    const tag = cipher.getAuthTag();
    
    return {
      data: encrypted,
      iv: iv.toString('hex'),
      tag: tag.toString('hex'),
      keyId
    };
  }

  // 对称解密
  async decrypt(encryptedData: EncryptedData): Promise<string> {
    const key = await this.vaultService.getKey(encryptedData.keyId);
    const iv = Buffer.from(encryptedData.iv, 'hex');
    const tag = Buffer.from(encryptedData.tag, 'hex');
    
    const decipher = crypto.createDecipher(this.algorithm, key);
    decipher.setAAD(Buffer.from(encryptedData.keyId));
    decipher.setAuthTag(tag);
    
    let decrypted = decipher.update(encryptedData.data, 'hex', 'utf8');
    decrypted += decipher.final('utf8');
    
    return decrypted;
  }

  // 密码哈希
  async hashPassword(password: string): Promise<string> {
    const saltRounds = 12;
    return bcrypt.hash(password, saltRounds);
  }

  // 密码验证
  async verifyPassword(password: string, hash: string): Promise<boolean> {
    return bcrypt.compare(password, hash);
  }

  // JWT签名
  async signJWT(payload: any, keyId: string, expiresIn: string): Promise<string> {
    const privateKey = await this.vaultService.getPrivateKey(keyId);
    
    return jwt.sign(payload, privateKey, {
      algorithm: 'RS256',
      expiresIn,
      issuer: 'school-live-system',
      audience: 'school-live-users'
    });
  }

  // JWT验证
  async verifyJWT(token: string, keyId: string): Promise<any> {
    const publicKey = await this.vaultService.getPublicKey(keyId);
    
    return jwt.verify(token, publicKey, {
      algorithms: ['RS256'],
      issuer: 'school-live-system',
      audience: 'school-live-users'
    });
  }

  // 数据库字段加密
  async encryptField(value: string, fieldName: string): Promise<string> {
    const keyId = `db-field-${fieldName}`;
    const encrypted = await this.encrypt(value, keyId);
    return JSON.stringify(encrypted);
  }

  // 数据库字段解密
  async decryptField(encryptedValue: string): Promise<string> {
    const encryptedData: EncryptedData = JSON.parse(encryptedValue);
    return this.decrypt(encryptedData);
  }
}

// 加密数据接口
interface EncryptedData {
  data: string;
  iv: string;
  tag: string;
  keyId: string;
}

// Vault密钥管理服务
@Service()
export class VaultService {
  private vaultClient: any;

  constructor() {
    this.vaultClient = require('node-vault')({
      apiVersion: 'v1',
      endpoint: process.env.VAULT_ENDPOINT,
      token: process.env.VAULT_TOKEN
    });
  }

  async getKey(keyId: string): Promise<Buffer> {
    const result = await this.vaultClient.read(`secret/data/keys/${keyId}`);
    return Buffer.from(result.data.data.key, 'base64');
  }

  async getPrivateKey(keyId: string): Promise<string> {
    const result = await this.vaultClient.read(`secret/data/jwt/${keyId}`);
    return result.data.data.private_key;
  }

  async getPublicKey(keyId: string): Promise<string> {
    const result = await this.vaultClient.read(`secret/data/jwt/${keyId}`);
    return result.data.data.public_key;
  }

  async rotateKey(keyId: string): Promise<void> {
    const newKey = crypto.randomBytes(32);
    await this.vaultClient.write(`secret/data/keys/${keyId}`, {
      data: {
        key: newKey.toString('base64'),
        created_at: new Date().toISOString()
      }
    });
  }
}
```

### 5.3 防DDoS方案

#### 5.3.1 多层防护架构

```mermaid
graph TB
    subgraph "第一层：云端防护"
        CDN_PROTECT[CDN DDoS防护<br/>腾讯云/阿里云]
        WAF_CLOUD[云WAF<br/>应用层防护]
    end
    
    subgraph "第二层：网络防护"
        FIREWALL[硬件防火墙<br/>深度包检测]
        RATE_LIMIT[速率限制<br/>IP/用户维度]
    end
    
    subgraph "第三层：应用防护"
        API_LIMIT[API限流<br/>令牌桶算法]
        CAPTCHA[验证码<br/>人机验证]
        BLACKLIST[黑名单<br/>自动封禁]
    end
    
    subgraph "第四层：业务防护"
        BIZ_LIMIT[业务限流<br/>直播创建限制]
        RESOURCE_LIMIT[资源限制<br/>并发连接数]
    end
    
    Internet --> CDN_PROTECT
    CDN_PROTECT --> WAF_CLOUD
    WAF_CLOUD --> FIREWALL
    FIREWALL --> RATE_LIMIT
    RATE_LIMIT --> API_LIMIT
    API_LIMIT --> CAPTCHA
    CAPTCHA --> BLACKLIST
    BLACKLIST --> BIZ_LIMIT
    BIZ_LIMIT --> RESOURCE_LIMIT
```

#### 5.3.2 防护策略实现

```typescript
// DDoS防护服务
@Service()
export class DDoSProtection
# 学校直播系统架构设计

## 1. 系统分层架构

### 1.1 整体架构图

```mermaid
graph TB
    subgraph "客户端层 (Client Layer)"
        A1[Web前端<br/>React + TypeScript]
        A2[移动端App<br/>React Native]
        A3[小程序<br/>微信/支付宝]
    end
    
    subgraph "网关层 (Gateway Layer)"
        B1[API Gateway<br/>Kong/Nginx]
        B2[负载均衡器<br/>HAProxy]
        B3[CDN<br/>腾讯云CDN]
    end
    
    subgraph "应用服务层 (Application Layer)"
        C1[用户服务<br/>User Service]
        C2[直播服务<br/>Live Service]
        C3[认证服务<br/>Auth Service]
        C4[通知服务<br/>Notification Service]
        C5[文件服务<br/>File Service]
    end
    
    subgraph "流媒体层 (Media Layer)"
        D1[推流服务<br/>SRS Server]
        D2[转码服务<br/>FFmpeg Cluster]
        D3[录制服务<br/>Recording Service]
    end
    
    subgraph "数据层 (Data Layer)"
        E1[MongoDB<br/>主数据库]
        E2[Redis<br/>缓存/会话]
        E3[RabbitMQ<br/>消息队列]
        E4[MinIO<br/>对象存储]
    end
    
    subgraph "基础设施层 (Infrastructure Layer)"
        F1[Kubernetes<br/>容器编排]
        F2[Prometheus<br/>监控告警]
        F3[ELK Stack<br/>日志分析]
        F4[Consul<br/>服务发现]
    end
    
    A1 --> B1
    A2 --> B1
    A3 --> B1
    B1 --> B2
    B2 --> C1
    B2 --> C2
    B2 --> C3
    B2 --> C4
    B2 --> C5
    C2 --> D1
    C2 --> D2
    C2 --> D3
    C1 --> E1
    C2 --> E1
    C3 --> E2
    C4 --> E3
    C5 --> E4
    
    F1 --> C1
    F1 --> C2
    F1 --> C3
    F1 --> C4
    F1 --> C5
    F2 --> F1
    F3 --> F1
    F4 --> F1
```

### 1.2 技术架构分层说明

#### 客户端层 (Client Layer)
- **Web前端**: 基于React 18 + TypeScript的SPA应用
- **移动端**: React Native跨平台应用
- **小程序**: 微信/支付宝小程序，轻量级观看体验

#### 网关层 (Gateway Layer)
- **API Gateway**: 统一API入口，处理路由、限流、认证
- **负载均衡**: 请求分发和故障转移
- **CDN**: 静态资源和视频流分发加速

#### 应用服务层 (Application Layer)
- **微服务架构**: 按业务域拆分的独立服务
- **服务间通信**: RESTful API + 消息队列
- **数据一致性**: 分布式事务和最终一致性

#### 流媒体层 (Media Layer)
- **推流接收**: RTMP/WebRTC协议支持
- **实时转码**: 多码率自适应转码
- **录制存储**: 自动录制和云存储

#### 数据层 (Data Layer)
- **主数据库**: MongoDB集群，存储业务数据
- **缓存层**: Redis集群，会话和热点数据缓存
- **消息队列**: RabbitMQ，异步任务处理
- **对象存储**: MinIO，文件和视频存储

#### 基础设施层 (Infrastructure Layer)
- **容器编排**: Kubernetes集群管理
- **监控告警**: Prometheus + Grafana
- **日志分析**: ELK Stack
- **服务发现**: Consul服务注册与发现

## 2. 详细技术组件说明

### 2.1 前端技术架构

#### 2.1.1 React + TypeScript 技术栈

```typescript
// 项目结构
src/
├── components/          # 通用组件
│   ├── LivePlayer/     # 直播播放器组件
│   ├── ChatRoom/       # 聊天室组件
│   └── UserAuth/       # 用户认证组件
├── pages/              # 页面组件
│   ├── LiveRoom/       # 直播间页面
│   ├── Dashboard/      # 管理面板
│   └── Profile/        # 用户中心
├── hooks/              # 自定义Hooks
├── services/           # API服务层
├── store/              # Redux状态管理
├── utils/              # 工具函数
└── types/              # TypeScript类型定义
```

#### 2.1.2 核心技术选型

| 技术 | 版本 | 用途 | 选择理由 |
|------|------|------|----------|
| React | 18.2.0 | 前端框架 | 生态成熟，性能优秀，支持并发特性 |
| TypeScript | 4.9.5 | 类型系统 | 提供类型安全，提升开发效率 |
| Redux Toolkit | 1.9.5 | 状态管理 | 简化Redux使用，内置最佳实践 |
| Ant Design | 5.6.2 | UI组件库 | 企业级组件，设计规范统一 |
| Video.js | 8.3.0 | 视频播放 | 支持多种格式，插件丰富 |
| Socket.io | 4.7.1 | 实时通信 | WebSocket封装，兼容性好 |

#### 2.1.3 直播播放器实现

```typescript
// LivePlayer组件核心实现
interface LivePlayerProps {
  streamUrl: string;
  autoplay?: boolean;
  controls?: boolean;
  onPlayerReady?: (player: any) => void;
}

const LivePlayer: React.FC<LivePlayerProps> = ({
  streamUrl,
  autoplay = true,
  controls = true,
  onPlayerReady
}) => {
  const videoRef = useRef<HTMLVideoElement>(null);
  const playerRef = useRef<any>(null);

  useEffect(() => {
    if (videoRef.current) {
      // 初始化Video.js播放器
      playerRef.current = videojs(videoRef.current, {
        autoplay,
        controls,
        responsive: true,
        fluid: true,
        sources: [{
          src: streamUrl,
          type: 'application/x-mpegURL' // HLS格式
        }],
        plugins: {
          // WebRTC插件配置
          webrtc: {
            servers: ['wss://live.example.com/webrtc']
          }
        }
      });

      onPlayerReady?.(playerRef.current);
    }

    return () => {
      if (playerRef.current) {
        playerRef.current.dispose();
      }
    };
  }, [streamUrl]);

  return (
    <div className="live-player-container">
      <video
        ref={videoRef}
        className="video-js vjs-default-skin"
        data-setup="{}"
      />
    </div>
  );
};
```

### 2.2 后端技术架构

#### 2.2.1 Node.js + Express 模块化设计

```
backend/
├── src/
│   ├── controllers/        # 控制器层
│   │   ├── auth.controller.ts
│   │   ├── live.controller.ts
│   │   └── user.controller.ts
│   ├── services/          # 业务逻辑层
│   │   ├── auth.service.ts
│   │   ├── live.service.ts
│   │   └── streaming.service.ts
│   ├── models/            # 数据模型层
│   │   ├── User.model.ts
│   │   ├── LiveRoom.model.ts
│   │   └── StreamSession.model.ts
│   ├── middleware/        # 中间件
│   │   ├── auth.middleware.ts
│   │   ├── validation.middleware.ts
│   │   └── rateLimit.middleware.ts
│   ├── routes/            # 路由定义
│   │   ├── auth.routes.ts
│   │   ├── live.routes.ts
│   │   └── api.routes.ts
│   ├── utils/             # 工具函数
│   │   ├── jwt.util.ts
│   │   ├── encryption.util.ts
│   │   └── streaming.util.ts
│   ├── config/            # 配置文件
│   │   ├── database.config.ts
│   │   ├── redis.config.ts
│   │   └── streaming.config.ts
│   └── app.ts             # 应用入口
├── tests/                 # 测试文件
├── docker/                # Docker配置
└── package.json
```

#### 2.2.2 核心服务模块

```typescript
// 直播服务核心实现
@Service()
export class LiveService {
  constructor(
    private liveRoomRepository: LiveRoomRepository,
    private streamingService: StreamingService,
    private notificationService: NotificationService
  ) {}

  async createLiveRoom(userId: string, roomData: CreateLiveRoomDto): Promise<LiveRoom> {
    // 1. 创建直播间记录
    const liveRoom = await this.liveRoomRepository.create({
      ...roomData,
      hostId: userId,
      status: LiveRoomStatus.PREPARING,
      createdAt: new Date()
    });

    // 2. 生成推流地址
    const streamKey = this.generateStreamKey(liveRoom.id);
    const pushUrl = `rtmp://live.example.com/live/${streamKey}`;
    const playUrl = `https://live.example.com/hls/${streamKey}.m3u8`;

    // 3. 更新直播间流媒体信息
    await this.liveRoomRepository.update(liveRoom.id, {
      streamKey,
      pushUrl,
      playUrl
    });

    // 4. 初始化流媒体服务
    await this.streamingService.initializeStream(streamKey);

    // 5. 发送通知
    await this.notificationService.notifyRoomCreated(liveRoom);

    return liveRoom;
  }

  async startLive(roomId: string, userId: string): Promise<void> {
    const room = await this.liveRoomRepository.findById(roomId);
    
    if (!room || room.hostId !== userId) {
      throw new UnauthorizedException('无权限操作此直播间');
    }

    // 1. 检查推流状态
    const isStreamActive = await this.streamingService.checkStreamStatus(room.streamKey);
    if (!isStreamActive) {
      throw new BadRequestException('推流未开始，无法开始直播');
    }

    // 2. 更新直播间状态
    await this.liveRoomRepository.update(roomId, {
      status: LiveRoomStatus.LIVE,
      startTime: new Date()
    });

    // 3. 启动录制
    await this.streamingService.startRecording(room.streamKey);

    // 4. 发送开播通知
    await this.notificationService.notifyLiveStarted(room);
  }

  private generateStreamKey(roomId: string): string {
    const timestamp = Date.now();
    const random = Math.random().toString(36).substring(2);
    return `${roomId}_${timestamp}_${random}`;
  }
}
```

### 2.3 数据库设计

#### 2.3.1 MongoDB 数据模型关系图

```mermaid
erDiagram
    User ||--o{ LiveRoom : hosts
    User ||--o{ ViewRecord : watches
    User ||--o{ ChatMessage : sends
    LiveRoom ||--o{ ViewRecord : has
    LiveRoom ||--o{ ChatMessage : contains
    LiveRoom ||--o{ StreamSession : generates
    LiveRoom ||--o{ Recording : produces
    
    User {
        ObjectId _id PK
        string username
        string email
        string password_hash
        string avatar_url
        enum role
        datetime created_at
        datetime updated_at
        boolean is_active
    }
    
    LiveRoom {
        ObjectId _id PK
        ObjectId host_id FK
        string title
        string description
        string cover_image
        enum status
        string stream_key
        string push_url
        string play_url
        datetime start_time
        datetime end_time
        int viewer_count
        datetime created_at
        datetime updated_at
    }
    
    ViewRecord {
        ObjectId _id PK
        ObjectId user_id FK
        ObjectId room_id FK
        datetime join_time
        datetime leave_time
        int duration
        string ip_address
        string user_agent
    }
    
    ChatMessage {
        ObjectId _id PK
        ObjectId user_id FK
        ObjectId room_id FK
        string content
        enum message_type
        datetime created_at
        boolean is_deleted
    }
    
    StreamSession {
        ObjectId _id PK
        ObjectId room_id FK
        string session_id
        enum protocol
        string client_ip
        datetime start_time
        datetime end_time
        long bytes_sent
        long bytes_received
    }
    
    Recording {
        ObjectId _id PK
        ObjectId room_id FK
        string file_path
        string file_url
        long file_size
        int duration
        enum status
        datetime created_at
        datetime processed_at
    }
```

#### 2.3.2 数据模型定义

```typescript
// User模型
export interface User {
  _id: ObjectId;
  username: string;
  email: string;
  passwordHash: string;
  avatarUrl?: string;
  role: UserRole;
  profile: {
    realName?: string;
    phone?: string;
    department?: string;
    studentId?: string;
  };
  permissions: string[];
  isActive: boolean;
  lastLoginAt?: Date;
  createdAt: Date;
  updatedAt: Date;
}

// LiveRoom模型
export interface LiveRoom {
  _id: ObjectId;
  hostId: ObjectId;
  title: string;
  description?: string;
  coverImage?: string;
  category: string;
  tags: string[];
  status: LiveRoomStatus;
  streamConfig: {
    streamKey: string;
    pushUrl: string;
    playUrl: string;
    protocol: StreamProtocol;
    quality: StreamQuality[];
  };
  statistics: {
    viewerCount: number;
    peakViewers: number;
    totalViews: number;
    duration: number;
  };
  settings: {
    isPublic: boolean;
    allowChat: boolean;
    allowRecord: boolean;
    maxViewers?: number;
  };
  schedule?: {
    startTime: Date;
    endTime: Date;
    isRecurring: boolean;
    recurringPattern?: string;
  };
  createdAt: Date;
  updatedAt: Date;
}

// 枚举定义
export enum UserRole {
  STUDENT = 'student',
  TEACHER = 'teacher',
  ADMIN = 'admin',
  SUPER_ADMIN = 'super_admin'
}

export enum LiveRoomStatus {
  PREPARING = 'preparing',
  SCHEDULED = 'scheduled',
  LIVE = 'live',
  ENDED = 'ended',
  CANCELLED = 'cancelled'
}

export enum StreamProtocol {
  RTMP = 'rtmp',
  WEBRTC = 'webrtc',
  HLS = 'hls',
  DASH = 'dash'
}
```

### 2.4 流媒体技术实现

#### 2.4.1 直播推流/拉流架构

```mermaid
graph LR
    subgraph "推流端 (Publisher)"
        A1[OBS Studio]
        A2[移动端推流]
        A3[Web推流]
    end
    
    subgraph "流媒体服务器"
        B1[SRS Server<br/>RTMP接收]
        B2[FFmpeg<br/>转码集群]
        B3[HLS切片<br/>生成器]
        B4[WebRTC<br/>信令服务器]
    end
    
    subgraph "CDN分发"
        C1[腾讯云CDN]
        C2[七牛云CDN]
        C3[边缘节点]
    end
    
    subgraph "播放端 (Player)"
        D1[Web播放器]
        D2[移动端播放器]
        D3[小程序播放器]
    end
    
    A1 -->|RTMP推流| B1
    A2 -->|RTMP推流| B1
    A3 -->|WebRTC推流| B4
    
    B1 --> B2
    B2 --> B3
    B3 -->|HLS流| C1
    B4 -->|WebRTC流| D1
    
    C1 --> C3
    C2 --> C3
    C3 --> D1
    C3 --> D2
    C3 --> D3
```

#### 2.4.2 SRS服务器配置

```nginx
# SRS配置文件 srs.conf
listen              1935;
max_connections     10000;
srs_log_tank        file;
srs_log_file        ./objs/srs.log;

http_api {
    enabled         on;
    listen          1985;
    crossdomain     on;
}

http_server {
    enabled         on;
    listen          8080;
    dir             ./objs/nginx/html;
}

rtc_server {
    enabled on;
    listen 8000;
    candidate $CANDIDATE;
}

vhost __defaultVhost__ {
    # RTMP转HLS
    hls {
        enabled         on;
        hls_path        ./objs/nginx/html;
        hls_fragment    2;
        hls_window      60;
        hls_on_error    ignore;
    }
    
    # WebRTC配置
    rtc {
        enabled     on;
        bframe      discard;
    }
    
    # 录制配置
    dvr {
        enabled      on;
        dvr_path     ./objs/nginx/html/[app]/[stream].[timestamp].flv;
        dvr_plan     session;
    }
    
    # 转码配置
    transcode {
        enabled     on;
        ffmpeg      ./objs/ffmpeg/bin/ffmpeg;
        engine ff {
            enabled         on;
            vfilter {
                v               quiet;
                vf              scale=1280:720;
            }
            vcodec          libx264;
            vbitrate        2000;
            vfps            25;
            vwidth          1280;
            vheight         720;
            vthreads        4;
            vprofile        main;
            vpreset         medium;
            acodec          aac;
            abitrate        128;
            asample_rate    44100;
            achannels       2;
            output          rtmp://127.0.0.1:[port]/[app]?vhost=[vhost]/[stream]_720p;
        }
    }
    
    # 推流认证
    refer {
        enabled         on;
        all             off;
        publish         rtmp://live.example.com;
        play            http://live.example.com;
    }
}
```

#### 2.4.3 FFmpeg转码服务

```typescript
// 转码服务实现
@Service()
export class TranscodingService {
  private ffmpegPool: FFmpegPool;

  constructor() {
    this.ffmpegPool = new FFmpegPool({
      maxWorkers: 4,
      timeout: 30000
    });
  }

  async transcodeStream(inputUrl: string, outputConfigs: TranscodeConfig[]): Promise<string[]> {
    const outputUrls: string[] = [];

    for (const config of outputConfigs) {
      const outputUrl = await this.createTranscodeTask(inputUrl, config);
      outputUrls.push(outputUrl);
    }

    return outputUrls;
  }

  private async createTranscodeTask(inputUrl: string, config: TranscodeConfig): Promise<string> {
    const outputUrl = `rtmp://127.0.0.1:1935/live/${config.streamKey}`;
    
    const ffmpegArgs = [
      '-i', inputUrl,
      '-c:v', 'libx264',
      '-preset', 'veryfast',
      '-tune', 'zerolatency',
      '-profile:v', 'baseline',
      '-level', '3.0',
      '-s', `${config.width}x${config.height}`,
      '-b:v', `${config.videoBitrate}k`,
      '-maxrate', `${config.videoBitrate * 1.2}k`,
      '-bufsize', `${config.videoBitrate * 2}k`,
      '-r', config.fps.toString(),
      '-g', (config.fps * 2).toString(),
      '-c:a', 'aac',
      '-b:a', `${config.audioBitrate}k`,
      '-ar', '44100',
      '-ac', '2',
      '-f', 'flv',
      outputUrl
    ];

    await this.ffmpegPool.execute(ffmpegArgs);
    return outputUrl;
  }
}

// 转码配置接口
interface TranscodeConfig {
  streamKey: string;
  width: number;
  height: number;
  videoBitrate: number; // kbps
  audioBitrate: number; // kbps
  fps: number;
  quality: 'low' | 'medium' | 'high' | 'ultra';
}

// 预设转码配置
export const TRANSCODE_PRESETS: Record<string, TranscodeConfig> = {
  '360p': {
    streamKey: '',
    width: 640,
    height: 360,
    videoBitrate: 800,
    audioBitrate: 96,
    fps: 25,
    quality: 'low'
  },
  '720p': {
    streamKey: '',
    width: 1280,
    height: 720,
    videoBitrate: 2000,
    audioBitrate: 128,
    fps: 30,
    quality: 'medium'
  },
  '1080p': {
    streamKey: '',
    width: 1920,
    height: 1080,
    videoBitrate: 4000,
    audioBitrate: 192,
    fps: 30,
    quality: 'high'
  }
};
```

## 3. 关键业务流程时序图

### 3.1 用户认证流程

```mermaid
sequenceDiagram
    participant C as 客户端
    participant G as API Gateway
    participant A as 认证服务
    participant R as Redis
    participant D as MongoDB
    participant T as 腾讯会议API

    Note over C,T: 用户登录认证流程
    
    C->>G: 1. 登录请求 (username, password)
    G->>A: 2. 转发登录请求
    A->>D: 3. 查询用户信息
    D-->>A: 4. 返回用户数据
    
    alt 用户存在且密码正确
        A->>A: 5. 验证密码
        A->>A: 6. 生成JWT Token
        A->>R: 7. 存储会话信息
        A->>T: 8. 获取腾讯会议Token
        T-->>A: 9. 返回会议Token
        A-->>G: 10. 返回认证成功
        G-->>C: 11. 返回Token和用户信息
    else 认证失败
        A-->>G: 10. 返回认证失败
        G-->>C: 11. 返回错误信息
    end
    
    Note over C,T: Token刷新流程
    
    C->>G: 12. 刷新Token请求
    G->>A: 13. 验证Refresh Token
    A->>R: 14. 检查Token状态
    R-->>A: 15. 返回Token信息
    A->>A: 16. 生成新的Access Token
    A->>R: 17. 更新会话信息
    A-->>G: 18. 返回新Token
    G-->>C: 19. 返回新Token
```

### 3.2 直播创建与管理流程

```mermaid
sequenceDiagram
    participant T as 教师端
    participant G as API Gateway
    participant L as 直播服务
    participant S as 流媒体服务
    participant D as MongoDB
    participant N as 通知服务
    participant CDN as CDN服务

    Note over T,CDN: 创建直播间流程
    
    T->>G: 1. 创建直播间请求
    G->>L: 2. 转发创建请求
    L->>D: 3. 创建直播间记录
    D-->>L: 4. 返回直播间ID
    L->>S: 5. 生成推流地址
    S-->>L: 6. 返回推流配置
    L->>CDN: 7. 配置CDN分发
    CDN-->>L: 8. 返回播放地址
    L->>D: 9. 更新直播间配置
    L->>N: 10. 发送创建通知
    L-->>G: 11. 返回直播间信息
    G-->>T: 12. 返回创建结果
    
    Note over T,CDN: 开始直播流程
    
    T->>T: 13. 开始推流 (OBS/移动端)
    S->>S: 14. 检测到推流
    S->>L: 15. 推流状态回调
    L->>D: 16. 更新直播状态
    L->>S: 17. 启动转码任务
    S->>CDN: 18. 推送多码率流
    L->>N: 19. 发送开播通知
    N->>N: 20. 推送给订阅用户
    
    Note over T,CDN: 直播监控流程
    
    loop 直播过程中
        S->>L: 21. 推流状态监控
        L->>D: 22. 更新观看统计
        L->>