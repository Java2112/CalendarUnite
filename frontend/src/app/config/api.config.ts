// ====================================================================
// Configuración dinámica de la URL base para peticiones a la API
// Soporta desarrollo local (ng serve), Nginx/Docker (:8088) y App Móvil Capacitor
// ====================================================================
import { Capacitor } from '@capacitor/core';

const DEFAULT_MOBILE_SERVER_URL = 'http://192.168.56.30:8088';
const SERVER_URL_STORAGE_KEY = 'calendarue_server_url';

export function getMobileServerBaseUrl(): string {
  if (typeof window !== 'undefined' && typeof localStorage !== 'undefined') {
    const customUrl = localStorage.getItem(SERVER_URL_STORAGE_KEY);
    if (customUrl && customUrl.trim()) {
      return customUrl.trim().replace(/\/+$/, '');
    }
  }
  return DEFAULT_MOBILE_SERVER_URL;
}

export function setMobileServerBaseUrl(url: string): void {
  if (typeof window !== 'undefined' && typeof localStorage !== 'undefined') {
    const clean = url.trim().replace(/\/+$/, '');
    if (clean) {
      localStorage.setItem(SERVER_URL_STORAGE_KEY, clean);
    } else {
      localStorage.removeItem(SERVER_URL_STORAGE_KEY);
    }
  }
}

export function getApiUrl(endpoint: string = ''): string {
  const cleanEndpoint = endpoint ? (endpoint.startsWith('/') ? endpoint : `/${endpoint}`) : '';

  if (typeof window !== 'undefined') {
    // 1. Si corre dentro de la app híbrida Capacitor (Android / iOS):
    // Apunta al servidor Frontend Nginx (:8088), que hace reverse proxy de /api hacia el backend
    if (Capacitor.isNativePlatform()) {
      return `${getMobileServerBaseUrl()}/api${cleanEndpoint}`;
    }

    // 2. En desarrollo local con ng serve en el puerto 4200:
    if (window.location.port === '4200') {
      return `http://localhost:4000/api${cleanEndpoint}`;
    }

    // 3. En Docker, Nginx, máquinas virtuales y navegadores móviles en red local:
    return `/api${cleanEndpoint}`;
  }
  return `/api${cleanEndpoint}`;
}

// Retorna la URL normalizada para archivos subidos y reglamentos
export function getUploadsUrl(filePath: string): string {
  if (!filePath) return '';
  const normalized = filePath.replace(/http:\/\/localhost:(3000|4000)/g, '');

  if (typeof window !== 'undefined' && Capacitor.isNativePlatform()) {
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }
    const rel = normalized.startsWith('/') ? normalized : `/${normalized}`;
    return `${getMobileServerBaseUrl()}${rel}`;
  }

  if (filePath.startsWith('http://') || filePath.startsWith('https://')) {
    if (typeof window !== 'undefined' && window.location.port !== '4200') {
      return normalized;
    }
    return filePath;
  }
  return filePath.startsWith('/') ? filePath : `/${filePath}`;
}
