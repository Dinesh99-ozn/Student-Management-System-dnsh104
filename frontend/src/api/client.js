// Axios clients for the Student Management microservices.
// Each client points to one backend service and automatically
// attaches the logged-in user's JWT token.

import axios from 'axios';

// Local Docker/production API base path. Nginx proxies /api/* to the
// correct backend service (see frontend/nginx.conf), so all three
// clients share the same "/api" base path.
const AUTH_URL = import.meta.env.VITE_AUTH_API_URL || '/api';
const STUDENT_URL = import.meta.env.VITE_STUDENT_API_URL || '/api';
const ACADEMIC_URL = import.meta.env.VITE_ACADEMIC_API_URL || '/api';

function createClient(baseURL) {
  const instance = axios.create({
    baseURL,
    headers: {
      'Content-Type': 'application/json',
    },
  });

  // Attach JWT token to protected API requests.
  instance.interceptors.request.use((config) => {
    const token = localStorage.getItem('token');

    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }

    return config;
  });

  return instance;
}

export const authApi = createClient(AUTH_URL);
export const studentApi = createClient(STUDENT_URL);
export const academicApi = createClient(ACADEMIC_URL);