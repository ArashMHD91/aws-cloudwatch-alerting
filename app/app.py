from flask import Flask
import logging
import sys

app = Flask(__name__)

# Configure logging to stdout (CloudWatch agent will pick this up)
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