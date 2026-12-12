// Where the pages find the Flask API.
// Local development: Flask runs on FLASK_PORT from .env, 8000.
// Production: scripts/web/web-upload.sh uploads its own config.js with the load balancer address. This file stays as is.
const API_BASE = "http://localhost:8000";
