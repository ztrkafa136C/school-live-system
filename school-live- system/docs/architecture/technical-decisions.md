# 技术决策说明和备选方案对比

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
|------|------|------|----------|
| **MongoDB** ✅ | 灵活Schema、水平扩展、JSON原生 | 事务支持有限 | 文档型数据 |
| PostgreSQL | ACID事务、SQL标准、扩展丰富 | 垂直扩展限制 | 关系型数据 |
| MySQL | 成熟稳定、生态完善 | 扩展性有限 | 传统Web应用 |
| Redis | 高性能、内存存储 | 持久化限制 | 缓存和会话 |

**选择理由**: MongoDB适合直播系统的灵活数据结构，支持水平扩展。

### 7.4 流媒体服务器选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **SRS** ✅ | 轻量级、高性能、易部署 | 功能相对简单 | 中小型直播 |
| Nginx-RTMP | 成熟稳定、功能丰富 | 配置复杂 | 大型直播平台 |
| Wowza | 商业级、功能全面 | 成本高昂 | 企业级应用 |
| FFmpeg | 开源免费、格式支持全 | 需要二次开发 | 定制化需求 |

**选择理由**: SRS轻量级且性能优秀，适合教育场景的直播需求。

### 7.5 容器编排选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **Kubernetes** ✅ | 功能强大、生态完善、云原生 | 复杂度高 | 大规模部署 |
| Docker Swarm | 简单易用、Docker原生 | 功能有限 | 小规模集群 |
| Nomad | 轻量级、多工作负载 | 生态较小 | 混合工作负载 |

**选择理由**: Kubernetes是云原生标准，提供完整的容器编排解决方案。

### 7.6 消息队列选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **RabbitMQ** ✅ | 可靠性高、功能丰富、易管理 | 性能相对较低 | 企业级应用 |
| Apache Kafka | 高吞吐量、分布式 | 复杂度高 | 大数据场景 |
| Redis Pub/Sub | 简单快速、内存存储 | 可靠性有限 | 实时通知 |
| Apache Pulsar | 多租户、云原生 | 相对较新 | 现代化架构 |

**选择理由**: RabbitMQ在可靠性和易用性之间取得良好平衡。

## 8. 高并发处理能力设计

### 8.1 并发处理架构

```mermaid
graph TB
    subgraph "客户端层"
        C1[Web客户端<br/>10,000用户]
        C2[移动客户端<br/>5,000用户]
        C3[小程序<br/>3,000用户]
    end
    
    subgraph "接入层"
        CDN[CDN<br/>静态资源缓存]
        LB[负载均衡<br/>HAProxy集群]
    end
    
    subgraph "网关层"
        API_GW[API网关<br/>Kong集群]
        RATE_LIMIT[限流组件<br/>Redis + Lua]
    end
    
    subgraph "应用层"
        WEB_CLUSTER[Web服务集群<br/>20个实例]
        API_CLUSTER[API服务集群<br/>30个实例]
        WS_CLUSTER[WebSocket集群<br/>15个实例]
    end
    
    subgraph "缓存层"
        REDIS_CLUSTER[Redis集群<br/>主从+哨兵]
        MEMCACHED[Memcached<br/>分布式缓存]
    end
    
    subgraph "数据层"
        MONGO_CLUSTER[MongoDB集群<br/>分片+副本集]
        MQ_CLUSTER[RabbitMQ集群<br/>高可用队列]
    end
    
    C1 --> CDN
    C2 --> CDN
    C3 --> CDN
    CDN --> LB
    LB --> API_GW
    API_GW --> RATE_LIMIT
    RATE_LIMIT --> WEB_CLUSTER
    RATE_LIMIT --> API_CLUSTER
    RATE_LIMIT --> WS_CLUSTER
    
    WEB_CLUSTER --> REDIS_CLUSTER
    API_CLUSTER --> REDIS_CLUSTER
    WS_CLUSTER --> REDIS_CLUSTER
    
    API_CLUSTER --> MEMCACHED
    API_CLUSTER --> MONGO_CLUSTER
    API_CLUSTER --> MQ_CLUSTER
```

### 8.2 并发性能指标

| 指标 | 目标值 | 峰值 | 监控方式 |
|------|--------|------|----------|
| 并发用户数 | 10,000 | 20,000 | 实时监控 |
| API响应时间 | <200ms | <500ms | APM监控 |
| 直播延迟 | <3秒 | <5秒 | 流媒体监控 |
| 系统可用性 | 99.9% | 99.99% | 健康检查 |
| 数据库QPS | 50,000 | 100,000 | 数据库监控 |
| 缓存命中率 | >90% | >95% | Redis监控 |

### 8.3 性能优化策略

#### 8.3.1 数据库优化

```typescript
// 数据库连接池优化
export class DatabaseOptimizer {
  private connectionPools: Map<string, ConnectionPool> = new Map();

  constructor() {
    this.initializeConnectionPools();
  }

  private initializeConnectionPools(): void {
    // 主数据库连接池
    this.connectionPools.set('primary', new ConnectionPool({
      host: process.env.MONGO_PRIMARY_HOST,
      port: 27017,
      database: 'school_live',
      minConnections: 10,
      maxConnections: 100,
      acquireTimeoutMillis: 60000,
      idleTimeoutMillis: 30000,
      reapIntervalMillis: 1000,
      createRetryIntervalMillis: 200,
      createTimeoutMillis: 20000
    }));

    // 只读副本连接池
    this.connectionPools.set('readonly', new ConnectionPool({
      host: process.env.MONGO_READONLY_HOST,
      port: 27017,
      database: 'school_live',
      minConnections: 5,
      maxConnections: 50,
      readPreference: 'secondaryPreferred'
    }));
  }

  // 智能查询路由
  async executeQuery(query: Query): Promise<any> {
    const pool = this.selectOptimalPool(query);
    
    // 查询缓存检查
    const cacheKey = this.generateCacheKey(query);
    const cachedResult = await this.checkCache(cacheKey);
    
    if (cachedResult) {
      return cachedResult;
    }

    // 执行查询
    const result = await pool.execute(query);
    
    // 缓存结果
    if (query.cacheable) {
      await this.cacheResult(cacheKey, result, query.ttl);
    }

    return result;
  }

  private selectOptimalPool(query: Query): ConnectionPool {
    // 写操作使用主库
    if (query.type === 'write') {
      return this.connectionPools.get('primary')!;
    }

    // 读操作使用只读副本
    if (query.type === 'read' && query.allowStale) {
      return this.connectionPools.get('readonly')!;
    }

    // 实时性要求高的读操作使用主库
    return this.connectionPools.get('primary')!;
  }
}

// 查询优化器
export class QueryOptimizer {
  // 批量查询优化
  async batchQuery<T>(queries: BatchQuery[]): Promise<T[]> {
    // 按类型分组查询
    const groupedQueries = this.groupQueriesByType(queries);
    const results: T[] = [];

    // 并行执行不同类型的查询
    const promises = Object.entries(groupedQueries).map(async ([type, typeQueries]) => {
      if (type === 'find_by_ids') {
        return this.optimizeFindByIds(typeQueries);
      } else if (type === 'aggregation') {
        return this.optimizeAggregation(typeQueries);
      }
      return this.executeSequentially(typeQueries);
    });

    const batchResults = await Promise.all(promises);
    return batchResults.flat();
  }

  // ID批量查询优化
  private async optimizeFindByIds(queries: BatchQuery[]): Promise<any[]> {
    const allIds = queries.flatMap(q => q.params.ids);
    const uniqueIds = [...new Set(allIds)];

    // 单次查询获取所有数据
    const allResults = await this.database.collection(queries[0].collection)
      .find({ _id: { $in: uniqueIds } })
      .toArray();

    // 构建ID到结果的映射
    const resultMap = new Map(allResults.map(r => [r._id.toString(), r]));

    // 为每个查询返回对应的结果
    return queries.map(query => 
      query.params.ids.map(id => resultMap.get(id.toString())).filter(Boolean)
    );
  }

  // 聚合查询优化
  private async optimizeAggregation(queries: BatchQuery[]): Promise<any[]> {
    // 合并相似的聚合管道
    const mergedPipeline = this.mergeAggregationPipelines(queries);
    
    const result = await this.database.collection(queries[0].collection)
      .aggregate(mergedPipeline)
      .toArray();

    // 拆分结果
    return this.splitAggregationResults(result, queries);
  }
}
```

#### 8.3.2 缓存策略优化

```typescript
// 多级缓存管理器
export class MultiLevelCacheManager {
  private l1Cache: Map<string, CacheItem> = new Map(); // 内存缓存
  private l2Cache: RedisClient; // Redis缓存
  private l3Cache: MemcachedClient; // Memcached缓存

  constructor() {
    this.l2Cache = new RedisClient({
      host: process.env.REDIS_HOST,
      port: 6379,
      maxRetriesPerRequest: 3,
      retryDelayOnFailover: 100
    });

    this.l3Cache = new MemcachedClient(['memcached1:11211', 'memcached2:11211']);
    
    this.startCacheEviction();
  }

  async get<T>(key: string): Promise<T | null> {
    // L1缓存检查
    const l1Result = this.l1Cache.get(key);
    if (l1Result && !this.isExpired(l1Result)) {
      this.updateAccessTime(l1Result);
      return l1Result.value as T;
    }

    // L2缓存检查
    try {
      const l2Result = await this.l2Cache.get(key);
      if (l2Result) {
        const value = JSON.parse(l2Result);
        // 回填L1缓存
        this.l1Cache.set(key, {
          value,
          expireTime: Date.now() + 300000, // 5分钟
          accessTime: Date.now()
        });
        return value as T;
      }
    } catch (error) {
      console.warn('L2缓存访问失败:', error);
    }

    // L3缓存检查
    try {
      const l3Result = await this.l3Cache.get(key);
      if (l3Result) {
        const value = JSON.parse(l3Result);
        // 回填L2和L1缓存
        await this.l2Cache.setex(key, 1800, JSON.stringify(value)); // 30分钟
        this.l1Cache.set(key, {
          value,
          expireTime: Date.now() + 300000,
          accessTime: Date.now()
        });
        return value as T;
      }
    } catch (error) {
      console.warn('L3缓存访问失败:', error);
    }

    return null;
  }

  async set<T>(key: string, value: T, ttl: number = 3600): Promise<void> {
    const now = Date.now();
    
    // 设置L1缓存
    this.l1Cache.set(key, {
      value,
      expireTime: now + Math.min(ttl * 1000, 300000), // 最多5分钟
      accessTime: now
    });

    // 设置L2缓存
    try {
      await this.l2Cache.setex(key, Math.min(ttl, 1800), JSON.stringify(value));
    } catch (error) {
      console.warn('L2缓存设置失败:', error);
    }

    // 设置L3缓存
    try {
      await this.l3Cache.set(key, JSON.stringify(value), ttl);
    } catch (error) {
      console.warn('L3缓存设置失败:', error);
    }
  }

  // 缓存预热
  async warmup(keys: string[]): Promise<void> {
    const batchSize = 100;
    
    for (let i = 0; i < keys.length; i += batchSize) {
      const batch = keys.slice(i, i + batchSize);
      
      await Promise.all(batch.map(async (key) => {
        try {
          // 从数据库加载数据
          const data = await this.loadFromDatabase(key);
          if (data) {
            await this.set(key, data);
          }
        } catch (error) {
          console.warn(`缓存预热失败 ${key}:`, error);
        }
      }));
    }
  }

  // LRU淘汰策略
  private startCacheEviction(): void {
    setInterval(() => {
      const now = Date.now();
      const maxSize = 10000; // 最大缓存项数
      
      // 清理过期项
      for (const [key, item] of this.l1Cache) {
        if (this.isExpired(item)) {
          this.l1Cache.delete(key);
        }
      }

      // LRU淘汰
      if (this.l1Cache.size > maxSize) {
        const sortedEntries = Array.from(this.l1Cache.entries())
          .sort(([, a], [, b]) => a.accessTime - b.accessTime);
        
        const toDelete = sortedEntries.slice(0, this.l1Cache.size - maxSize);
        toDelete.forEach(([key]) => this.l1Cache.delete(key));
      }
    }, 60000); // 每分钟清理一次
  }
}
```

## 9. 故障恢复机制

### 9.1 故障检测与恢复流程

```mermaid
sequenceDiagram
    participant M as 监控系统
    participant H as 健康检查
    participant LB as 负载均衡器
    participant S1 as 服务实例1
    participant S2 as 服务实例2
    participant A as 告警系统
    participant R as 恢复系统

    Note over M,R: 故障检测阶段
    
    M->>H: 1. 定期健康检查
    H->>S1: 2. 检查服务状态
    S1-->>H: 3. 响应超时/错误
    H->>H: 4. 重试检查
    H->>S1: 5. 再次检查
    S1-->>H: 6. 仍然失败
    
    Note over M,R: 故障处理阶段
    
    H->>LB: 7. 标记服务不可用
    LB->>LB: 8. 从负载均衡池移除
    H->>A: 9. 发送故障告警
    A->>A: 10. 评估故障级别
    
    alt 自动恢复
        A->>R: 11. 触发自动恢复
        R->>R: 12. 重启服务实例
        R->>S1: 13. 启动新实例
        S1-->>R: 14. 启动成功
        R->>H: 15. 通知健康检查
        H->>S1: 16. 验证服务状态
        S1-->>H: 17. 健康状态正常
        H->>LB: 18. 重新加入负载均衡
    else 手动干预
        A->>A: 11. 发送人工告警
        A->>A: 12. 等待人工处理
    end
    
    Note over M,R: 故障恢复验证
    
    H->>S1: 19. 持续监控
    H->>S2: 20. 检查其他实例
    S2-->>H: 21. 状态正常
    H->>M: 22. 更新整体状态
```

### 9.2 自动故障恢复实现

```typescript
// 故障恢复管理器
@Service()
export class FailureRecoveryManager {
  private recoveryStrategies: Map<string, RecoveryStrategy> = new Map();
  private failureHistory: Map<string, FailureRecord[]> = new Map();
  private circuitBreakers: Map<string, CircuitBreaker> = new Map();

  constructor(
    private healthCheckService: HealthCheckService,
    private notificationService: NotificationService,
    private kubernetesService: KubernetesService
  ) {
    this.initializeRecoveryStrategies();
    this.startFailureMonitoring();
  }

  private initializeRecoveryStrategies(): void {
    // 服务实例恢复策略
    this.recoveryStrategies.set('service_instance', {
      name: 'Service Instance Recovery',
      maxRetries: 3,
      retryInterval: 30000, // 30秒
      escalationThreshold: 5,
      recoveryActions: [
        this.restartPod.bind(this),
        this.recreatePod.bind(this),
        this.scaleUpReplicas.bind(this),
        this.switchToBackupService.bind(this)
      ]
    });

    // 数据库恢复策略
    this.recoveryStrategies.set('database', {
      name: 'Database Recovery',
      maxRetries: 2,
      retryInterval: 60000, // 1分钟
      escalationThreshold: 3,
      recoveryActions: [
        this.restartDatabaseConnection.bind(this),
        this.switchToSecondary.bind(this),
        this.initiateFailover.bind(this)
      ]
    });

    // 流媒体服务恢复策略
    this.recoveryStrategies.set('streaming', {
      name: 'Streaming Service Recovery',
      maxRetries: 2,
      retryInterval: 15000, // 15秒
      escalationThreshold: 2,
      recoveryActions: [
        this.restartStreamingService.bind(this),
        this.switchToBackupStreaming.bind(this),
        this.activateTencentMeeting.bind(this)
      ]
    });
  }

  // 处理服务故障
  async handleServiceFailure(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<RecoveryResult> {
    const strategy = this.recoveryStrategies.get(serviceName);
    if (!strategy) {
      throw new Error(`未找到服务 ${serviceName} 的恢复策略`);
    }

    // 记录故障
    this.recordFailure(serviceName, instanceId, failureType);

    // 检查故障频率
    const failureFrequency = this.calculateFailureFrequency(serviceName, instanceId);
    if (failureFrequency > strategy.escalationThreshold) {
      return this.escalateFailure(serviceName, instanceId, failureType);
    }

    // 执行恢复策略
    return this.executeRecoveryStrategy(strategy, serviceName, instanceId, failureType);
  }

  private async executeRecoveryStrategy(
    strategy: RecoveryStrategy,
    serviceName: string,
    instanceId: string,
    failureType: FailureType
  ): Promise<RecoveryResult> {
    let lastError: Error | null = null;

    for (let attempt = 0; attempt < strategy.maxRetries; attempt++) {
      for (const action of strategy.recoveryActions) {
        try {
          console.log(`执行恢复操作: ${action.name} (尝试 ${attempt + 1}/${strategy.maxRetries})`);
          
          const result = await action(serviceName, instanceId, failureType);
          
          if (result.success) {
            // 验证恢复结果
            const isHealthy = await this.verifyRecovery(serviceName, instanceId);
            
            if (isHealthy) {
              await this.notificationService.sendAlert({
                type: 'RECOVERY_SUCCESS',
                service: serviceName,
                instance: instanceId,
                action: action.name,
                attempt: attempt + 1
              });

              return { success: true, action: action.name, attempts: attempt + 1 };
            }
          }
        } catch (error) {
          lastError = error as Error;
          console.error(`恢复操作失败: ${error.message}`);
        }
      }

      // 等待重试间隔
      if (attempt < strategy.maxRetries - 1) {
        await this.sleep(strategy.retryInterval);
      }
    }

    // 所有恢复尝试都失败
    await this.notificationService.sendAlert({
      type: 'RECOVERY_FAILED',
      service: serviceName,
      instance: instanceId,
      error: lastError?.message,
      attempts: strategy.maxRetries
    });

    return { 
      success: false, 
      error: lastError?.message || '恢复失败',
      attempts: strategy.maxRetries 
    };
  }

  // 重启Pod
  private async restartPod(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      await this.kubernetesService.deletePod(instanceId);
      
      // 等待Pod重新创建
      await this.sleep(10000);
      
      const newPod = await this.kubernetesService.waitForPodReady(serviceName, 60000);
      
      return { success: true, data: { newPodId: newPod.id } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 扩容副本数
  private async scaleUpReplicas(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      const currentReplicas = await this.kubernetesService.getCurrentReplicas(serviceName);
      const targetReplicas = currentReplicas + 1;
      
      await this.kubernetesService.scaleDeployment(serviceName, targetReplicas);
      
      return { success: true, data: { replicas: targetReplicas } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 切换到腾讯会议备用方案
  private async activateTencentMeeting(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      // 获取当前活跃的直播间
      const activeLiveRooms = await this.getActiveLiveRooms();
      
      for (const room of activeLiveRooms) {
        // 创建腾讯会议
        const meeting = await this.createTencentMeeting(room);
        
        // 通知用户切换
        await this.notifyUsersToSwitchToMeeting(room.id, meeting);
        
        // 更新直播间状态
        await this.updateLiveRoomBackupStatus(room.id, meeting);
      }
      
      return { success: true, data: { switchedRooms: activeLiveRooms.length } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 熔断器实现
  private getCircuitBreaker(serviceName: string): CircuitBreaker {
    if (!this.circuitBreakers.has(serviceName)) {
      this.circuitBreakers.set(serviceName, new CircuitBreaker({
        failureThreshold: 5,
        recoveryTimeout: 60000,
        monitoringPeriod: 10000
      }));
    }
    return this.circuitBreakers.get(serviceName)!;
  }

  // 验证恢复结果
  private async verifyRecovery(serviceName: string, instanceId: string): Promise<boolean> {
    const maxAttempts = 6;
    const interval = 10000; // 10秒

    for (let i = 0; i < maxAttempts; i++) {
      try {
        const isHealthy = await this.healthCheckService.checkServiceHealth(serviceName, instanceId);
        if (isHealthy) {
          return true;
        }
      } catch (error) {
        console.warn(`健康检查失败 (尝试 ${i + 1}/${maxAttempts}):`, error);
      }

      if (i < maxAttempts - 1) {
        await this.sleep(interval);
      }
    }

    return false;
  }

  private sleep(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

// 熔断器实现
class CircuitBreaker {
  private state: 'CLOSED' | 'OPEN' | 'HALF_OPEN' = 'CLOSED';
  private failureCount: number = 0;
  private lastFailureTime: number = 0;
  private config: CircuitBreakerConfig;

  constructor(config: CircuitBreakerConfig) {
    this.config = config;
  }

  async execute<T>(operation: () => Promise<T>): Promise<T> {
    if (this.state === 'OPEN') {
      if (Date.now() - this.lastFailureTime > this.config.recoveryTimeout) {
        this.state = 'HALF_OPEN';
      } else {
        throw new Error('熔断器开启，拒绝请求');
      }
    }

    try {
      const result = await operation();
      this.onSuccess();
      return result;
    } catch (error) {
      this.onFailure();
      throw error;
    }
  }

  private onSuccess(): void {
    this.failureCount = 0;
    this.state = 'CLOSED';
  }

  private onFailure(): void {
    this.failureCount++;
    this.lastFailureTime = Date.now();

    if (this.failureCount >= this.config.failureThreshold) {
      this.state = 'OPEN';
    }
  }

  getState(): string {
    return this.state;
  }
}

// 接口定义
interface RecoveryStrategy {
  name: string;
  maxRetries: number;
  retryInterval: number;
  escalationThreshold: number;
  recoveryActions: Array<(serviceName: string, instanceId: string, failureType: FailureType) => Promise<ActionResult>>;
}

interface RecoveryResult {
  success: boolean;
  action?: string;
  attempts: number;
  error?: string;
}

interface ActionResult {
  success: boolean;
  data?: any;
  error?: string;
}

interface CircuitBreakerConfig {
  failureThreshold: number;
  recoveryTimeout: number;
  monitoringPeriod: number;
}

enum FailureType {
  SERVICE_UNAVAILABLE = 'service_unavailable',
  TIMEOUT = 'timeout',
  ERROR_RATE_HIGH = 'error_rate_high',
  RESOURCE_EXHAUSTED = 'resource_exhausted'
}
```

### 9.3 灾难恢复计划

#### 9.3.1 备份策略

```typescript
// 备份管理器
@Service()
export class BackupManager {
  private backupStrategies: Map<string, BackupStrategy> = new Map();
  private backupScheduler: BackupScheduler;

  constructor() {
    this.initializeBackupStrategies();
    this.backupScheduler = new BackupScheduler();
    this.startBackupScheduling();
  }

  private initializeBackupStrategies(): void {
    // 数据库备份策略
    this.backupStrategies.set('database', {
      name: 'Database Backup',
      type: 'incremental',
      frequency: 'hourly',
      retention: {
        hourly: 24,   // 保留24小时
        daily: 7,     // 保留7天
        weekly: 4,    // 保留4周
        monthly: 12   // 保留12个月
      },
      compression: true,
      encryption: true,
      destinations: ['local', 's3', 'cos']
    });

    // 配置文件备份策略
    this.backupStrategies.set('config', {
      name: 'Configuration Backup',
      type: 'full',
      frequency: 'daily',
      retention: {
        daily: 30,
        monthly: 12
      },
      compression: true,
      encryption: true,
      destinations: ['git', 's3']
    });

    // 录播文件备份策略
    this.backupStrategies.set('recordings', {
      name: 'Recording Files Backup',
      type: 'incremental',
      frequency: 'daily',
      retention: {
        daily: 30,
        monthly: 6
      },
      compression: false,
      encryption: true,
      destinations: ['cos', 'backup_storage']
    });
  }

  // 执行备份
  async executeBackup(strategyName: string): Promise<BackupResult> {
    const strategy = this.backupStrategies.get(strategyName);
    if (!strategy) {
      throw new Error(`备份策略不存在: ${strategyName}`);
    }

    const backupId = this.generateBackupId(strategyName);
    const startTime = new Date();

    try {
      console.log(`开始执行备份: ${strategy.name}`);

      // 创建备份
      const backupData = await this.createBackup(strategy, backupId);

      // 压缩备份
      if (strategy.compression) {
        backupData.compressedSize = await this.compressBackup(backupData.path);
      }

      // 加密备份
      if (strategy.encryption) {
        await this.encryptBackup(backupData.path);
      }

      // 上传到多个目标
      const uploadResults = await this.uploadToDestinations(
        backupData, 
        strategy.destinations
      );

      // 清理本地临时文件
      await this.cleanupTempFiles(backupData.tempFiles);

      // 应用保留策略
      await this.applyRetentionPolicy(strategyName, strategy.retention);

      const endTime = new Date();
      const duration = endTime.getTime() - startTime.getTime();

      return {
        success: true,
        backupId,
        strategy: strategyName,
        startTime,
        endTime,
        duration,
        size: backupData.size,
        compressedSize: backupData.compressedSize,
        destinations: uploadResults
      };

    } catch (error) {
      console.error(`备份失败 ${strategyName}:`, error);
      
      return {
        success: false,
        backupId,
        strategy: strategyName,
        startTime,
        endTime: new Date(),
        error: error.message
      };
    }
  }

  // 恢复数据
  async restoreFromBackup(
    backupId: string, 
    restoreOptions: RestoreOptions
  ): Promise<RestoreResult> {
    try {
      console.log(`开始数据恢复: ${backupId}`);

      // 查找备份信息
      const backupInfo = await this.getBackupInfo(backupId);
      if (!backupInfo) {
        throw new Error(`备份不存在: ${backupId}`);
      }

      // 下载备份文件
      const backupFile = await this.downloadBackup(backupInfo);

      // 解密备份
      if (backupInfo.encrypted) {
        await this.decryptBackup(backupFile);
      }

      // 解压备份
      if (backupInfo.compressed) {
        await this.decompressBackup(backupFile);
      }

      // 执行恢复
      const restoreResult = await this.performRestore(backupFile, restoreOptions);

      // 验证恢复结果
      const verificationResult = await this.verifyRestore(restoreOptions);

      return {
        success: true,
        backupId,
        restoreTime: new Date(),
        restoredItems: restoreResult.items,
        verification: verificationResult
      };

    } catch (error) {
      console.error(`数据恢复失败:`, error);
      
      return {
        success: false,
        backupId,
        restoreTime: new Date(),
        error: error.message
      };
    }
  }
}
```

#### 9.3.2 容灾切换流程

```mermaid
graph TB
    subgraph "主站点 (Primary Site)"
        P_LB[负载均衡器]
        P_APP[应用服务集群]
        P_DB[数据库集群]
        P_STORAGE[存储系统]
    end
    
    subgraph "灾备站点 (DR Site)"
        DR_LB[负载均衡器]
        DR_APP[应用服务集群]
        DR_DB[数据库集群]
        DR_STORAGE[存储系统]
    end
    
    subgraph "监控中心"
        MONITOR[监控系统]
        ALERT[告警系统]
        SWITCH[切换控制器]
    end
    
    subgraph "DNS服务"
        DNS[智能DNS]
    end
    
    P_LB --> P_APP
    P_APP --> P_DB
    P_APP --> P_STORAGE
    
    DR_LB --> DR_APP
    DR_APP --> DR_DB
    DR_APP --> DR_STORAGE
    
    P_DB -.->|数据同步| DR_DB
    P_STORAGE -.->|文件同步| DR_STORAGE
    
    MONITOR --> P_LB
    MONITOR --> P_APP
    MONITOR --> P_DB
    
    MONITOR --> ALERT
    ALERT --> SWITCH
    SWITCH --> DNS
    
    DNS -.->|故障切换| DR_LB
```

## 10. 部署和运维指南

### 10.1 生产环境部署清单

#### 10.1.1 基础设施要求

| 组件 | 最小配置 | 推荐配置 | 高可用配置 |
|------|----------|----------|------------|
| **Web服务器** | 2C4G x2 | 4C8G x3 | 8C16G x5 |
| **API服务器** | 4C8G x2 | 8C16G x3 | 16C32G x5 |
| **流媒体服务器** | 8C16G x1 | 16C32G x2 | 32C64G x3 |
| **数据库服务器** | 8C16G x1 | 16C32G x3 | 32C64G x5 |
| **缓存服务器** | 4C8G x1 | 8C16G x2 | 16C32G x3 |
| **负载均衡器** | 2C4G x1 | 4C8G x2 | 8C16G x3 |

#### 10.1.2 网络要求

```yaml
# 网络配置要求
network_requirements:
  bandwidth:
    upstream: "1Gbps"      # 上行带宽
    downstream: "10Gbps"   # 下行带宽
  
  latency:
    internal: "<1ms"       # 内网延迟
    external: "<50ms"      # 外网延迟
  
  ports:
    web: [80, 443]         # HTTP/HTTPS
    api: [8000, 8001]      # API服务
    streaming: [1935, 8080] # RTMP/HTTP-FLV
    database: [27017]      # MongoDB
    cache: [6379]          # Redis
    monitoring: [9090, 3000] # Prometheus/Grafana
  
  security:
    firewall: "enabled"
    ddos_protection: "enabled"
    ssl_termination: "enabled"
```

### 10.2 监控和告警配置

#### 10.2.1 Prometheus监控配置

```yaml
# prometheus.yml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - "alert_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          - alertmanager:9093

scrape_configs:
  # 应用服务监控
  - job_name: 'school-live-backend'
    static_configs:
      - targets: ['backend-1:8000', 'backend-2:8000', 'backend-3:8000']
    metrics_path: '/metrics'
    scrape_interval: 10s

  # 流媒体服务监控
  - job_name: 'school-live-streaming'
    static_configs:
      - targets: ['streaming-1:1985', 'streaming-2:1985']
    metrics_path: '/api/v1/summaries'
    scrape_interval: 5s

  # 数据库监控
  - job_name: 'mongodb'
    static_configs:
      - targets: ['mongodb-exporter:9216']

  # Redis监控
  - job_name: 'redis'
    static_configs:
      - targets: ['redis-exporter:9121']

  # 系统监控
  - job_name: 'node-exporter'
    static_configs:
      - targets: ['node-1:9100', 'node-2:9100', 'node-3:9100']

  # Kubernetes监控
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
      - role: pod
    relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
```

#### 10.2.2 告警规则配置

```yaml
# alert_rules.yml
groups:
  - name: school-live-alerts
    rules:
      # 服务可用性告警
      - alert: ServiceDown
        expr: up == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "服务 {{ $labels.job }} 不可用"
          description: "服务 {{ $labels.job }} 在实例 {{ $labels.instance }} 上已经停止响应超过1分钟"

      # 高CPU使用率告警
      - alert: HighCPUUsage
        expr: 100 - (avg by(instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "CPU使用率过高"
          description: "实例 {{ $labels.instance }} CPU使用率超过80%，当前值: {{ $value }}%"

      # 高内存使用率告警
      - alert: HighMemoryUsage
        expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "内存使用率过高"
          description: "实例 {{ $labels.instance }} 内存使用率超过85%，当前值: {{ $value }}%"

      # 磁盘空间不足告警
      - alert: DiskSpaceLow
        expr: (1 - (node_filesystem_avail_bytes / node_filesystem_size_bytes)) * 100 > 90
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "磁盘空间不足"
          description: "实例 {{ $labels.instance }} 磁盘 {{ $labels.mountpoint }} 使用率超过90%"

      # API响应时间过长告警
      - alert: HighAPILatency
        expr: histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m])) > 0.5
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "API响应时间过长"
          description: "95%的API请求响应时间超过500ms，当前值: {{ $value }}s"

      # 直播流异常告警
      - alert: StreamingIssue
        expr: srs_stream_active_count < 1 and srs_stream_total_count > 0
        for: 30s
        labels:
          severity: critical
        annotations:
          summary: "直播流异常"
          description: "检测到直播流中断，活跃流数量: {{ $value }}"

      # 数据库连接异常告警
      - alert: DatabaseConnectionIssue
        expr: mongodb_connections_current / mongodb_connections_available > 0.8
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "数据库连接数过高"
          description: "MongoDB连接使用率超过80%，当前连接数: {{ $value }}"
```

### 10.3 性能调优建议

#### 10.3.1 系统级优化

```bash
#!/bin/bash
# 系统性能优化脚本

# 1. 内核参数优化
cat >> /etc/sysctl.conf << EOF
# 网络优化
net.core.rmem_max = 134217728
net.core.wmem_max = 134217728
net.ipv4.tcp_rmem = 4096 65536 134217728
net.ipv4.tcp_wmem = 4096 65536 134217728
net.ipv4.tcp_congestion_control = bbr
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_max_syn_backlog = 8192

# 文件描述符限制
fs.file-max = 1000000
fs.nr_open = 1000000

# 内存管理
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5
EOF

# 2. 用户限制优化
cat >> /etc/security/limits.conf << EOF
* soft nofile 1000000
* hard nofile 1000000
* soft nproc 1000000
* hard nproc 1000000
EOF

# 3. 应用内核参数
sysctl -p

# 4. 磁盘I/O调度器优化
echo mq-deadline > /sys/block/sda/queue/scheduler

# 5. CPU频率调节器设置
echo performance > /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor
```

#### 10.3.2 应用级优化

```typescript
// Node.js应用优化配置
export const performanceConfig = {
  // 集群配置
  cluster: {
    workers: require('os').cpus().length,
    maxMemory: '2GB',
    restartDelay: 1000
  },

  // HTTP服务器优化
  server: {
    keepAliveTimeout: 65000,
    headersTimeout: 66000,
    maxHeadersCount: 2000,
    timeout: 120000
  },

  // 数据库连接池优化
  database: {
    maxPoolSize: 100,
    minPoolSize: 10,
    maxIdleTimeMS: 30000,
    waitQueueTimeoutMS: 5000,
    serverSelectionTimeoutMS: 5000
  },

  // Redis连接优化
  redis: {
    maxRetriesPerRequest: 3,
    retryDelayOnFailover: 100,
    enableOfflineQueue: false,
    lazyConnect: true,
    keepAlive: 30000
  },

  // 缓存策略优化
  cache: {
    defaultTTL: 3600,
    checkPeriod: 600,
    maxKeys: 100000,
    updateAgeOnGet: true
  }
};

// 内存使用优化
process.on('warning', (warning) => {
  if (warning.name === 'MaxListenersExceededWarning') {
    console.warn('检测到内存泄漏风险:', warning);
  }
});

// 垃圾回收优化
if (process.env.NODE_ENV === 'production') {
  // 启用增量垃圾回收
  process.env.NODE_OPTIONS = '--max-old-space-size=4096 --optimize-for-size';
}
```

## 总结

本技术架构文档详细描述了学校直播系统的完整设计方案，涵盖了从前端到后端、从基础设施到安全架构的各个方面。系统采用现代化的微服务架构，具备以下核心特性：

### 核心优势

1. **高可用性**: 多层负载均衡、自动故障转移、灾备切换
2. **高并发**: 支持万级用户同时在线，优化的缓存策略
3. **高扩展性**: Kubernetes自动扩缩容、微服务架构
4. **高安全性**: 多层安全防护、数据加密、访问控制
5. **易运维**: 完整的监控告警、自动化部署、故障恢复

### 技术亮点

- **智能负载均衡**: 自适应算法，根据服务器性能动态分配请求
- **多级缓存**: L1/L2/L3缓存架构，提升系统响应速度
- **事件溯源**: 完整的事件记录，支持系统状态重建
- **熔断机制**: 防止级联故障，保障系统稳定性
- **腾讯会议备用**: 智能故障切换，确保教学连续性

该架构设计充分考虑了教育场景的特殊需求，在保证系统稳定性和性能的同时，提供了良好的用户体验和运维便利性。
</content>
</write_to_file>

现在让我创建最后的部署指南文档：

<write_to_file>
<path>docs/deployment/deployment-guide.md</path>
<content>
# 学校直播系统部署指南

## 快速部署

### 环境要求

- Docker 20.10+
- Docker Compose 2.0+
- Kubernetes 1.24+ (生产环境)
- Node.js 18+ (开发环境)

### 一键部署脚本

```bash
#!/bin/bash
# 快速部署脚本

# 1. 克隆项目
git clone https://github.com/your-org/school-live-system.git
cd school-live-system

# 2. 配置环境变量
cp .env.example .env
# 编辑 .env 文件，设置必要的配置

# 3. 启动服务
docker-compose up -d

# 4. 初始化数据库
docker-compose exec backend npm run db:init

# 5. 创建管理员账户
docker-compose exec backend npm run admin:create

echo "部署完成！访问 http://localhost 开始使用"
```

### Docker Compose 部署

```yaml
# docker-compose.prod.yml
version: '3.8'

services:
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf
      - ./nginx/ssl:/etc/nginx/ssl
    depends_on:
      - frontend
      - backend
    networks:
      - school-live-network

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile.prod
    environment:
      - REACT_APP_API_URL=https://api.yourdomain.com
      - REACT_APP_WS_URL=wss://api.yourdomain.com
    networks:
      - school-live-network

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile.prod
    environment:
      - NODE_ENV=production
      - MONGODB_URI=mongodb://mongodb:27017/school_live
      - REDIS_URL=redis://redis:6379
      - JWT_SECRET=${JWT_SECRET}
    depends_on:
      - mongodb
      - redis
    networks:
      - school-live-network

  streaming:
    build:
      context: ./streaming
      dockerfile: Dockerfile
    ports:
      - "1935:1935"
      - "8080:8080"
    volumes:
      - ./streaming/recordings:/recordings
    networks:
      - school-live-network

  mongodb:
    image: mongo:6.0
    environment:
      - MONGO_INITDB_ROOT_USERNAME=admin
      - MONGO_INITDB_ROOT_PASSWORD=${MONGO_PASSWORD}
    volumes:
      - mongodb_data:/data/db
    networks:
      - school-live-network

  redis:
    image: redis:7.0-alpine
    command: redis-server --requirepass ${REDIS_PASSWORD}
    volumes:
      - redis_data:/data
    networks:
      - school-live-network

volumes:
  mongodb_data:
  redis_data:

networks:
  school-live-network:
    driver: bridge
```

## Kubernetes 生产部署

### 命名空间和资源配置

```yaml
# namespace.yaml
apiVersion: v1
kind: Namespace
metadata:
  name: school-live
  labels:
    name: school-live

---
# configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: school-live-config
  namespace: school-live
data:
  NODE_ENV: "production"
  MONGODB_URI: "mongodb://mongodb-service:27017/school_live"
  REDIS_URL: "redis://redis-service:6379"

---
# secret.yaml
apiVersion: v1
kind: Secret
metadata:
  name: school-live-secrets
  namespace: school-live
type: Opaque
data:
  jwt-secret: <base64-encoded-jwt-secret>
  mongo-password: <base64-encoded-mongo-password>
  redis-password: <base64-encoded-redis-password>
```

### 应用部署配置

```yaml
# backend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: school-live-backend
  namespace: school-live
spec:
  replicas: 3
  selector:
    matchLabels:
      app: school-live-backend
  template:
    metadata:
      labels:
        app: school-live-backend
    spec:
      containers:
      - name: backend
        image: school-live/backend:latest
        ports:
        - containerPort: 8000
        env:
        - name: NODE_ENV
          valueFrom:
            configMapKeyRef:
              name: school-live-config
              key: NODE_ENV
        - name: JWT_SECRET
          valueFrom:
            secretKeyRef:
              name: school-live-secrets
              key: jwt-secret
        resources:
          requests:
            memory: "512Mi"
            cpu: "250m"
          limits:
            memory: "1Gi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /ready
            port: 8000
          initialDelaySeconds: 5
          periodSeconds: 5

---
apiVersion: v1
kind: Service
metadata:
  name: school-live-backend-service
  namespace: school-live
spec:
  selector:
    app: school-live-backend
  ports:
  - protocol: TCP
    port: 8000
    targetPort: 8000
  type: ClusterIP
```

### Ingress 配置

```yaml
# ingress.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: school-live-ingress
  namespace: school-live
  annotations:
    kubernetes.io/ingress.class: nginx
    cert-manager.io/cluster-issuer: letsencrypt-prod
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/proxy-body-size: "100m"
    nginx.ingress.kubernetes.io/proxy-read-timeout: "600"
    nginx.ingress.kubernetes.io/proxy-send-timeout: "600"
spec:
  tls:
  - hosts:
    - yourdomain.com
    - api.yourdomain.com
    secretName: school-live-tls
  rules:
  - host: yourdomain.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: school-live-frontend-service
            port:
              number: 80
  - host: api.yourdomain.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: school-live-backend-service
            port:
              number: 8000
```

## 监控部署

### Prometheus 配置

```yaml
# prometheus-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
  namespace: school-live
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      containers:
      - name: prometheus
        image: prom/prometheus:latest
        ports:
        - containerPort: 9090
        volumeMounts:
        - name: prometheus-config
          mountPath: /etc/prometheus
        - name: prometheus-data
          mountPath: /prometheus
        args:
          - '--config.file=/etc/prometheus/prometheus.yml'
          - '--storage.tsdb.path=/prometheus'
          - '--web.console.libraries=/etc/prometheus/console_libraries'
          - '--web.console.templates=/etc/prometheus/consoles'
          - '--storage.tsdb.retention.time=30d'
          - '--web.enable-lifecycle'
      volumes:
      - name: prometheus-config
        configMap:
          name: prometheus-config
      - name: prometheus-data
        persistentVolumeClaim:
          claimName: prometheus-pvc

---
apiVersion: v1
kind: Service
metadata:
  name: prometheus-service
  namespace: school-live
spec:
  selector:
    app: prometheus
  ports:
  - protocol: TCP
    port: 9090
    targetPort: 9090
  type: ClusterIP
```

### Grafana 配置

```yaml
# grafana-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
  namespace: school-live
spec:
  replicas: 1
  selector:
    matchLabels:
      app: grafana
  template:
    metadata:
      labels:
        app: grafana
    spec:
      containers:
      - name: grafana
        image: grafana/grafana:latest
        ports:
        - containerPort: 3000
        env:
        - name: GF_SECURITY_ADMIN_PASSWORD
          valueFrom:
            secretKeyRef:
              name: grafana-secrets
              key: admin-password
        volumeMounts:
        - name: grafana-data
          mountPath: /var/lib/grafana
        - name: grafana-config
          mountPath: /etc/grafana/provisioning
      volumes:
      - name: grafana-data
        persistentVolumeClaim:
          claimName: grafana-pvc
      - name: grafana-config
        configMap:
          name: grafana-config

---
apiVersion: v1
kind: Service
metadata:
  name: grafana-service
  namespace: school-live
spec:
  selector:
    app: grafana
  ports:
  - protocol: TCP
    port: 3000
    targetPort: 3000
  type: ClusterIP
```

## 部署脚本

### 自动化部署脚本

```bash
#!/bin/bash
# deploy.sh - 自动化部署
# 技术决策说明和备选方案对比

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
|------|------|------|----------|
| **MongoDB** ✅ | 灵活Schema、水平扩展、JSON原生 | 事务支持有限 | 文档型数据 |
| PostgreSQL | ACID事务、SQL标准、扩展丰富 | 垂直扩展限制 | 关系型数据 |
| MySQL | 成熟稳定、生态完善 | 扩展性有限 | 传统Web应用 |
| Redis | 高性能、内存存储 | 持久化限制 | 缓存和会话 |

**选择理由**: MongoDB适合直播系统的灵活数据结构，支持水平扩展。

### 7.4 流媒体服务器选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **SRS** ✅ | 轻量级、高性能、易部署 | 功能相对简单 | 中小型直播 |
| Nginx-RTMP | 成熟稳定、功能丰富 | 配置复杂 | 大型直播平台 |
| Wowza | 商业级、功能全面 | 成本高昂 | 企业级应用 |
| FFmpeg | 开源免费、格式支持全 | 需要二次开发 | 定制化需求 |

**选择理由**: SRS轻量级且性能优秀，适合教育场景的直播需求。

### 7.5 容器编排选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **Kubernetes** ✅ | 功能强大、生态完善、云原生 | 复杂度高 | 大规模部署 |
| Docker Swarm | 简单易用、Docker原生 | 功能有限 | 小规模集群 |
| Nomad | 轻量级、多工作负载 | 生态较小 | 混合工作负载 |

**选择理由**: Kubernetes是云原生标准，提供完整的容器编排解决方案。

### 7.6 消息队列选择

| 方案 | 优势 | 劣势 | 适用场景 |
|------|------|------|----------|
| **RabbitMQ** ✅ | 可靠性高、功能丰富、易管理 | 性能相对较低 | 企业级应用 |
| Apache Kafka | 高吞吐量、分布式 | 复杂度高 | 大数据场景 |
| Redis Pub/Sub | 简单快速、内存存储 | 可靠性有限 | 实时通知 |
| Apache Pulsar | 多租户、云原生 | 相对较新 | 现代化架构 |

**选择理由**: RabbitMQ在可靠性和易用性之间取得良好平衡。

## 8. 高并发处理能力设计

### 8.1 并发处理架构

```mermaid
graph TB
    subgraph "客户端层"
        C1[Web客户端<br/>10,000用户]
        C2[移动客户端<br/>5,000用户]
        C3[小程序<br/>3,000用户]
    end
    
    subgraph "接入层"
        CDN[CDN<br/>静态资源缓存]
        LB[负载均衡<br/>HAProxy集群]
    end
    
    subgraph "网关层"
        API_GW[API网关<br/>Kong集群]
        RATE_LIMIT[限流组件<br/>Redis + Lua]
    end
    
    subgraph "应用层"
        WEB_CLUSTER[Web服务集群<br/>20个实例]
        API_CLUSTER[API服务集群<br/>30个实例]
        WS_CLUSTER[WebSocket集群<br/>15个实例]
    end
    
    subgraph "缓存层"
        REDIS_CLUSTER[Redis集群<br/>主从+哨兵]
        MEMCACHED[Memcached<br/>分布式缓存]
    end
    
    subgraph "数据层"
        MONGO_CLUSTER[MongoDB集群<br/>分片+副本集]
        MQ_CLUSTER[RabbitMQ集群<br/>高可用队列]
    end
    
    C1 --> CDN
    C2 --> CDN
    C3 --> CDN
    CDN --> LB
    LB --> API_GW
    API_GW --> RATE_LIMIT
    RATE_LIMIT --> WEB_CLUSTER
    RATE_LIMIT --> API_CLUSTER
    RATE_LIMIT --> WS_CLUSTER
    
    WEB_CLUSTER --> REDIS_CLUSTER
    API_CLUSTER --> REDIS_CLUSTER
    WS_CLUSTER --> REDIS_CLUSTER
    
    API_CLUSTER --> MEMCACHED
    API_CLUSTER --> MONGO_CLUSTER
    API_CLUSTER --> MQ_CLUSTER
```

### 8.2 并发性能指标

| 指标 | 目标值 | 峰值 | 监控方式 |
|------|--------|------|----------|
| 并发用户数 | 10,000 | 20,000 | 实时监控 |
| API响应时间 | <200ms | <500ms | APM监控 |
| 直播延迟 | <3秒 | <5秒 | 流媒体监控 |
| 系统可用性 | 99.9% | 99.99% | 健康检查 |
| 数据库QPS | 50,000 | 100,000 | 数据库监控 |
| 缓存命中率 | >90% | >95% | Redis监控 |

### 8.3 性能优化策略

#### 8.3.1 数据库优化

```typescript
// 数据库连接池优化
export class DatabaseOptimizer {
  private connectionPools: Map<string, ConnectionPool> = new Map();

  constructor() {
    this.initializeConnectionPools();
  }

  private initializeConnectionPools(): void {
    // 主数据库连接池
    this.connectionPools.set('primary', new ConnectionPool({
      host: process.env.MONGO_PRIMARY_HOST,
      port: 27017,
      database: 'school_live',
      minConnections: 10,
      maxConnections: 100,
      acquireTimeoutMillis: 60000,
      idleTimeoutMillis: 30000,
      reapIntervalMillis: 1000,
      createRetryIntervalMillis: 200,
      createTimeoutMillis: 20000
    }));

    // 只读副本连接池
    this.connectionPools.set('readonly', new ConnectionPool({
      host: process.env.MONGO_READONLY_HOST,
      port: 27017,
      database: 'school_live',
      minConnections: 5,
      maxConnections: 50,
      readPreference: 'secondaryPreferred'
    }));
  }

  // 智能查询路由
  async executeQuery(query: Query): Promise<any> {
    const pool = this.selectOptimalPool(query);
    
    // 查询缓存检查
    const cacheKey = this.generateCacheKey(query);
    const cachedResult = await this.checkCache(cacheKey);
    
    if (cachedResult) {
      return cachedResult;
    }

    // 执行查询
    const result = await pool.execute(query);
    
    // 缓存结果
    if (query.cacheable) {
      await this.cacheResult(cacheKey, result, query.ttl);
    }

    return result;
  }

  private selectOptimalPool(query: Query): ConnectionPool {
    // 写操作使用主库
    if (query.type === 'write') {
      return this.connectionPools.get('primary')!;
    }

    // 读操作使用只读副本
    if (query.type === 'read' && query.allowStale) {
      return this.connectionPools.get('readonly')!;
    }

    // 实时性要求高的读操作使用主库
    return this.connectionPools.get('primary')!;
  }
}

// 查询优化器
export class QueryOptimizer {
  // 批量查询优化
  async batchQuery<T>(queries: BatchQuery[]): Promise<T[]> {
    // 按类型分组查询
    const groupedQueries = this.groupQueriesByType(queries);
    const results: T[] = [];

    // 并行执行不同类型的查询
    const promises = Object.entries(groupedQueries).map(async ([type, typeQueries]) => {
      if (type === 'find_by_ids') {
        return this.optimizeFindByIds(typeQueries);
      } else if (type === 'aggregation') {
        return this.optimizeAggregation(typeQueries);
      }
      return this.executeSequentially(typeQueries);
    });

    const batchResults = await Promise.all(promises);
    return batchResults.flat();
  }

  // ID批量查询优化
  private async optimizeFindByIds(queries: BatchQuery[]): Promise<any[]> {
    const allIds = queries.flatMap(q => q.params.ids);
    const uniqueIds = [...new Set(allIds)];

    // 单次查询获取所有数据
    const allResults = await this.database.collection(queries[0].collection)
      .find({ _id: { $in: uniqueIds } })
      .toArray();

    // 构建ID到结果的映射
    const resultMap = new Map(allResults.map(r => [r._id.toString(), r]));

    // 为每个查询返回对应的结果
    return queries.map(query => 
      query.params.ids.map(id => resultMap.get(id.toString())).filter(Boolean)
    );
  }

  // 聚合查询优化
  private async optimizeAggregation(queries: BatchQuery[]): Promise<any[]> {
    // 合并相似的聚合管道
    const mergedPipeline = this.mergeAggregationPipelines(queries);
    
    const result = await this.database.collection(queries[0].collection)
      .aggregate(mergedPipeline)
      .toArray();

    // 拆分结果
    return this.splitAggregationResults(result, queries);
  }
}
```

#### 8.3.2 缓存策略优化

```typescript
// 多级缓存管理器
export class MultiLevelCacheManager {
  private l1Cache: Map<string, CacheItem> = new Map(); // 内存缓存
  private l2Cache: RedisClient; // Redis缓存
  private l3Cache: MemcachedClient; // Memcached缓存

  constructor() {
    this.l2Cache = new RedisClient({
      host: process.env.REDIS_HOST,
      port: 6379,
      maxRetriesPerRequest: 3,
      retryDelayOnFailover: 100
    });

    this.l3Cache = new MemcachedClient(['memcached1:11211', 'memcached2:11211']);
    
    this.startCacheEviction();
  }

  async get<T>(key: string): Promise<T | null> {
    // L1缓存检查
    const l1Result = this.l1Cache.get(key);
    if (l1Result && !this.isExpired(l1Result)) {
      this.updateAccessTime(l1Result);
      return l1Result.value as T;
    }

    // L2缓存检查
    try {
      const l2Result = await this.l2Cache.get(key);
      if (l2Result) {
        const value = JSON.parse(l2Result);
        // 回填L1缓存
        this.l1Cache.set(key, {
          value,
          expireTime: Date.now() + 300000, // 5分钟
          accessTime: Date.now()
        });
        return value as T;
      }
    } catch (error) {
      console.warn('L2缓存访问失败:', error);
    }

    // L3缓存检查
    try {
      const l3Result = await this.l3Cache.get(key);
      if (l3Result) {
        const value = JSON.parse(l3Result);
        // 回填L2和L1缓存
        await this.l2Cache.setex(key, 1800, JSON.stringify(value)); // 30分钟
        this.l1Cache.set(key, {
          value,
          expireTime: Date.now() + 300000,
          accessTime: Date.now()
        });
        return value as T;
      }
    } catch (error) {
      console.warn('L3缓存访问失败:', error);
    }

    return null;
  }

  async set<T>(key: string, value: T, ttl: number = 3600): Promise<void> {
    const now = Date.now();
    
    // 设置L1缓存
    this.l1Cache.set(key, {
      value,
      expireTime: now + Math.min(ttl * 1000, 300000), // 最多5分钟
      accessTime: now
    });

    // 设置L2缓存
    try {
      await this.l2Cache.setex(key, Math.min(ttl, 1800), JSON.stringify(value));
    } catch (error) {
      console.warn('L2缓存设置失败:', error);
    }

    // 设置L3缓存
    try {
      await this.l3Cache.set(key, JSON.stringify(value), ttl);
    } catch (error) {
      console.warn('L3缓存设置失败:', error);
    }
  }

  // 缓存预热
  async warmup(keys: string[]): Promise<void> {
    const batchSize = 100;
    
    for (let i = 0; i < keys.length; i += batchSize) {
      const batch = keys.slice(i, i + batchSize);
      
      await Promise.all(batch.map(async (key) => {
        try {
          // 从数据库加载数据
          const data = await this.loadFromDatabase(key);
          if (data) {
            await this.set(key, data);
          }
        } catch (error) {
          console.warn(`缓存预热失败 ${key}:`, error);
        }
      }));
    }
  }

  // LRU淘汰策略
  private startCacheEviction(): void {
    setInterval(() => {
      const now = Date.now();
      const maxSize = 10000; // 最大缓存项数
      
      // 清理过期项
      for (const [key, item] of this.l1Cache) {
        if (this.isExpired(item)) {
          this.l1Cache.delete(key);
        }
      }

      // LRU淘汰
      if (this.l1Cache.size > maxSize) {
        const sortedEntries = Array.from(this.l1Cache.entries())
          .sort(([, a], [, b]) => a.accessTime - b.accessTime);
        
        const toDelete = sortedEntries.slice(0, this.l1Cache.size - maxSize);
        toDelete.forEach(([key]) => this.l1Cache.delete(key));
      }
    }, 60000); // 每分钟清理一次
  }
}
```

## 9. 故障恢复机制

### 9.1 故障检测与恢复流程

```mermaid
sequenceDiagram
    participant M as 监控系统
    participant H as 健康检查
    participant LB as 负载均衡器
    participant S1 as 服务实例1
    participant S2 as 服务实例2
    participant A as 告警系统
    participant R as 恢复系统

    Note over M,R: 故障检测阶段
    
    M->>H: 1. 定期健康检查
    H->>S1: 2. 检查服务状态
    S1-->>H: 3. 响应超时/错误
    H->>H: 4. 重试检查
    H->>S1: 5. 再次检查
    S1-->>H: 6. 仍然失败
    
    Note over M,R: 故障处理阶段
    
    H->>LB: 7. 标记服务不可用
    LB->>LB: 8. 从负载均衡池移除
    H->>A: 9. 发送故障告警
    A->>A: 10. 评估故障级别
    
    alt 自动恢复
        A->>R: 11. 触发自动恢复
        R->>R: 12. 重启服务实例
        R->>S1: 13. 启动新实例
        S1-->>R: 14. 启动成功
        R->>H: 15. 通知健康检查
        H->>S1: 16. 验证服务状态
        S1-->>H: 17. 健康状态正常
        H->>LB: 18. 重新加入负载均衡
    else 手动干预
        A->>A: 11. 发送人工告警
        A->>A: 12. 等待人工处理
    end
    
    Note over M,R: 故障恢复验证
    
    H->>S1: 19. 持续监控
    H->>S2: 20. 检查其他实例
    S2-->>H: 21. 状态正常
    H->>M: 22. 更新整体状态
```

### 9.2 自动故障恢复实现

```typescript
// 故障恢复管理器
@Service()
export class FailureRecoveryManager {
  private recoveryStrategies: Map<string, RecoveryStrategy> = new Map();
  private failureHistory: Map<string, FailureRecord[]> = new Map();
  private circuitBreakers: Map<string, CircuitBreaker> = new Map();

  constructor(
    private healthCheckService: HealthCheckService,
    private notificationService: NotificationService,
    private kubernetesService: KubernetesService
  ) {
    this.initializeRecoveryStrategies();
    this.startFailureMonitoring();
  }

  private initializeRecoveryStrategies(): void {
    // 服务实例恢复策略
    this.recoveryStrategies.set('service_instance', {
      name: 'Service Instance Recovery',
      maxRetries: 3,
      retryInterval: 30000, // 30秒
      escalationThreshold: 5,
      recoveryActions: [
        this.restartPod.bind(this),
        this.recreatePod.bind(this),
        this.scaleUpReplicas.bind(this),
        this.switchToBackupService.bind(this)
      ]
    });

    // 数据库恢复策略
    this.recoveryStrategies.set('database', {
      name: 'Database Recovery',
      maxRetries: 2,
      retryInterval: 60000, // 1分钟
      escalationThreshold: 3,
      recoveryActions: [
        this.restartDatabaseConnection.bind(this),
        this.switchToSecondary.bind(this),
        this.initiateFailover.bind(this)
      ]
    });

    // 流媒体服务恢复策略
    this.recoveryStrategies.set('streaming', {
      name: 'Streaming Service Recovery',
      maxRetries: 2,
      retryInterval: 15000, // 15秒
      escalationThreshold: 2,
      recoveryActions: [
        this.restartStreamingService.bind(this),
        this.switchToBackupStreaming.bind(this),
        this.activateTencentMeeting.bind(this)
      ]
    });
  }

  // 处理服务故障
  async handleServiceFailure(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<RecoveryResult> {
    const strategy = this.recoveryStrategies.get(serviceName);
    if (!strategy) {
      throw new Error(`未找到服务 ${serviceName} 的恢复策略`);
    }

    // 记录故障
    this.recordFailure(serviceName, instanceId, failureType);

    // 检查故障频率
    const failureFrequency = this.calculateFailureFrequency(serviceName, instanceId);
    if (failureFrequency > strategy.escalationThreshold) {
      return this.escalateFailure(serviceName, instanceId, failureType);
    }

    // 执行恢复策略
    return this.executeRecoveryStrategy(strategy, serviceName, instanceId, failureType);
  }

  private async executeRecoveryStrategy(
    strategy: RecoveryStrategy,
    serviceName: string,
    instanceId: string,
    failureType: FailureType
  ): Promise<RecoveryResult> {
    let lastError: Error | null = null;

    for (let attempt = 0; attempt < strategy.maxRetries; attempt++) {
      for (const action of strategy.recoveryActions) {
        try {
          console.log(`执行恢复操作: ${action.name} (尝试 ${attempt + 1}/${strategy.maxRetries})`);
          
          const result = await action(serviceName, instanceId, failureType);
          
          if (result.success) {
            // 验证恢复结果
            const isHealthy = await this.verifyRecovery(serviceName, instanceId);
            
            if (isHealthy) {
              await this.notificationService.sendAlert({
                type: 'RECOVERY_SUCCESS',
                service: serviceName,
                instance: instanceId,
                action: action.name,
                attempt: attempt + 1
              });

              return { success: true, action: action.name, attempts: attempt + 1 };
            }
          }
        } catch (error) {
          lastError = error as Error;
          console.error(`恢复操作失败: ${error.message}`);
        }
      }

      // 等待重试间隔
      if (attempt < strategy.maxRetries - 1) {
        await this.sleep(strategy.retryInterval);
      }
    }

    // 所有恢复尝试都失败
    await this.notificationService.sendAlert({
      type: 'RECOVERY_FAILED',
      service: serviceName,
      instance: instanceId,
      error: lastError?.message,
      attempts: strategy.maxRetries
    });

    return { 
      success: false, 
      error: lastError?.message || '恢复失败',
      attempts: strategy.maxRetries 
    };
  }

  // 重启Pod
  private async restartPod(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      await this.kubernetesService.deletePod(instanceId);
      
      // 等待Pod重新创建
      await this.sleep(10000);
      
      const newPod = await this.kubernetesService.waitForPodReady(serviceName, 60000);
      
      return { success: true, data: { newPodId: newPod.id } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 扩容副本数
  private async scaleUpReplicas(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      const currentReplicas = await this.kubernetesService.getCurrentReplicas(serviceName);
      const targetReplicas = currentReplicas + 1;
      
      await this.kubernetesService.scaleDeployment(serviceName, targetReplicas);
      
      return { success: true, data: { replicas: targetReplicas } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 切换到腾讯会议备用方案
  private async activateTencentMeeting(
    serviceName: string, 
    instanceId: string, 
    failureType: FailureType
  ): Promise<ActionResult> {
    try {
      // 获取当前活跃的直播间
      const activeLiveRooms = await this.getActiveLiveRooms();
      
      for (const room of activeLiveRooms) {
        // 创建腾讯会议
        const meeting = await this.createTencentMeeting(room);
        
        // 通知用户切换
        await this.notifyUsersToSwitchToMeeting(room.id, meeting);
        
        // 更新直播间状态
        await this.updateLiveRoomBackupStatus(room.id, meeting);
      }
      
      return { success: true, data: { switchedRooms: activeLiveRooms.length } };
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  // 熔断器实现
  private getCircuitBreaker(serviceName: string): CircuitBreaker {
    if (!this.circuitBreakers.has(serviceName)) {
      this.circuitBreakers.set(serviceName, new CircuitBreaker({
        failureThreshold: 5,
        recoveryTimeout: 60000,
        monitoringPeriod: 10000
      }));
    }
    return this.circuitBreakers.get(serviceName)!;
  }

  // 验证恢复结果
  private async verifyRecovery(serviceName: string, instanceId: string): Promise<boolean> {
    const maxAttempts = 6;
    const interval = 10000; // 10秒

    for (let i = 0; i < maxAttempts; i++) {
      try {
        const isHealthy = await this.healthCheckService.checkServiceHealth(serviceName, instanceId);
        if (isHealthy) {
          return true;
        }
      } catch (error) {
        console.warn(`健康检查失败 (尝试 ${i + 1}/${maxAttempts}):`, error);
      }

      if (i < maxAttempts - 1) {
        await this.sleep(interval);
      }
    }

    return false;
  }

  private sleep(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

// 熔断器实现
class CircuitBreaker {
  private state: 'CLOSED' | 'OPEN' | 'HALF_OPEN' = 'CLOSED';
  private failureCount: number = 0;
  private lastFailureTime: number = 0;
  private config: CircuitBreakerConfig;

  constructor(config: CircuitBreakerConfig) {
    this.config = config;
  }

  async execute<T>(operation: () => Promise<T>): Promise<T> {
    if (this.state === 'OPEN') {
      if (Date.now() - this.lastFailureTime > this.config.recoveryTimeout) {
        this.state = 'HALF_OPEN';
      } else {
        throw new Error('熔断器开启，拒绝请求');
      }
    }

    try {
      const result = await operation();
      this.onSuccess();
      return result;
    } catch (error) {
      this.onFailure();
      throw error;
    }
  }

  private onSuccess(): void {
    this.failureCount = 0;
    this.state = 'CLOSED';
  }

  private onFailure(): void {
    this.failureCount++;
    this.lastFailureTime = Date.now();

    if (this.failureCount >= this.