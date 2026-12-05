Deploy EC2
-------------
This document explains how to deploy the Agile Board Web App to an EC2 instance. The database user and password are stored in AWS Secrets Manager, and the instance reads them when it starts.

1) Add AWS credentials
   - Copy your credentials from the Learner Lab (AWS Details) into `~/.aws/credentials`.
2) Fill in the EC2 section of your env file
   - The full `.env` file is shown in [Deploy Local](deploy-local.md). These are the lines used for EC2, replace each CHANGEME with your own value:
     ```dotenv
     # EC2 Database credentials
     EC2_DB_USER=CHANGEME      
     EC2_DB_PASSWORD=CHANGEME               
     USER_SECRET_NAME=CHANGEME 
     PASSWORD_SECRET_NAME=CHANGEME 
     ```
   - Use only letters, numbers and underscores in the user and password, since they go inside the database URL.
   - The secret names can be anything you like. They are just labels for the secrets in AWS.
3) Set the secret names in the userdata script
   - Replace both CHANGEME values at the top of `deploy/userdata.sh` with the same secret names you put in your `.env`.
   - The instance can't see your `.env`, so the names have to be written in the userdata script too.
4) Create the secrets (only once)
   - Run `scripts/create-secret-ec2.sh` to save your EC2 database user and password in AWS Secrets Manager.
   - Running it again says the secrets already exist, that is fine.
5) Run the up script
   - Run `scripts/up-ec2.sh` to create the security group and launch the instance with `deploy/userdata.sh`.
   - The script prints the address. Wait a few minutes, then open it in your browser.
6) Delete the stack
   - Run `scripts/delete-stack-ec2.sh` to terminate the instance and delete the security group. Your secrets are kept.
   - Run this before running `scripts/up-ec2.sh` again, otherwise you will have two instances running.

## Manual Deployment
1) Create the secrets
   - Run `scripts/create-secret-ec2.sh`, or create them in the console under Secrets Manager.
   - In the console choose Store a new secret, then Other type of secret.
   - Switch to the Plaintext tab and enter only the value (for example `app_user`), not key/value.
   - Name it the same as `USER_SECRET_NAME`, then repeat for the password with `PASSWORD_SECRET_NAME`.
2) Launch an EC2 instance
   - Go to EC2 in the AWS console and choose Launch instance.
   - Name `agile_board`, image Amazon Linux 2023, instance type t3.micro, key pair vockey.
   - Security group: allow SSH (port 22) and HTTP (port 80).
   - Under Advanced details, set IAM instance profile to `LabInstanceProfile`. Without it the instance can't read the secrets.
   - Under Advanced details, paste the contents of `deploy/userdata.sh` into User data.
3) Open the app
   - Wait a few minutes, then open the instance's public IPv4 address in your browser.

## Commands For Checking The Instance
   - `ssh -i labsuser.pem ec2-user@<ip>` - SSH into the instance.
   - `curl -I http://localhost` - Check the app is answering.
   - `sudo systemctl status agile_board.service` - Check the status of the app service.
   - `sudo cat /var/log/cloud-init-output.log` - See what the userdata script did, if the app didn't start.

## Commands For Postgresql
   - `sudo -u postgres psql` - Connect to the postgresql database on the instance.
   - `\l` - List all databases.
   - `\c agile_board` - Connect to the app database.
   - `\dt` - List all tables in the current database (must be connected to a database).
   - `\q` - Exit the postgresql command line interface.