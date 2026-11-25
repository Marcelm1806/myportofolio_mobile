/// Android Emulator's alias for the host. Override for Chrome or a device.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);
