import React, { useState, useEffect, useRef } from 'react';
import { Card, Table, Tag, Button, Space, Typography, message } from 'antd';
import { CheckCircleOutlined, CloseCircleOutlined, SyncOutlined } from '@ant-design/icons';

const { Title } = Typography;

type Status = 'online' | 'offline' | 'checking';

interface ServiceStatus {
  name: string;
  status: Status;
  description: string;
}

const trimSlashEnd = (s: string) => s.replace(/\/$/, '');

const API_BASE = trimSlashEnd(process.env.REACT_APP_API_URL || '');    // 例如 https://api.example.com/api
const WS_URL = process.env.REACT_APP_WS_URL || '';                      // 例如 wss://api.example.com/socket.io

const SystemStatus: React.FC = () => {
  const [services, setServices] = useState<ServiceStatus[]>([
    { name: '前端服务', status: 'checking', description: '前端静态站点' },
    { name: '后端 API', status: 'checking', description: 'Express REST 服务' },
    { name: 'WebSocket', status: 'checking', description: 'Socket.IO 实时通信' }
  ]);

  const timerRef = useRef<number | null>(null);

  const setService = (name: string, status: Status) => {
    setServices(prev => prev.map(s => (s.name === name ? { ...s, status } : s)));
  };

  const checkApi = async () => {
    // 优先使用环境变量指定的 API_BASE，否则退回相对路径（兼容本地同域开发）
    const apiPing = API_BASE ? `${API_BASE}/ping` : '/api/ping';
    try {
      const res = await fetch(apiPing, { method: 'GET' });
      setService('后端 API', res.ok ? 'online' : 'offline');
    } catch {
      setService('后端 API', 'offline');
    }
  };

  const checkWs = async () => {
    if (!WS_URL) {
      // 没配 WS_URL 则判定为离线
      setService('WebSocket', 'offline');
      return;
    }
    return new Promise<void>((resolve) => {
      try {
        const ws = new WebSocket(WS_URL);
        let settled = false;

        const cleanup = () => {
          if (ws && (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)) {
            try { ws.close(); } catch {}
          }
        };

        const timeout = window.setTimeout(() => {
          if (!settled) {
            settled = true;
            setService('WebSocket', 'offline');
            cleanup();
            resolve();
          }
        }, 3000);

        ws.onopen = () => {
          if (!settled) {
            settled = true;
            window.clearTimeout(timeout);
            setService('WebSocket', 'online');
            cleanup();
            resolve();
          }
        };
        ws.onerror = () => {
          if (!settled) {
            settled = true;
            window.clearTimeout(timeout);
            setService('WebSocket', 'offline');
            cleanup();
            resolve();
          }
        };
        ws.onclose = () => {
          if (!settled) {
            settled = true;
            window.clearTimeout(timeout);
            setService('WebSocket', 'offline');
            cleanup();
            resolve();
          }
        };
      } catch {
        setService('WebSocket', 'offline');
        resolve();
      }
    });
  };

  const checkAll = async () => {
    // 将所有服务置为 checking
    setServices(prev => prev.map(s => ({ ...s, status: 'checking' })));

    // 前端自身可视为在线
    setService('前端服务', 'online');

    await Promise.allSettled([checkApi(), checkWs()]);
  };

  useEffect(() => {
    checkAll();
    // 每 60s 自动检查一次
    timerRef.current = window.setInterval(checkAll, 60000);
    return () => {
      if (timerRef.current) {
        window.clearInterval(timerRef.current);
        timerRef.current = null;
      }
    };
  }, []);

  const columns = [
    {
      title: '服务名称',
      dataIndex: 'name',
      key: 'name'
    },
    {
      title: '状态',
      dataIndex: 'status',
      key: 'status',
      render: (status: Status) => {
        if (status === 'online') {
          return <Tag icon={<CheckCircleOutlined />} color="success">在线</Tag>;
        }
        if (status === 'offline') {
          return <Tag icon={<CloseCircleOutlined />} color="error">离线</Tag>;
        }
        return <Tag icon={<SyncOutlined spin />} color="processing">检查中</Tag>;
      }
    },
    {
      title: '描述',
      dataIndex: 'description',
      key: 'description'
    }
  ];

  return (
    <Card>
      <Space direction="vertical" style={{ width: '100%' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <Title level={4} style={{ margin: 0 }}>系统状态</Title>
          <Button type="primary" onClick={() => {
            checkAll().then(() => message.success('状态已刷新'));
          }}>刷新状态</Button>
        </div>
        <Table
          dataSource={services}
          columns={columns}
          rowKey="name"
          pagination={false}
        />
      </Space>
    </Card>
  );
};

export default SystemStatus;