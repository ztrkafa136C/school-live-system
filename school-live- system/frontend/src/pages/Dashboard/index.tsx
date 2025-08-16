import React from 'react';
import { Layout, Typography, Row, Col, Card, Statistic, Button, Space } from 'antd';
import { UserOutlined, VideoCameraOutlined, PlayCircleOutlined, TeamOutlined } from '@ant-design/icons';
import SystemStatus from '../../components/SystemStatus';
import LivePlayer from '../../components/LivePlayer';

const { Title, Paragraph } = Typography;

const Dashboard: React.FC = () => {
  const streamUrl = process.env.REACT_APP_STREAM_URL 
    ? `${process.env.REACT_APP_STREAM_URL}/hls/test.m3u8` 
    : 'http://localhost:8080/hls/test.m3u8';

  return (
    <Layout style={{ padding: '24px' }}>
      <Title level={2}>学校直播系统控制台</Title>
      <Paragraph>欢迎使用学校直播系统，您可以在这里管理直播、查看系统状态和观看直播内容。</Paragraph>
      
      <Row gutter={[16, 16]}>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic 
              title="用户总数" 
              value={1024} 
              prefix={<UserOutlined />} 
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic 
              title="直播间总数" 
              value={42} 
              prefix={<VideoCameraOutlined />} 
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic 
              title="正在直播" 
              value={5} 
              prefix={<PlayCircleOutlined />} 
              valueStyle={{ color: '#52c41a' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic 
              title="在线观众" 
              value={256} 
              prefix={<TeamOutlined />} 
              valueStyle={{ color: '#1677ff' }}
            />
          </Card>
        </Col>
      </Row>
      
      <Row gutter={[16, 16]} style={{ marginTop: '16px' }}>
        <Col xs={24} lg={12}>
          <SystemStatus />
        </Col>
        <Col xs={24} lg={12}>
          <Card title="直播预览">
            <LivePlayer 
              streamUrl={streamUrl}
              height={300}
            />
            <Space style={{ marginTop: '16px' }}>
              <Button type="primary">创建直播间</Button>
              <Button>查看所有直播</Button>
            </Space>
          </Card>
        </Col>
      </Row>
    </Layout>
  );
};

export default Dashboard;