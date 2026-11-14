import 'dotenv/config';
import http from 'node:http';
import { Server as SocketServer } from 'socket.io';
import { createApp } from './app';

const port = Number(process.env.PORT ?? 4000);
const app = createApp();
const httpServer = http.createServer(app);

const io = new SocketServer(httpServer, {
  cors: {
    origin: (process.env.CLIENT_ORIGIN ?? 'http://localhost:3000')
      .split(',')
      .map((origin) => origin.trim())
      .filter(Boolean),
    credentials: true,
  },
});

io.on('connection', (socket) => {
  socket.on('shipment:join', (trackingNumber: unknown) => {
    if (typeof trackingNumber !== 'string' || !/^[A-Z0-9-]{3,64}$/i.test(trackingNumber)) {
      return;
    }
    socket.join(`shipment:${trackingNumber.toUpperCase()}`);
  });
});

httpServer.listen(port, () => {
  console.log(`JB & Best Logistics API listening on port ${port}`);
});

export { app, httpServer, io };
