# 安全架构详细设计

## 5.3 防DDoS方案

### 5.3.1 多层防护架构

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

### 5.3.2 防护策略实现

```typescript
// DDoS防护服务
@Service()
export class DDoSProtectionService {
  private rateLimiters: Map<string, RateLimiter> = new Map();
  private blacklist: Set<string> = new Set();
  private suspiciousIPs: Map<string, SuspiciousActivity> = new Map();

  constructor(
    private redisService: RedisService,
    private notificationService: NotificationService,
    private configService: ConfigService
  ) {
    this.initializeRateLimiters();
    this.startSuspiciousActivityMonitoring();
  }

  // 初始化限流器
  private initializeRateLimiters(): void {
    // API请求限流 - 每分钟100次
    this.rateLimiters.set('api', new TokenBucketRateLimiter({
      capacity: 100,
      refillRate: 100,
      window: 60000 // 1分钟
    }));

    // 登录请求限流 - 每分钟5次
    this.rateLimiters.set('login', new TokenBucketRateLimiter({
      capacity: 5,
      refillRate: 5,
      window: 60000
    }));

    // 直播创建限流 - 每小时3次
    this.rateLimiters.set('create_live', new TokenBucketRateLimiter({
      capacity: 3,
      refillRate: 3,
      window: 3600000 // 1小时
    }));

    // WebSocket连接限流 - 每秒10次
    this.rateLimiters.set('websocket', new TokenBucketRateLimiter({
      capacity: 10,
      refillRate: 10,
      window: 1000 // 1秒
    }));
  }

  // 检查请求是否被限流
  async checkRateLimit(
    type: string, 
    identifier: string, 
    request: any
  ): Promise<RateLimitResult> {
    const rateLimiter = this.rateLimiters.get(type);
    if (!rateLimiter) {
      return { allowed: true, remaining: -1, resetTime: 0 };
    }

    // 检查黑名单
    if (this.blacklist.has(identifier)) {
      return { 
        allowed: false, 
        remaining: 0, 
        resetTime: Date.now() + 3600000, // 1小时后重置
        reason: 'IP在黑名单中'
      };
    }

    // 执行限流检查
    const result = await rateLimiter.consume(identifier);
    
    // 记录可疑活动
    if (!result.allowed) {
      await this.recordSuspiciousActivity(identifier, type, request);
    }

    return result;
  }

  // 记录可疑活动
  private async recordSuspiciousActivity(
    ip: string, 
    type: string, 
    request: any
  ): Promise<void> {
    const activity = this.suspiciousIPs.get(ip) || {
      ip,
      violations: [],
      firstSeen: new Date(),
      lastSeen: new Date(),
      totalViolations: 0
    };

    activity.violations.push({
      type,
      timestamp: new Date(),
      userAgent: request.headers['user-agent'],
      path: request.path,
      method: request.method
    });
    
    activity.lastSeen = new Date();
    activity.totalViolations++;

    this.suspiciousIPs.set(ip, activity);

    // 如果违规次数超过阈值，加入黑名单
    if (activity.totalViolations >= 10) {
      await this.addToBlacklist(ip, '频繁违规');
    }

    // 持久化到Redis
    await this.redisService.setex(
      `suspicious:${ip}`, 
      3600, 
      JSON.stringify(activity)
    );
  }

  // 添加到黑名单
  async addToBlacklist(ip: string, reason: string): Promise<void> {
    this.blacklist.add(ip);
    
    // 持久化到Redis
    await this.redisService.sadd('blacklist', ip);
    await this.redisService.setex(`blacklist:${ip}`, 3600, reason);

    // 发送告警通知
    await this.notificationService.sendAlert({
      type: 'IP_BLACKLISTED',
      ip,
      reason,
      timestamp: new Date()
    });

    console.log(`IP ${ip} 已被加入黑名单: ${reason}`);
  }

  // 从黑名单移除
  async removeFromBlacklist(ip: string): Promise<void> {
    this.blacklist.delete(ip);
    await this.redisService.srem('blacklist', ip);
    await this.redisService.del(`blacklist:${ip}`);
    
    console.log(`IP ${ip} 已从黑名单移除`);
  }

  // 启动可疑活动监控
  private startSuspiciousActivityMonitoring(): void {
    setInterval(async () => {
      await this.analyzeSuspiciousPatterns();
    }, 60000); // 每分钟检查一次
  }

  // 分析可疑模式
  private async analyzeSuspiciousPatterns(): Promise<void> {
    const now = new Date();
    const oneHourAgo = new Date(now.getTime() - 3600000);

    for (const [ip, activity] of this.suspiciousIPs) {
      // 清理过期记录
      activity.violations = activity.violations.filter(
        v => v.timestamp > oneHourAgo
      );

      if (activity.violations.length === 0) {
        this.suspiciousIPs.delete(ip);
        continue;
      }

      // 检测攻击模式
      const patterns = this.detectAttackPatterns(activity);
      
      if (patterns.length > 0) {
        await this.handleDetectedAttack(ip, patterns);
      }
    }
  }

  // 检测攻击模式
  private detectAttackPatterns(activity: SuspiciousActivity): AttackPattern[] {
    const patterns: AttackPattern[] = [];
    const violations = activity.violations;

    // 检测暴力破解
    const loginAttempts = violations.filter(v => v.type === 'login');
    if (loginAttempts.length >= 5) {
      patterns.push({
        type: 'BRUTE_FORCE',
        confidence: 0.9,
        evidence: `${loginAttempts.length}次登录尝试`
      });
    }

    // 检测API滥用
    const apiRequests = violations.filter(v => v.type === 'api');
    if (apiRequests.length >= 50) {
      patterns.push({
        type: 'API_ABUSE',
        confidence: 0.8,
        evidence: `${apiRequests.length}次API请求`
      });
    }

    // 检测资源枯竭攻击
    const resourceRequests = violations.filter(v => 
      v.type === 'create_live' || v.type === 'websocket'
    );
    if (resourceRequests.length >= 10) {
      patterns.push({
        type: 'RESOURCE_EXHAUSTION',
        confidence: 0.7,
        evidence: `${resourceRequests.length}次资源请求`
      });
    }

    return patterns;
  }

  // 处理检测到的攻击
  private async handleDetectedAttack(
    ip: string, 
    patterns: AttackPattern[]
  ): Promise<void> {
    const highConfidencePatterns = patterns.filter(p => p.confidence >= 0.8);
    
    if (highConfidencePatterns.length > 0) {
      const reasons = highConfidencePatterns.map(p => 
        `${p.type}: ${p.evidence}`
      ).join(', ');
      
      await this.addToBlacklist(ip, `检测到攻击模式: ${reasons}`);
    }
  }
}

// 令牌桶限流器实现
class TokenBucketRateLimiter {
  private buckets: Map<string, TokenBucket> = new Map();
  private config: RateLimitConfig;

  constructor(config: RateLimitConfig) {
    this.config = config;
  }

  async consume(identifier: string): Promise<RateLimitResult> {
    const bucket = this.getBucket(identifier);
    const now = Date.now();

    // 补充令牌
    this.refillTokens(bucket, now);

    if (bucket.tokens >= 1) {
      bucket.tokens -= 1;
      bucket.lastRefill = now;
      
      return {
        allowed: true,
        remaining: Math.floor(bucket.tokens),
        resetTime: now + this.config.window
      };
    } else {
      return {
        allowed: false,
        remaining: 0,
        resetTime: now + this.config.window,
        reason: '请求频率过高'
      };
    }
  }

  private getBucket(identifier: string): TokenBucket {
    if (!this.buckets.has(identifier)) {
      this.buckets.set(identifier, {
        tokens: this.config.capacity,
        lastRefill: Date.now()
      });
    }
    return this.buckets.get(identifier)!;
  }

  private refillTokens(bucket: TokenBucket, now: number): void {
    const timePassed = now - bucket.lastRefill;
    const tokensToAdd = (timePassed / this.config.window) * this.config.refillRate;
    
    bucket.tokens = Math.min(
      this.config.capacity,
      bucket.tokens + tokensToAdd
    );
    bucket.lastRefill = now;
  }
}

// 接口定义
interface RateLimitConfig {
  capacity: number;
  refillRate: number;
  window: number;
}

interface TokenBucket {
  tokens: number;
  lastRefill: number;
}

interface RateLimitResult {
  allowed: boolean;
  remaining: number;
  resetTime: number;
  reason?: string;
}

interface SuspiciousActivity {
  ip: string;
  violations: Violation[];
  firstSeen: Date;
  lastSeen: Date;
  totalViolations: number;
}

interface Violation {
  type: string;
  timestamp: Date;
  userAgent: string;
  path: string;
  method: string;
}

interface AttackPattern {
  type: string;
  confidence: number;
  evidence: string;
}
```

### 5.3.3 WAF规则配置

```yaml
# WAF规则配置
waf_rules:
  # SQL注入防护
  sql_injection:
    enabled: true
    action: block
    patterns:
      - "(?i)(union|select|insert|delete|update|drop|create|alter|exec|execute)"
      - "(?i)(script|javascript|vbscript|onload|onerror)"
      - "(?i)(\\'|\\\"|\\/\\*|\\*\\/|\\-\\-)"
    
  # XSS防护
  xss_protection:
    enabled: true
    action: block
    patterns:
      - "(?i)<script[^>]*>.*?</script>"
      - "(?i)javascript:"
      - "(?i)on(load|error|click|mouse)"
      
  # 路径遍历防护
  path_traversal:
    enabled: true
    action: block
    patterns:
      - "\\.\\./|\\.\\.\\\\"
      - "/etc/passwd|/etc/shadow"
      - "\\\\windows\\\\system32"
      
  # 恶意User-Agent
  malicious_ua:
    enabled: true
    action: block
    patterns:
      - "(?i)(sqlmap|nmap|nikto|dirb|gobuster)"
      - "(?i)(python-requests|curl|wget)"
      
  # 频率限制
  rate_limiting:
    enabled: true
    rules:
      - path: "/api/auth/login"
        method: "POST"
        limit: 5
        window: 300  # 5分钟
        action: block
        
      - path: "/api/live/create"
        method: "POST"
        limit: 3
        window: 3600  # 1小时
        action: block
        
      - path: "/api/*"
        method: "*"
        limit: 100
        window: 60  # 1分钟
        action: throttle

  # IP白名单
  ip_whitelist:
    enabled: true
    ips:
      - "127.0.0.1"
      - "10.0.0.0/8"
      - "172.16.0.0/12"
      - "192.168.0.0/16"
      
  # 地理位置限制
  geo_blocking:
    enabled: false
    blocked_countries: []
    allowed_countries: ["CN"]
```

## 5.4 访问控制与权限管理

### 5.4.1 RBAC权限模型

```mermaid
graph TB
    subgraph "用户层"
        U1[超级管理员]
        U2[系统管理员]
        U3[教师用户]
        U4[学生用户]
    end
    
    subgraph "角色层"
        R1[SuperAdmin]
        R2[Admin]
        R3[Teacher]
        R4[Student]
    end
    
    subgraph "权限层"
        P1[系统管理权限]
        P2[用户管理权限]
        P3[直播管理权限]
        P4[内容管理权限]
        P5[观看权限]
        P6[评论权限]
    end
    
    subgraph "资源层"
        RES1[系统配置]
        RES2[用户数据]
        RES3[直播间]
        RES4[录播内容]
        RES5[聊天消息]
    end
    
    U1 --> R1
    U2 --> R2
    U3 --> R3
    U4 --> R4
    
    R1 --> P1
    R1 --> P2
    R1 --> P3
    R1 --> P4
    
    R2 --> P2
    R2 --> P3
    R2 --> P4
    
    R3 --> P3
    R3 --> P4
    R3 --> P6
    
    R4 --> P5
    R4 --> P6
    
    P1 --> RES1
    P2 --> RES2
    P3 --> RES3
    P4 --> RES4
    P5 --> RES3
    P5 --> RES4
    P6 --> RES5
```

### 5.4.2 权限控制实现

```typescript
// 权限管理服务
@Service()
export class PermissionService {
  private rolePermissions: Map<string, Set<string>> = new Map();
  private resourcePermissions: Map<string, ResourcePermission[]> = new Map();

  constructor(
    private userService: UserService,
    private cacheService: CacheService
  ) {
    this.initializeRolePermissions();
  }

  private initializeRolePermissions(): void {
    // 超级管理员权限
    this.rolePermissions.set('super_admin', new Set([
      'system:manage',
      'user:create', 'user:read', 'user:update', 'user:delete',
      'live:create', 'live:read', 'live:update', 'live:delete',
      'content:create', 'content:read', 'content:update', 'content:delete',
      'comment:create', 'comment:read', 'comment:update', 'comment:delete'
    ]));

    // 管理员权限
    this.rolePermissions.set('admin', new Set([
      'user:create', 'user:read', 'user:update',
      'live:create', 'live:read', 'live:update', 'live:delete',
      'content:create', 'content:read', 'content:update', 'content:delete',
      'comment:read', 'comment:update', 'comment:delete'
    ]));

    // 教师权限
    this.rolePermissions.set('teacher', new Set([
      'live:create', 'live:read', 'live:update',
      'content:create', 'content:read', 'content:update',
      'comment:create', 'comment:read'
    ]));

    // 学生权限
    this.rolePermissions.set('student', new Set([
      'live:read',
      'content:read',
      'comment:create', 'comment:read'
    ]));
  }

  // 检查用户权限
  async checkPermission(
    userId: string, 
    permission: string, 
    resourceId?: string
  ): Promise<boolean> {
    // 从缓存获取用户权限
    const cacheKey = `user_permissions:${userId}`;
    let userPermissions = await this.cacheService.get(cacheKey);

    if (!userPermissions) {
      userPermissions = await this.getUserPermissions(userId);
      await this.cacheService.setex(cacheKey, 300, userPermissions); // 5分钟缓存
    }

    // 检查基础权限
    if (userPermissions.has(permission)) {
      // 如果有资源ID，检查资源级权限
      if (resourceId) {
        return this.checkResourcePermission(userId, permission, resourceId);
      }
      return true;
    }

    return false;
  }

  // 获取用户权限
  private async getUserPermissions(userId: string): Promise<Set<string>> {
    const user = await this.userService.findById(userId);
    if (!user) {
      return new Set();
    }

    const permissions = new Set<string>();

    // 添加角色权限
    const rolePermissions = this.rolePermissions.get(user.role);
    if (rolePermissions) {
      rolePermissions.forEach(p => permissions.add(p));
    }

    // 添加用户特定权限
    if (user.permissions) {
      user.permissions.forEach(p => permissions.add(p));
    }

    return permissions;
  }

  // 检查资源级权限
  private async checkResourcePermission(
    userId: string, 
    permission: string, 
    resourceId: string
  ): Promise<boolean> {
    const resourceType = this.getResourceType(resourceId);
    
    switch (resourceType) {
      case 'live_room':
        return this.checkLiveRoomPermission(userId, permission, resourceId);
      case 'content':
        return this.checkContentPermission(userId, permission, resourceId);
      default:
        return true;
    }
  }

  // 检查直播间权限
  private async checkLiveRoomPermission(
    userId: string, 
    permission: string, 
    roomId: string
  ): Promise<boolean> {
    const room = await this.liveService.findById(roomId);
    if (!room) {
      return false;
    }

    // 房主拥有所有权限
    if (room.hostId === userId) {
      return true;
    }

    // 检查是否为协作者
    if (room.collaborators && room.collaborators.includes(userId)) {
      return ['live:read', 'live:update', 'comment:create'].includes(permission);
    }

    // 公开房间的观看权限
    if (room.settings.isPublic && permission === 'live:read') {
      return true;
    }

    return false;
  }

  // 权限装饰器
  static RequirePermission(permission: string) {
    return function (target: any, propertyName: string, descriptor: PropertyDescriptor) {
      const method = descriptor.value;

      descriptor.value = async function (...args: any[]) {
        const request = args.find(arg => arg && arg.user);
        if (!request || !request.user) {
          throw new UnauthorizedException('未认证用户');
        }

        const permissionService = Container.get(PermissionService);
        const hasPermission = await permissionService.checkPermission(
          request.user.id,
          permission,
          request.params?.id
        );

        if (!hasPermission) {
          throw new ForbiddenException(`缺少权限: ${permission}`);
        }

        return method.apply(this, args);
      };
    };
  }
}

// 使用权限装饰器的控制器示例
@Controller('/api/live')
export class LiveController {
  constructor(private liveService: LiveService) {}

  @Post('/')
  @PermissionService.RequirePermission('live:create')
  async createLiveRoom(@Body() createDto: CreateLiveRoomDto, @Req() req: any) {
    return this.liveService.createLiveRoom(req.user.id, createDto);
  }

  @Put('/:id')
  @PermissionService.RequirePermission('live:update')
  async updateLiveRoom(
    @Param('id') id: string,
    @Body() updateDto: UpdateLiveRoomDto,
    @Req() req: any
  ) {
    return this.liveService.updateLiveRoom(id, updateDto, req.user.id);
  }

  @Delete('/:id')
  @PermissionService.RequirePermission('live:delete')
  async deleteLiveRoom(@Param('id') id: string, @Req() req: any) {
    return this.liveService.deleteLiveRoom(id, req.user.id);
  }
}