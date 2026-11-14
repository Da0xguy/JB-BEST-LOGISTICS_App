const API_BASE_URL = (
  import.meta.env.VITE_API_URL || 'https://jb-best-logistics-r769.onrender.com'
).replace(/\/$/, '');

export interface ApiUser {
  id: string;
  email: string;
  name: string;
  role: 'customer' | 'rider' | 'warehouse' | 'warehouse_staff' | 'admin';
  status: string;
  branchId?: string;
}

export interface LoginResponse {
  user: ApiUser;
  token: string;
}

const tokenKey = 'jb_best_auth_token';

export const api = {
  get token() {
    return window.localStorage.getItem(tokenKey);
  },

  clearToken() {
    window.localStorage.removeItem(tokenKey);
  },

  async login(email: string, password: string): Promise<LoginResponse> {
    return request<LoginResponse>('/api/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email: email.trim(), password }),
    }).then((result) => {
      window.localStorage.setItem(tokenKey, result.token);
      return result;
    });
  },

  async currentUser(): Promise<ApiUser> {
    const result = await request<{ user: ApiUser }>('/api/auth/me', {
      authenticated: true,
    });
    return result.user;
  },

  register(email: string, name: string, password: string) {
    return request<{ message: string }>('/api/auth/register', {
      method: 'POST',
      body: JSON.stringify({ email: email.trim(), name: name.trim(), password }),
    });
  },

  verifyRegistration(email: string, code: string) {
    return request<LoginResponse>('/api/auth/register/verify', {
      method: 'POST',
      body: JSON.stringify({ email: email.trim(), code: code.trim() }),
    }).then((result) => {
      window.localStorage.setItem(tokenKey, result.token);
      return result;
    });
  },
};

async function request<T>(
  path: string,
  options: RequestInit & { authenticated?: boolean } = {},
): Promise<T> {
  const { authenticated, ...fetchOptions } = options;
  const headers = new Headers(fetchOptions.headers);
  headers.set('Content-Type', 'application/json');

  if (authenticated) {
    const token = api.token;
    if (!token) throw new Error('Authentication required');
    headers.set('Authorization', `Bearer ${token}`);
  }

  const response = await fetch(`${API_BASE_URL}${path}`, {
    ...fetchOptions,
    headers,
  });
  const body = await response.json().catch(() => null);

  if (!response.ok) {
    throw new Error(
      typeof body?.error === 'string'
        ? body.error
        : `Request failed (${response.status})`,
    );
  }

  return body as T;
}
