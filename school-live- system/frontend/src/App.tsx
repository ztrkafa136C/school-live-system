import React from 'react';
import { Layout, Typography, Menu, theme } from 'antd';
import { HomeOutlined, VideoCameraOutlined, UserOutlined, SettingOutlined } from '@ant-design/icons';
import Dashboard from './pages/Dashboard';

const { Header, Content, Footer, Sider } = Layout;
const { Title } = Typography;

const App: React.FC = () => {
  const {
    token: { colorBgContainer, borderRadiusLG },
  } = theme.useToken();

  const apiUrl = process.env.REACT_APP_API_URL;
  const wsUrl = process.env.REACT_APP_WS_URL;
  const streamUrl = process.env.REACT_APP_STREAM_URL;

  return (
    <Layout style={{ minHeight: '100vh' }}>
      <Sider
        breakpoint="lg"
        collapsedWidth="0"
      >
        <div style={{ height: 32, margin: 16, background: 'rgba(255, 255, 255, 0.2)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <Title level={5} style={{ color: '#fff', margin: 0 }}>学校直播系统</Title>
        </div>
        <Menu
          theme="dark"
          mode="inline"
          defaultSelectedKeys={['1']}
          items={[
            {
              key: '1',
              icon: <HomeOutlined />,
              label: '控制台',
            },
            {
              key: '2',
              icon: <VideoCameraOutlined />,
              label: '直播管理',
            },
            {
              key: '3',
              icon: <UserOutlined />,
              label: '用户管理',
            },
            {
              key: '4',
              icon: <SettingOutlined />,
              label: '系统设置',
            },
          ]}
        />
      </Sider>
      <Layout>
        <Header style={{ padding: 0, background: colorBgContainer }}>
          <div style={{ display: 'flex', alignItems: 'center', padding: '0 16px' }}>
            <Title level={4} style={{ margin: 0 }}>控制台</Title>
          </div>
        </Header>
        <Content style={{ margin: '0 16px' }}>
          <div
            style={{
              padding: 24,
              minHeight: 360,
              background: colorBgContainer,
              borderRadius: borderRadiusLG,
              marginTop: 16,
            }}
          >
            <Dashboard />
          </div>
        </Content>
        <Footer style={{ textAlign: 'center' }}>
          学校直播系统 ©{new Date().getFullYear()} 技术支持
          <div style={{ fontSize: '12px', marginTop: '8px', color: '#999' }}>
            API: {apiUrl} | WS: {wsUrl} | Stream: {streamUrl}
          </div>
        </Footer>
      </Layout>
    </Layout>
  );
};

export default App;