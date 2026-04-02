import boto3
import json
import base64
import gzip
import os

sns = boto3.client('sns')
SNS_TOPIC_ARN = os.environ['SNS_TOPIC_ARN']

def lambda_handler(event, context):
    # Decode the CloudWatch log data
    compressed = base64.b64decode(event['awslogs']['data'])
    raw = gzip.decompress(compressed)
    payload = json.loads(raw)

    log_group = payload['logGroup']
    log_stream = payload['logStream']

    for log_event in payload['logEvents']:
        message = log_event['message']

        if 'ERROR' in message:
            sns.publish(
                TopicArn=SNS_TOPIC_ARN,
                Subject='🚨 Flask App Error Detected',
                Message=f"ERROR detected in log stream!\n\nLog Group: {log_group}\nLog Stream: {log_stream}\n\nMessage:\n{message}"
            )
            print(f"Alert sent for: {message}")

    return {"statusCode": 200}