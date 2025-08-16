import http from 'http';
import express, { Request, Response } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import dotenv from 'dotenv';
import { Server as IOServer } from 'socket.io';

dotenv.config();

const app = express();

// 基础配置
const PORT = Number(process.env.PORT || 8000);
const WS_PORT = Number(process.env.WS_PORT || 8001);
const NODE_ENV = process.env.NODE_ENV || 'development';
const LOG_LEVEL = process.env.LOG_LEVEL || 'info';

const ALLOWED_ORIGINS = [
  `http://localhost:${process.env.HTTP_PORT || 80}`,
  `http://localhost:3000`,
  `http://127.0.0.1:${process.env.HTTP_PORT || 80}`,
  process.env.CLIENT_ORIGIN || ''
].filter(Boolean);

// 中间件
app.disable('x-powered-by');
app.use(helmet());
app.use(express.json({ limit: '2mb' }));
app.use(express.urlencoded({ extended: true }));
app.use(cors({ origin: ALLOWED_ORIGINS, credentials: true }));
app.use(morgan(NODE_ENV === 'production' ? 'combined' : 'dev'));

// 健康与就绪探针
app.get('/health', (_req: Request, res: Response) => {
  res.status(200).json({ status: 'ok', service: 'backend', env: NODE_ENV });
});

app.get('/ready', (_req: Request, res: Response) => {
  // 可扩展为真实依赖检查（DB/Cache/MQ/SRS）
  res.status(200).json({ ready: true });
});

// 基础 API
app.get('/api/ping', (_req: Request, res: Response) => {
  res.json({ message: 'pong', time: new Date().toISOString() });
});

// 提供给前端的运行时配置（仅开发用途）
app.get('/api/config', (_req: Request, res: Response) => {
  res.json({
    apiUrl: process.env.PUBLIC_API_URL || `http://localhost:${PORT}`,
    wsUrl: process.env.PUBLIC_WS_URL || `ws://localhost:${WS_PORT}`,
    streamUrl: process.env.PUBLIC_STREAM_URL || `http://localhost:${process.env.HLS_PORT || 8080}`
  });
});

// 启动 HTTP API 服务
const apiServer = http.createServer(app);
apiServer.listen(PORT, () => {
  // eslint-disable-next-line no-console
  console.log(`[backend] HTTP listening on :${PORT} (env=${NODE_ENV}, log=${LOG_LEVEL})`);
  // eslint-disable-next-line no-console
  console.log(`[backend] Allowed origins: ${ALLOWED_ORIGINS.join(', ') || 'none'}`);
});

// 启动 WebSocket 服务（Socket.IO）
const wsServer = http.createServer();
const io = new IOServer(wsServer, {
  cors: { origin: ALLOWED_ORIGINS, methods: ['GET', 'POST'], credentials: true }
});

io.on('connection', (socket) => {
  // eslint-disable-next-line no-console
  console.log(`[ws] client connected: ${socket.id}`);

  socket.on('join_room', (roomId: string) => {
    socket.join(roomId);
    socket.to(roomId).emit('system', { type: 'join', user: socket.id, roomId });
  });

  socket.on('chat_message', (payload: { roomId: string; text: string; user?: string }) => {
    const { roomId, text, user } = payload;
    io.to(roomId).emit('chat_message', {
      roomId,
      text,
      user: user || socket.id,
      ts: Date.now()
    });
  });

  socket.on('leave_room', (roomId: string) => {
    socket.leave(roomId);
    socket.to(roomId).emit('system', { type: 'leave', user: socket.id, roomId });
  });

  socket.on('disconnect', (reason) => {
    // eslint-disable-next-line no-console
    console.log(`[ws] client disconnected: ${socket.id}, reason=${reason}`);
  });
});

wsServer.listen(WS_PORT, () => {
  // eslint-disable-next-line no-console
  console.log(`[ws] Socket.IO listening on :${WS_PORT}`);
});