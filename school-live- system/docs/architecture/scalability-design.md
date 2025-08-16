# 扩展性设计文档

## 6. 扩展性设计

### 6.1 微服务改造预留接口

#### 6.1.1 微服务拆分策略

```mermaid
graph TB
    subgraph "当前单体架构"
        MONOLITH[School Live System<br/>单体应用]
    end
    
    subgraph "目标微服务架构"
        subgraph "用户域"
            USER_SVC[用户服务<br/>User Service]
            AUTH_SVC[认证服务<br/>Auth Service]
        end
        
        subgraph "直播域"
            LIVE_SVC[直播服务<br/>Live Service]
            STREAM_SVC[流媒体服务<br/>Streaming Service]
            RECORD_SVC[录制服务<br/>Recording Service]
        end
        
        subgraph "内容域"
            CONTENT_SVC[内容服务<br/>Content Service]
            COMMENT_SVC[评论服务<br/>Comment Service]
        end
        
        subgraph "通知域"
            NOTIFY_SVC[通知服务<br/>Notification Service]
            MESSAGE_SVC[消息服务<br/>Message Service]
        end
        
        subgraph "基础设施"
            API_GATEWAY[API网关<br/>Kong/Zuul]
            SERVICE_MESH[服务网格<br/>Istio]
            CONFIG_CENTER[配置中心<br/>Consul]
            SERVICE_REGISTRY[服务注册<br/>Eureka]
        end
    end
    
    MONOLITH -.->|拆分| USER_SVC
    MONOLITH -.->|拆分| AUTH_SVC
    MONOLITH -.->|拆分| LIVE_SVC
    MONOLITH -.->|拆分| STREAM_SVC
    MONOLITH -.->|拆分| RECORD_SVC
    MONOLITH -.->|拆分| CONTENT_SVC
    MONOLITH -.->|拆分| COMMENT_SVC
    MONOLITH -.->|拆分| NOTIFY_SVC
    MONOLITH -.->|拆分| MESSAGE_SVC
    
    API_GATEWAY --> USER_SVC
    API_GATEWAY --> AUTH_SVC
    API_GATEWAY --> LIVE_SVC
    API_GATEWAY --> CONTENT_SVC
    
    SERVICE_MESH --> USER_SVC
    SERVICE_MESH --> LIVE_SVC
    SERVICE_MESH --> CONTENT_SVC
    
    CONFIG_CENTER --> USER_SVC
    CONFIG_CENTER --> LIVE_SVC
    CONFIG_CENTER --> CONTENT_SVC
    
    SERVICE_REGISTRY --> USER_SVC
    SERVICE_REGISTRY --> LIVE_SVC
    SERVICE_REGISTRY --> CONTENT_SVC
```

#### 6.1.2 服务接口标准化

```typescript
// 微服务基础接口定义
export interface MicroserviceBase {
  serviceName: string;
  version: string;
  health(): Promise<HealthStatus>;
  metrics(): Promise<ServiceMetrics>;
}

// 服务健康状态
export interface HealthStatus {
  status: 'UP' | 'DOWN' | 'DEGRADED';
  timestamp: Date;
  details: {
    database?: 'UP' | 'DOWN';
    cache?: 'UP' | 'DOWN';
    dependencies?: Record<string, 'UP' | 'DOWN'>;
  };
}

// 服务指标
export interface ServiceMetrics {
  requestCount: number;
  errorCount: number;
  averageResponseTime: number;
  memoryUsage: number;
  cpuUsage: number;
}

// 用户服务接口
export interface IUserService extends MicroserviceBase {
  // 用户管理
  createUser(userData: CreateUserDto): Promise<User>;
  getUserById(userId: string): Promise<User | null>;
  updateUser(userId: string, updateData: UpdateUserDto): Promise<User>;
  deleteUser(userId: string): Promise<void>;
  
  // 用户查询
  findUsersByRole(role: UserRole): Promise<User[]>;
  searchUsers(query: UserSearchQuery): Promise<PaginatedResult<User>>;
  
  // 用户认证相关
  validateUser(credentials: UserCredentials): Promise<User | null>;
  updatePassword(userId: string, newPassword: string): Promise<void>;
}

// 直播服务接口
export interface ILiveService extends MicroserviceBase {
  // 直播间管理
  createLiveRoom(hostId: string, roomData: CreateLiveRoomDto): Promise<LiveRoom>;
  getLiveRoom(roomId: string): Promise<LiveRoom | null>;
  updateLiveRoom(roomId: string, updateData: UpdateLiveRoomDto): Promise<LiveRoom>;
  deleteLiveRoom(roomId: string): Promise<void>;
  
  // 直播控制
  startLive(roomId: string): Promise<void>;
  stopLive(roomId: string): Promise<void>;
  
  // 观众管理
  joinRoom(roomId: string, userId: string): Promise<void>;
  leaveRoom(roomId: string, userId: string): Promise<void>;
  getRoomViewers(roomId: string): Promise<User[]>;
  
  // 直播统计
  getRoomStatistics(roomId: string): Promise<LiveRoomStatistics>;
  getHostStatistics(hostId: string): Promise<HostStatistics>;
}

// 流媒体服务接口
export interface IStreamingService extends MicroserviceBase {
  // 推流管理
  generateStreamKey(roomId: string): Promise<string>;
  validateStreamKey(streamKey: string): Promise<boolean>;
  
  // 流状态管理
  getStreamStatus(streamKey: string): Promise<StreamStatus>;
  startStream(streamKey: string, config: StreamConfig): Promise<void>;
  stopStream(streamKey: string): Promise<void>;
  
  // 转码服务
  startTranscoding(streamKey: string, profiles: TranscodeProfile[]): Promise<void>;
  stopTranscoding(streamKey: string): Promise<void>;
  
  // 录制服务
  startRecording(streamKey: string, config: RecordingConfig): Promise<string>;
  stopRecording(recordingId: string): Promise<RecordingResult>;
}

// 服务间通信接口
export interface ServiceCommunication {
  // 同步调用
  call<T>(serviceName: string, method: string, params: any): Promise<T>;
  
  // 异步消息
  publish(topic: string, message: any): Promise<void>;
  subscribe(topic: string, handler: (message: any) => void): Promise<void>;
  
  // 事件发布
  emitEvent(eventType: string, eventData: any): Promise<void>;
  onEvent(eventType: string, handler: (eventData: any) => void): Promise<void>;
}

// 微服务实现基类
export abstract class BaseMicroservice implements MicroserviceBase {
  abstract serviceName: string;
  abstract version: string;

  protected dependencies: Map<string, any> = new Map();
  protected eventBus: EventEmitter = new EventEmitter();

  async health(): Promise<HealthStatus> {
    const status: HealthStatus = {
      status: 'UP',
      timestamp: new Date(),
      details: {}
    };

    try {
      // 检查数据库连接
      if (this.dependencies.has('database')) {
        const db = this.dependencies.get('database');
        await db.ping();
        status.details.database = 'UP';
      }

      // 检查缓存连接
      if (this.dependencies.has('cache')) {
        const cache = this.dependencies.get('cache');
        await cache.ping();
        status.details.cache = 'UP';
      }

      // 检查依赖服务
      status.details.dependencies = {};
      for (const [name, service] of this.dependencies) {
        if (name.endsWith('Service')) {
          try {
            await service.health();
            status.details.dependencies[name] = 'UP';
          } catch (error) {
            status.details.dependencies[name] = 'DOWN';
            status.status = 'DEGRADED';
          }
        }
      }

    } catch (error) {
      status.status = 'DOWN';
    }

    return status;
  }

  async metrics(): Promise<ServiceMetrics> {
    // 实现服务指标收集
    return {
      requestCount: this.getRequestCount(),
      errorCount: this.getErrorCount(),
      averageResponseTime: this.getAverageResponseTime(),
      memoryUsage: process.memoryUsage().heapUsed,
      cpuUsage: process.cpuUsage().user
    };
  }

  protected abstract getRequestCount(): number;
  protected abstract getErrorCount(): number;
  protected abstract getAverageResponseTime(): number;
}
```

#### 6.1.3 数据一致性策略

```typescript
// 分布式事务管理器
@Service()
export class DistributedTransactionManager {
  private sagaOrchestrator: SagaOrchestrator;
  private eventStore: EventStore;

  constructor() {
    this.sagaOrchestrator = new SagaOrchestrator();
    this.eventStore = new EventStore();
  }

  // Saga模式事务处理
  async executeSaga(sagaDefinition: SagaDefinition): Promise<SagaResult> {
    const sagaId = this.generateSagaId();
    const saga = new Saga(sagaId, sagaDefinition);

    try {
      // 执行Saga步骤
      for (const step of sagaDefinition.steps) {
        const result = await this.executeStep(step, saga);
        
        if (!result.success) {
          // 执行补偿操作
          await this.executeCompensation(saga);
          throw new Error(`Saga步骤失败: ${result.error}`);
        }
        
        saga.addCompletedStep(step, result);
      }

      // 记录成功事件
      await this.eventStore.append(sagaId, {
        type: 'SagaCompleted',
        timestamp: new Date(),
        data: saga.getResult()
      });

      return { success: true, sagaId, result: saga.getResult() };

    } catch (error) {
      // 记录失败事件
      await this.eventStore.append(sagaId, {
        type: 'SagaFailed',
        timestamp: new Date(),
        error: error.message
      });

      return { success: false, sagaId, error: error.message };
    }
  }

  // 执行单个步骤
  private async executeStep(step: SagaStep, saga: Saga): Promise<StepResult> {
    const serviceName = step.serviceName;
    const method = step.method;
    const params = step.params;

    try {
      const service = await this.getService(serviceName);
      const result = await service[method](params);
      
      return { success: true, data: result };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 执行补偿操作
  private async executeCompensation(saga: Saga): Promise<void> {
    const completedSteps = saga.getCompletedSteps().reverse();
    
    for (const stepResult of completedSteps) {
      const compensationStep = stepResult.step.compensation;
      if (compensationStep) {
        try {
          await this.executeStep(compensationStep, saga);
        } catch (error) {
          console.error(`补偿操作失败: ${error.message}`);
        }
      }
    }
  }
}

// 事件溯源实现
@Service()
export class EventSourcingService {
  private eventStore: EventStore;
  private snapshotStore: SnapshotStore;

  constructor() {
    this.eventStore = new EventStore();
    this.snapshotStore = new SnapshotStore();
  }

  // 保存事件
  async saveEvent(aggregateId: string, event: DomainEvent): Promise<void> {
    await this.eventStore.append(aggregateId, event);
    
    // 发布事件到消息总线
    await this.publishEvent(event);
  }

  // 重建聚合根
  async rebuildAggregate<T>(
    aggregateId: string, 
    AggregateClass: new () => T
  ): Promise<T> {
    // 尝试从快照恢复
    const snapshot = await this.snapshotStore.getLatest(aggregateId);
    let aggregate = new AggregateClass();
    let fromVersion = 0;

    if (snapshot) {
      aggregate = this.deserializeSnapshot(snapshot, AggregateClass);
      fromVersion = snapshot.version;
    }

    // 应用快照之后的事件
    const events = await this.eventStore.getEvents(aggregateId, fromVersion);
    for (const event of events) {
      aggregate = this.applyEvent(aggregate, event);
    }

    return aggregate;
  }

  // 创建快照
  async createSnapshot<T>(aggregateId: string, aggregate: T): Promise<void> {
    const snapshot: Snapshot = {
      aggregateId,
      version: this.getAggregateVersion(aggregate),
      data: this.serializeAggregate(aggregate),
      timestamp: new Date()
    };

    await this.snapshotStore.save(snapshot);
  }
}
```

### 6.2 负载均衡方案

#### 6.2.1 多层负载均衡架构

```mermaid
graph TB
    subgraph "DNS负载均衡"
        DNS[DNS轮询<br/>多IP解析]
    end
    
    subgraph "L4负载均衡"
        LVS[LVS/HAProxy<br/>四层负载均衡]
        KEEPALIVED[Keepalived<br/>高可用]
    end
    
    subgraph "L7负载均衡"
        NGINX1[Nginx 1<br/>七层负载均衡]
        NGINX2[Nginx 2<br/>七层负载均衡]
    end
    
    subgraph "应用负载均衡"
        subgraph "Web服务集群"
            WEB1[Web Server 1]
            WEB2[Web Server 2]
            WEB3[Web Server 3]
        end
        
        subgraph "API服务集群"
            API1[API Server 1]
            API2[API Server 2]
            API3[API Server 3]
        end
        
        subgraph "流媒体服务集群"
            STREAM1[Stream Server 1]
            STREAM2[Stream Server 2]
            STREAM3[Stream Server 3]
        end
    end
    
    subgraph "数据库负载均衡"
        DB_PROXY[数据库代理<br/>ProxySQL]
        DB_MASTER[主数据库]
        DB_SLAVE1[从数据库1]
        DB_SLAVE2[从数据库2]
    end
    
    DNS --> LVS
    LVS --> KEEPALIVED
    KEEPALIVED --> NGINX1
    KEEPALIVED --> NGINX2
    
    NGINX1 --> WEB1
    NGINX1 --> WEB2
    NGINX1 --> WEB3
    NGINX1 --> API1
    NGINX1 --> API2
    NGINX1 --> API3
    
    NGINX2 --> STREAM1
    NGINX2 --> STREAM2
    NGINX2 --> STREAM3
    
    API1 --> DB_PROXY
    API2 --> DB_PROXY
    API3 --> DB_PROXY
    
    DB_PROXY --> DB_MASTER
    DB_PROXY --> DB_SLAVE1
    DB_PROXY --> DB_SLAVE2
```

#### 6.2.2 智能负载均衡算法

```typescript
// 负载均衡器实现
@Service()
export class LoadBalancer {
  private servers: Map<string, ServerPool> = new Map();
  private algorithms: Map<string, LoadBalanceAlgorithm> = new Map();
  private healthChecker: HealthChecker;

  constructor() {
    this.initializeAlgorithms();
    this.healthChecker = new HealthChecker();
    this.startHealthChecking();
  }

  private initializeAlgorithms(): void {
    this.algorithms.set('round_robin', new RoundRobinAlgorithm());
    this.algorithms.set('weighted_round_robin', new WeightedRoundRobinAlgorithm());
    this.algorithms.set('least_connections', new LeastConnectionsAlgorithm());
    this.algorithms.set('ip_hash', new IPHashAlgorithm());
    this.algorithms.set('consistent_hash', new ConsistentHashAlgorithm());
    this.algorithms.set('adaptive', new AdaptiveAlgorithm());
  }

  // 选择服务器
  async selectServer(
    poolName: string, 
    request: LoadBalanceRequest
  ): Promise<Server | null> {
    const pool = this.servers.get(poolName);
    if (!pool || pool.getHealthyServers().length === 0) {
      return null;
    }

    const algorithm = this.algorithms.get(pool.algorithm);
    if (!algorithm) {
      throw new Error(`未知的负载均衡算法: ${pool.algorithm}`);
    }

    return algorithm.selectServer(pool, request);
  }

  // 添加服务器
  addServer(poolName: string, server: Server): void {
    if (!this.servers.has(poolName)) {
      this.servers.set(poolName, new ServerPool(poolName));
    }
    
    const pool = this.servers.get(poolName)!;
    pool.addServer(server);
    
    // 开始健康检查
    this.healthChecker.addServer(server);
  }

  // 移除服务器
  removeServer(poolName: string, serverId: string): void {
    const pool = this.servers.get(poolName);
    if (pool) {
      const server = pool.removeServer(serverId);
      if (server) {
        this.healthChecker.removeServer(server);
      }
    }
  }

  // 启动健康检查
  private startHealthChecking(): void {
    setInterval(async () => {
      for (const [poolName, pool] of this.servers) {
        await this.checkPoolHealth(pool);
      }
    }, 10000); // 每10秒检查一次
  }

  private async checkPoolHealth(pool: ServerPool): Promise<void> {
    const servers = pool.getAllServers();
    
    for (const server of servers) {
      const isHealthy = await this.healthChecker.checkHealth(server);
      server.setHealthy(isHealthy);
      
      if (!isHealthy && server.isHealthy()) {
        console.log(`服务器 ${server.id} 标记为不健康`);
      } else if (isHealthy && !server.isHealthy()) {
        console.log(`服务器 ${server.id} 恢复健康`);
      }
    }
  }
}

// 自适应负载均衡算法
class AdaptiveAlgorithm implements LoadBalanceAlgorithm {
  private serverMetrics: Map<string, ServerMetrics> = new Map();
  private lastUpdateTime: Map<string, number> = new Map();

  selectServer(pool: ServerPool, request: LoadBalanceRequest): Server | null {
    const healthyServers = pool.getHealthyServers();
    if (healthyServers.length === 0) {
      return null;
    }

    // 更新服务器指标
    this.updateServerMetrics(healthyServers);

    // 计算每个服务器的得分
    const serverScores = healthyServers.map(server => ({
      server,
      score: this.calculateServerScore(server)
    }));

    // 选择得分最高的服务器
    serverScores.sort((a, b) => b.score - a.score);
    return serverScores[0].server;
  }

  private calculateServerScore(server: Server): number {
    const metrics = this.serverMetrics.get(server.id);
    if (!metrics) {
      return 0;
    }

    // 综合考虑多个因素
    const cpuScore = (100 - metrics.cpuUsage) / 100;
    const memoryScore = (100 - metrics.memoryUsage) / 100;
    const connectionScore = Math.max(0, (server.maxConnections - metrics.activeConnections) / server.maxConnections);
    const responseTimeScore = Math.max(0, (1000 - metrics.averageResponseTime) / 1000);

    // 加权计算总分
    return (
      cpuScore * 0.3 +
      memoryScore * 0.2 +
      connectionScore * 0.3 +
      responseTimeScore * 0.2
    ) * server.weight;
  }

  private updateServerMetrics(servers: Server[]): void {
    const now = Date.now();
    
    for (const server of servers) {
      const lastUpdate = this.lastUpdateTime.get(server.id) || 0;
      
      // 每30秒更新一次指标
      if (now - lastUpdate > 30000) {
        this.fetchServerMetrics(server);
        this.lastUpdateTime.set(server.id, now);
      }
    }
  }

  private async fetchServerMetrics(server: Server): Promise<void> {
    try {
      const response = await fetch(`http://${server.host}:${server.port}/metrics`);
      const metrics = await response.json();
      
      this.serverMetrics.set(server.id, {
        cpuUsage: metrics.cpu_usage,
        memoryUsage: metrics.memory_usage,
        activeConnections: metrics.active_connections,
        averageResponseTime: metrics.average_response_time
      });
    } catch (error) {
      console.error(`获取服务器 ${server.id} 指标失败:`, error);
    }
  }
}

// 一致性哈希算法
class ConsistentHashAlgorithm implements LoadBalanceAlgorithm {
  private hashRing: Map<number, Server> = new Map();
  private virtualNodes: number = 150;

  selectServer(pool: ServerPool, request: LoadBalanceRequest): Server | null {
    const healthyServers = pool.getHealthyServers();
    if (healthyServers.length === 0) {
      return null;
    }

    // 重建哈希环
    this.rebuildHashRing(healthyServers);

    // 计算请求的哈希值
    const requestHash = this.hash(request.clientIP || request.sessionId || '');
    
    // 在哈希环上找到第一个大于等于请求哈希值的节点
    const sortedHashes = Array.from(this.hashRing.keys()).sort((a, b) => a - b);
    
    for (const hash of sortedHashes) {
      if (hash >= requestHash) {
        return this.hashRing.get(hash)!;
      }
    }

    // 如果没找到，返回第一个节点（环形结构）
    return this.hashRing.get(sortedHashes[0])!;
  }

  private rebuildHashRing(servers: Server[]): void {
    this.hashRing.clear();

    for (const server of servers) {
      // 为每个服务器创建多个虚拟节点
      for (let i = 0; i < this.virtualNodes; i++) {
        const virtualNodeKey = `${server.id}:${i}`;
        const hash = this.hash(virtualNodeKey);
        this.hashRing.set(hash, server);
      }
    }
  }

  private hash(input: string): number {
    let hash = 0;
    for (let i = 0; i < input.length; i++) {
      const char = input.charCodeAt(i);
      hash = ((hash << 5) - hash) + char;
      hash = hash & hash; // 转换为32位整数
    }
    return Math.abs(hash);
  }
}
```

### 6.3 横向扩展机制

#### 6.3.1 Kubernetes自动扩缩容

```yaml
# HPA (Horizontal Pod Autoscaler) 配置
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: school-live-backend-hpa
  namespace: school-live
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: school-live-backend
  minReplicas: 3
  maxReplicas: 20
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
  - type: Pods
    pods:
      metric:
        name: active_connections
      target:
        type: AverageValue
        averageValue: "100"
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300
      policies:
      - type: Percent
        value: 10
        periodSeconds: 60
    scaleUp:
      stabilizationWindowSeconds: 60
      policies:
      - type: Percent
        value: 50
        periodSeconds: 60
      - type: Pods
        value: 2
        periodSeconds: 60

---
# VPA (Vertical Pod Autoscaler) 配置
apiVersion: autoscaling.k8s.io/v1
kind: VerticalPodAutoscaler
metadata:
  name: school-live-backend-vpa
  namespace: school-live
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: school-live-backend
  updatePolicy:
    updateMode: "Auto"
  resourcePolicy:
    containerPolicies:
    - containerName: backend
      minAllowed:
        cpu: 100m
        memory: 128Mi
      maxAllowed:
        cpu: 2
        memory: 4Gi
      controlledResources: ["cpu", "memory"]

---
# 自定义指标配置
apiVersion: v1
kind: ConfigMap
metadata:
  name: custom-metrics-config
  namespace: school-live
data:
  config.yaml: |
    metrics:
      - name: active_connections
        query: sum(active_connections{service="school-live-backend"})
        interval: 30s
      - name: stream_count
        query: sum(active_streams{service="school-live-streaming"})
        interval: 30s
      - name: queue_length
        query: sum(rabbitmq_queue_messages{queue=~".*"})
        interval: 30s
```

#### 6.3.2 自动扩缩容控制器

```typescript
// 自动扩缩容控制器
@Service()
export class AutoScalingController {
  private k8sApi: k8s.AppsV1Api;
  private metricsApi: k8s.MetricsV1beta1Api;
  private scalingPolicies: Map<string, ScalingPolicy> = new Map();

  constructor() {
    const kc = new k8s.KubeConfig();
    kc.loadFromDefault();
    
    this.k8sApi = kc.makeApiClient(k8s.AppsV1Api);
    this.metricsApi = kc.makeApiClient(k8s.MetricsV1beta1Api);
    
    this.initializeScalingPolicies();
    this.startScalingLoop();
  }

  private initializeScalingPolicies(): void {
    // 后端服务扩缩容策略
    this.scalingPolicies.set('backend', {
      namespace: 'school-live',
      deployment: 'school-live-backend',
      minReplicas: 3,
      maxReplicas: 20,
      metrics: [
        {
          type: 'cpu',
          threshold: 70,
          weight: 0.4
        },
        {
          type: 'memory',
          threshold: 80,
          weight: 0.3
        },
        {
          type: 'custom',
          name: 'active_connections',
          threshold: 100,
          weight: 0.3
        }
      ],
      scaleUpCooldown: 60000,   // 1分钟
      scaleDownCooldown: 300000, // 5分钟
      scaleUpStep: 2,
      scaleDownStep: 1
    });

    // 流媒体服务扩缩容策略
    this.scalingPolicies.set('streaming', {
      namespace: 'school-live',
      deployment: 'school-live-streaming',
      minReplicas: 2,
      maxReplicas: 10,
      metrics: [
        {
          type: 'custom',
          name: 'active_streams',
          threshold: 50,
          weight: 0.6
        },
        {
          type: 'cpu',
          threshold: 80,
          weight: 0.4
        }
      ],
      scaleUpCooldown: 30000,    // 30秒
      scaleDownCooldown: 180000, // 3分钟
      scaleUpStep: 1,
      scaleDownStep: 1
    });
  }

  private startScalingLoop(): void {
    setInterval(async () => {
      for (const [serviceName, policy] of this.scalingPolicies) {
        await this.evaluateScaling(serviceName, policy);
      }
    }, 30000); // 每30秒评估一次
  }

  private async evaluateScaling(
    serviceName: string, 
    policy: ScalingPolicy
  ): Promise<void> {
    try {
      // 获取当前副本数
      const deployment = await this.k8sApi.readNamespacedDeployment(
        policy.deployment,
        policy.namespace
      );
      const currentReplicas = deployment.body.spec?.replicas || 0;

      // 获取指标数据
      const metricsData = await this.collectMetrics(policy);
      
      // 计算扩缩容决策
      const scalingDecision = this.calculateScalingDecision(
        currentReplicas,
        metricsData,
        policy
      );

      if (scalingDecision.action !== 'none') {
        await this.executeScaling(serviceName, policy, scalingDecision);
      }

    } catch (error) {
      console.error(`扩缩容评估失败 ${serviceName}:`, error);
    }
  }

  private async collectMetrics(policy: ScalingPolicy): Promise<MetricsData> {
    const metricsData: MetricsData = {};

    for (const metric of policy.metrics) {
      try {
        if (metric.type === 'cpu' || metric.type === 'memory') {
          const value = await this.getResourceMetric(policy, metric.type);
          metricsData[metric.type] = value;
        } else if (metric.type === 'custom') {
          const value = await this.getCustomMetric(metric.name!);
          metricsData[metric.name!] = value;
        }
      } catch (error) {
        console.error(`获取指标失败 ${metric.type}:`, error);
      }
    }

    return metricsData;
  }

  private calculateScalingDecision(
    currentReplicas: number,
    metricsData: MetricsData,
    policy: ScalingPolicy
  ): ScalingDecision {
    let totalScore = 0;
    let totalWeight = 0;

    // 计算加权得分
    for (const metric of policy.metrics) {
      const metricName = metric.type === 'custom' ? metric.name! : metric.type;
      const value = metricsData[metricName];
      
      if (value !== undefined) {
        const score = value / metric.threshold;
        totalScore += score * metric.weight;
        totalWeight += metric.weight;
      }
    }

    if (totalWeight === 0) {
      return { action: 'none', targetReplicas: currentReplicas };
    }

    const averageScore = totalScore / totalWeight;

    // 扩容决策
    if (averageScore > 1.0 && currentReplicas < policy.maxReplicas) {
      const targetReplicas = Math.min(
        policy.maxReplicas,
        currentReplicas + policy.scaleUpStep
      );
      return { action: 'scale_up', targetReplicas };
    }

    // 缩容决策
    if (averageScore < 0.5 && currentReplicas > policy.minReplicas) {
      const targetReplicas = Math.max(
        policy.minReplicas,
        currentReplicas - policy.scaleDownStep
      );
      return { action: 'scale_down', targetReplicas };
    }

    return { action: 'none', targetReplicas: currentReplicas };
  }

  private async executeScaling(
    serviceName: string,
    policy: ScalingPolicy,
    decision: ScalingDecision
  ): Promise<void> {
    // 检查冷却时间
    const lastScalingTime = this.getLastScalingTime(serviceName, decision.action);
    const cooldownPeriod = decision.action === 'scale_up' 
      ? policy.scaleUpCooldown 
      : policy.scaleDownCooldown;

    if (Date.now() - lastScalingTime < cooldownPeriod) {
      console.log(`${serviceName} 在冷却期内，跳过扩缩容`);
      return;
    }

    try {
      // 执行扩缩容
      await this.k8sApi.patchNamespacedDeploymentScale(
        policy.deployment,
        policy.namespace,
        {
          spec: {
            replicas: decision.targetReplicas
          }
        }
      );

      // 记录扩缩容时间
      this.setLastScalingTime(serviceName, decision.action, Date.now());

      console.log(
        `${serviceName} 扩缩容完成: ${decision.action} -> ${decision.targetReplicas} 副本`
      );

    } catch (error) {
      console.error(`执行扩缩容失败 ${serviceName}:`, error);
    }
  }
}

// 接口定义
interface ScalingPolicy {
  namespace: string;
  deployment: string;
  minReplicas: number;
  maxReplicas: number;
  metrics: MetricConfig[];
  scaleUpCooldown: number;
  scaleDownCooldown: number;
  scaleUpStep: number;
  scaleDownStep: number;
}

interface MetricConfig {
  type: 'cpu' | 'memory' | 'custom';
  name?: string;
  threshold: number;
  weight: number;
}

interface MetricsData {
  [key: string]: number;
}

interface ScalingDecision {
  action: 'scale_up' | 'scale_down' | 'none';
  targetReplicas: number;
}
```

## 7. 技术决策说明和备选方案对比

### 7.1 前端技术栈选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **React + TypeScript** ✅ | 生态成熟、类型安全、组件化 | 学习曲线陡峭 | 大型复杂应用 |
| Vue.js + TypeScript | 易学易用、渐进式 | 生态相对较小 | 中小型应用 |
| Angular + TypeScript | 企业级框架、完整解决方案 | 过于复杂、体积大 | 大型企业应用 |

**选择理由**: React生态最为成熟，TypeScript提供类型安全，适合大型团队协作开发。

### 7.2 后端技术栈选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **Node.js + Express** ✅ | 高并发、JavaScript统一、生态丰富 | 单线程限制 | I/O密集型应用 |
| Java + Spring Boot | 性能稳定、企业级 | 开发效率低 | 大型企业应用 |
| Go + Gin | 高性能、并发优秀 | 生态相对较小 | 高性能服务 |
| Python + FastAPI | 开发效率高、AI集成好 | 性能相对较低 | 快速原型开发 |

**选择理由**: Node.js在实时通信和高并发场景下表现优秀，与前端技术栈统一。

### 7.3 数据库选择

| 方案 | 优势 | 劣势 | 适用场景 |
# 扩展性设计文档

## 6. 扩展性设计

### 6.1 微服务改造预留接口

#### 6.1.1 微服务拆分策略

```mermaid
graph TB
    subgraph "当前单体架构"
        MONOLITH[School Live System<br/>单体应用]
    end
    
    subgraph "目标微服务架构"
        subgraph "用户域"
            USER_SVC[用户服务<br/>User Service]
            AUTH_SVC[认证服务<br/>Auth Service]
        end
        
        subgraph "直播域"
            LIVE_SVC[直播服务<br/>Live Service]
            STREAM_SVC[流媒体服务<br/>Streaming Service]
            RECORD_SVC[录制服务<br/>Recording Service]
        end
        
        subgraph "内容域"
            CONTENT_SVC[内容服务<br/>Content Service]
            COMMENT_SVC[评论服务<br/>Comment Service]
        end
        
        subgraph "通知域"
            NOTIFY_SVC[通知服务<br/>Notification Service]
            MESSAGE_SVC[消息服务<br/>Message Service]
        end
        
        subgraph "基础设施"
            API_GATEWAY[API网关<br/>Kong/Zuul]
            SERVICE_MESH[服务网格<br/>Istio]
            CONFIG_CENTER[配置中心<br/>Consul]
            SERVICE_REGISTRY[服务注册<br/>Eureka]
        end
    end
    
    MONOLITH -.->|拆分| USER_SVC
    MONOLITH -.->|拆分| AUTH_SVC
    MONOLITH -.->|拆分| LIVE_SVC
    MONOLITH -.->|拆分| STREAM_SVC
    MONOLITH -.->|拆分| RECORD_SVC
    MONOLITH -.->|拆分| CONTENT_SVC
    MONOLITH -.->|拆分| COMMENT_SVC
    MONOLITH -.->|拆分| NOTIFY_SVC
    MONOLITH -.->|拆分| MESSAGE_SVC
    
    API_GATEWAY --> USER_SVC
    API_GATEWAY --> AUTH_SVC
    API_GATEWAY --> LIVE_SVC
    API_GATEWAY --> CONTENT_SVC
    
    SERVICE_MESH --> USER_SVC
    SERVICE_MESH --> LIVE_SVC
    SERVICE_MESH --> CONTENT_SVC
    
    CONFIG_CENTER --> USER_SVC
    CONFIG_CENTER --> LIVE_SVC
    CONFIG_CENTER --> CONTENT_SVC
    
    SERVICE_REGISTRY --> USER_SVC
    SERVICE_REGISTRY --> LIVE_SVC
    SERVICE_REGISTRY --> CONTENT_SVC
```

#### 6.1.2 服务接口标准化

```typescript
// 微服务基础接口定义
export interface MicroserviceBase {
  serviceName: string;
  version: string;
  health(): Promise<HealthStatus>;
  metrics(): Promise<ServiceMetrics>;
}

// 服务健康状态
export interface HealthStatus {
  status: 'UP' | 'DOWN' | 'DEGRADED';
  timestamp: Date;
  details: {
    database?: 'UP' | 'DOWN';
    cache?: 'UP' | 'DOWN';
    dependencies?: Record<string, 'UP' | 'DOWN'>;
  };
}

// 服务指标
export interface ServiceMetrics {
  requestCount: number;
  errorCount: number;
  averageResponseTime: number;
  memoryUsage: number;
  cpuUsage: number;
}

// 用户服务接口
export interface IUserService extends MicroserviceBase {
  // 用户管理
  createUser(userData: CreateUserDto): Promise<User>;
  getUserById(userId: string): Promise<User | null>;
  updateUser(userId: string, updateData: UpdateUserDto): Promise<User>;
  deleteUser(userId: string): Promise<void>;
  
  // 用户查询
  findUsersByRole(role: UserRole): Promise<User[]>;
  searchUsers(query: UserSearchQuery): Promise<PaginatedResult<User>>;
  
  // 用户认证相关
  validateUser(credentials: UserCredentials): Promise<User | null>;
  updatePassword(userId: string, newPassword: string): Promise<void>;
}

// 直播服务接口
export interface ILiveService extends MicroserviceBase {
  // 直播间管理
  createLiveRoom(hostId: string, roomData: CreateLiveRoomDto): Promise<LiveRoom>;
  getLiveRoom(roomId: string): Promise<LiveRoom | null>;
  updateLiveRoom(roomId: string, updateData: UpdateLiveRoomDto): Promise<LiveRoom>;
  deleteLiveRoom(roomId: string): Promise<void>;
  
  // 直播控制
  startLive(roomId: string): Promise<void>;
  stopLive(roomId: string): Promise<void>;
  
  // 观众管理
  joinRoom(roomId: string, userId: string): Promise<void>;
  leaveRoom(roomId: string, userId: string): Promise<void>;
  getRoomViewers(roomId: string): Promise<User[]>;
  
  // 直播统计
  getRoomStatistics(roomId: string): Promise<LiveRoomStatistics>;
  getHostStatistics(hostId: string): Promise<HostStatistics>;
}

// 流媒体服务接口
export interface IStreamingService extends MicroserviceBase {
  // 推流管理
  generateStreamKey(roomId: string): Promise<string>;
  validateStreamKey(streamKey: string): Promise<boolean>;
  
  // 流状态管理
  getStreamStatus(streamKey: string): Promise<StreamStatus>;
  startStream(streamKey: string, config: StreamConfig): Promise<void>;
  stopStream(streamKey: string): Promise<void>;
  
  // 转码服务
  startTranscoding(streamKey: string, profiles: TranscodeProfile[]): Promise<void>;
  stopTranscoding(streamKey: string): Promise<void>;
  
  // 录制服务
  startRecording(streamKey: string, config: RecordingConfig): Promise<string>;
  stopRecording(recordingId: string): Promise<RecordingResult>;
}

// 服务间通信接口
export interface ServiceCommunication {
  // 同步调用
  call<T>(serviceName: string, method: string, params: any): Promise<T>;
  
  // 异步消息
  publish(topic: string, message: any): Promise<void>;
  subscribe(topic: string, handler: (message: any) => void): Promise<void>;
  
  // 事件发布
  emitEvent(eventType: string, eventData: any): Promise<void>;
  onEvent(eventType: string, handler: (eventData: any) => void): Promise<void>;
}

// 微服务实现基类
export abstract class BaseMicroservice implements MicroserviceBase {
  abstract serviceName: string;
  abstract version: string;