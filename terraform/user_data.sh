#!/bin/bash
yum update -y
yum install -y python3 python3-pip

# Install CloudWatch Agent
yum install -y amazon-cloudwatch-agent

# Create app directory
mkdir -p /home/ec2-user/app

# Write Flask app
cat > /home/ec2-user/app/app.py << 'EOF'
from flask import Flask
import logging
import sys

app = Flask(__name__)

logging.basicConfig(
    stream=sys.stdout,
    level=logging.INFO,
    format='%(asctime)s %(levelname)s %(message)s'
)
logger = logging.getLogger(__name__)

@app.route('/')
def home():
    logger.info("Home endpoint hit")
    return "OK", 200

@app.route('/error')
def error():
    logger.error("ERROR: Something went wrong on /error endpoint")
    return "Error logged", 500

@app.route('/warn')
def warn():
    logger.warning("WARNING: Suspicious activity on /warn endpoint")
    return "Warning logged", 200

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
EOF

# Install Flask
pip3 install flask

# Configure CloudWatch Agent to capture Flask logs
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'EOF'
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/home/ec2-user/app/flask.log",
            "log_group_name": "cloudwatch-alerting",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOF

# Update Flask app to also write to log file
cat > /home/ec2-user/app/app.py << 'EOF'
from flask import Flask
import logging
import sys

app = Flask(__name__)

handlers = [
    logging.StreamHandler(sys.stdout),
    logging.FileHandler("/home/ec2-user/app/flask.log")
]

logging.basicConfig(
    handlers=handlers,
    level=logging.INFO,
    format='%(asctime)s %(levelname)s %(message)s'
)
logger = logging.getLogger(__name__)

@app.route('/')
def home():
    logger.info("Home endpoint hit")
    return "OK", 200

@app.route('/error')
def error():
    logger.error("ERROR: Something went wrong on /error endpoint")
    return "Error logged", 500

@app.route('/warn')
def warn():
    logger.warning("WARNING: Suspicious activity on /warn endpoint")
    return "Warning logged", 200

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
EOF

# Start CloudWatch Agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s

# Start Flask app
cd /home/ec2-user/app
nohup python3 app.py > flask.log 2>&1 &