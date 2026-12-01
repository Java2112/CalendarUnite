import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'co.edu.uniempresarial.calendarue',
  appName: 'CalendarUE',
  webDir: 'dist/CalendarUnite/browser',
  server: {
    androidScheme: 'http',
    cleartext: true
  },
  android: {
    allowMixedContent: true
  }
};

export default config;
