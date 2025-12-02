// Environment configuration for production
// Uses the host's IP address dynamically for API calls

export const environment = {
  production: true,
  // Use the same host as the frontend, but proxy through /api
  // HAProxy will route /api requests to the backend load balancer
  get apiUrl(): string {
    // Get the current hostname and port (e.g., 192.168.1.5:8080 or proyectosd.com)
    const protocol = window.location.protocol;
    const hostname = window.location.hostname;
    const port = window.location.port;
    const baseUrl = port ? `${protocol}//${hostname}:${port}` : `${protocol}//${hostname}`;
    // All API requests go through /api prefix which HAProxy routes to backend
    return `${baseUrl}/api`;
  }
};
