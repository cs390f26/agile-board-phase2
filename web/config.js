// Where the pages find the Flask API.
// Local development: Flask runs on port 5000.
// Production: scripts/web-upload.sh overwrites this file with the load balancer address before uploading to S3.
const API_BASE = "http://localhost:5000";
