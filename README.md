# AWS Centralized Logging & Alerting with CloudWatch + Lambda + SNS

A real-world DevOps project that builds a **centralized logging and alerting pipeline** on AWS using Terraform. When your application logs an error, you get an email alert — automatically.

---

## 🏗️ Architecture

```
Flask App (EC2)
      ↓
CloudWatch Agent (collects logs)
      ↓
CloudWatch Log Group
      ↓
Subscription Filter (watches for "ERROR")
      ↓
Lambda Function (processes log & sends alert)
      ↓
SNS Topic → Email Alert 📧
```

---

## 🛠️ Stack

| Service | Role |
|---|---|
| EC2 | Hosts the Flask app |
| CloudWatch Logs | Collects and stores logs |
| CloudWatch Subscription Filter | Triggers Lambda on ERROR logs |
| Lambda | Processes logs and publishes alerts |
| SNS | Sends email notifications |
| IAM | Least-privilege roles and policies |
| Terraform | All infrastructure as code |

---

## ✅ Prerequisites

Before you start, make sure you have:

- [Terraform](https://developer.hashicorp.com/terraform/install) installed
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) installed and configured (`aws configure`)
- An AWS account with sufficient permissions
- An email address to receive alerts

---

## 📁 Project Structure

```
aws-cloudwatch-alerting/
├── app/
│   ├── app.py               # Flask application
│   └── requirements.txt     # Python dependencies
└── terraform/
    ├── main.tf              # All AWS resources
    ├── variables.tf         # Input variables
    ├── outputs.tf           # Output values
    ├── user_data.sh         # EC2 startup script
    └── lambda/
        └── log_alert.py     # Lambda function code
```

---

## 🚀 Step-by-Step Guide

### Step 1: Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/aws-cloudwatch-alerting.git
cd aws-cloudwatch-alerting
```

---

### Step 2: Review the Flask App

The Flask app at `app/app.py` exposes three endpoints:

| Endpoint | Log Level | Purpose |
|---|---|---|
| `/` | INFO | Normal traffic |
| `/warn` | WARNING | Suspicious activity |
| `/error` | ERROR | Triggers alert |

The app writes logs to both stdout and a log file (`/home/ec2-user/app/flask.log`), which the CloudWatch Agent picks up.

---

### Step 3: Initialize Terraform

```bash
cd terraform
terraform init
```

You should see:
```
Terraform has been successfully initialized!
```

---

### Step 4: Preview the Infrastructure

```bash
terraform plan
```

Terraform will prompt you for your `alert_email`. Enter the email address where you want to receive alerts.

You should see **~18 resources** to be created including: VPC, Subnet, Internet Gateway, Route Table, Security Group, IAM Roles, EC2, CloudWatch Log Group, Subscription Filter, Lambda, and SNS.

---

### Step 5: Deploy

```bash
terraform apply
```

Enter your email again when prompted, then type `yes` to confirm.

After a successful apply, you'll see:

```
ec2_public_ip  = "X.X.X.X"
log_group_name = "cloudwatch-alerting"
sns_topic_arn  = "arn:aws:sns:eu-central-1:XXXX:cloudwatch-alerting-alerts"
```

---

### Step 6: Fix Lambda Permission (Important!)

Due to a known AWS propagation issue, the Lambda permission needs to be set manually with a region-specific principal. Run the following commands:

**Remove the existing permission:**
```bash
aws lambda remove-permission \
  --function-name cloudwatch-alerting-log-alert \
  --statement-id AllowCloudWatchLogs \
  --region eu-central-1
```

**Add it back with the correct region-specific principal:**
```bash
aws lambda add-permission \
  --function-name cloudwatch-alerting-log-alert \
  --statement-id AllowCloudWatchLogs \
  --action lambda:InvokeFunction \
  --principal logs.eu-central-1.amazonaws.com \
  --source-arn "arn:aws:logs:eu-central-1:$(aws sts get-caller-identity --query Account --output text):log-group:cloudwatch-alerting:*" \
  --region eu-central-1
```

> ⚠️ If you are deploying in a different region, replace `eu-central-1` with your region in both commands and in `variables.tf`.

Then run `terraform apply` again to create the subscription filter:

```bash
terraform apply
```

---

### Step 7: Confirm Your Email Subscription

Check your inbox for an email from AWS with subject:
**"AWS Notification - Subscription Confirmation"**

Click **"Confirm subscription"** — alerts won't be delivered until you do this.

---

### Step 8: Wait for EC2 to Boot

The EC2 `user_data` script installs Python, Flask, and the CloudWatch Agent automatically on first boot. This takes about **2 minutes**.

---

### Step 9: Test the Pipeline

**Check the app is running:**
```bash
curl http://YOUR_EC2_PUBLIC_IP:5000/
# Expected: OK
```

**Trigger an ERROR log:**
```bash
curl http://YOUR_EC2_PUBLIC_IP:5000/error
# Expected: Error logged
```

Hit `/error` a few times, then **wait 1-2 minutes**. You should receive an email alert:

```
Subject: 🚨 Flask App Error Detected

ERROR detected in log stream!

Log Group: cloudwatch-alerting
Log Stream: i-XXXXXXXXXXXXXXXXX

Message:
2025-01-01 12:00:00 ERROR ERROR: Something went wrong on /error endpoint
```

---

## 🔍 How It Works

1. **Flask app** logs errors to `/home/ec2-user/app/flask.log`
2. **CloudWatch Agent** on EC2 ships those logs to the `cloudwatch-alerting` log group
3. **Subscription Filter** watches the log group for lines containing `ERROR`
4. When matched, it **invokes the Lambda function** with the log data
5. **Lambda** decodes the compressed log payload, finds the ERROR message, and publishes to SNS
6. **SNS** delivers the alert to your email

---

## 🧹 Cleanup

To avoid ongoing AWS charges, destroy all resources when done:

```bash
terraform destroy
```

Type `yes` to confirm. This removes all resources created by this project.

---

## 📌 Notes

- Default region is `eu-central-1` (Frankfurt) — change in `variables.tf` if needed
- EC2 instance type is `t3.micro` (free tier eligible in most accounts)
- CloudWatch log retention is set to 7 days to minimize storage costs
- Lambda only alerts on `ERROR` level — you can change the `filter_pattern` in `main.tf` to match `WARNING` or any custom string

---

## 👤 Author

Built by [Arash](https://github.com/ArashMHD91) as part of a real-world AWS DevOps portfolio.