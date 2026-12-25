import cors from 'cors';
import express, { type ErrorRequestHandler } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';

const apiVersion = '/api/v1';

function allowedOrigins(): string[] {
  return (process.env.CLIENT_ORIGIN ?? 'http://localhost:3000')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
}

export function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(
    cors({
      origin: allowedOrigins(),
      credentials: true,
    }),
  );
  app.use(express.json({ limit: '1mb' }));
  app.use(
    rateLimit({
      windowMs: 15 * 60 * 1000,
      limit: 300,
      standardHeaders: 'draft-7',
      legacyHeaders: false,
    }),
  );

  app.get('/health', (_request, response) => {
    response.json({
      status: 'ok',
      service: 'jb-best-logistics-api',
      version: 'v1',
      timestamp: new Date().toISOString(),
    });
  });

  app.get(`${apiVersion}/health`, (_request, response) => {
    response.json({ status: 'ok', version: 'v1' });
  });

  app.use((_request, response) => {
    response.status(404).json({ error: 'Route not found' });
  });

  const errorHandler: ErrorRequestHandler = (error, _request, response, _next) => {
    console.error('Unhandled API error', error);
    response.status(500).json({ error: 'Internal server error' });
  };
  app.use(errorHandler);

  return app;
}

export { apiVersion };
