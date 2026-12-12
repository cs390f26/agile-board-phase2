Deploy
-------------
This document explains how to deploy the Agile Board Web App to AWS. There are two separate parts:

- The API stack: a CloudFormation stack (`deploy/template.yaml`) with the load balancer, Auto Scaling group, instances, database, security groups and network.
- The website bucket: an S3 bucket that serves the pages. It is created, uploaded and deleted by its own scripts.

The website bucket is separate from the API stack. Deleting the stack does not delete the bucket, and deleting the bucket does not touch the stack.

1) Add AWS credentials
   - Copy your credentials from the Learner Lab (AWS Details) into `~/.aws/credentials`.
   - They expire when the lab session ends, so copy them again at the start of each session.
2) Create the API stack
   - Run `scripts/api/api-up.sh` from the root of the repo.
   - The first time takes about 10 to 15 minutes, mostly for the database.
   - When it finishes it prints the load balancer address. Wait a few more minutes for the first instance to start, until `http://<load balancer address>/health` returns `{"status":"ok"}`.
3) Create the website bucket
   - Run `scripts/web/web-create.sh`.
   - Only needed once. If the bucket already exists, skip this step.
4) Upload the pages
   - Run `scripts/web/web-upload.sh`. It writes `config.js` with the load balancer address and uploads the pages from `ui/`.
   - It prints the website address. Open it in your browser.
   - Run it again whenever you change the pages, or after creating a new API stack, since the load balancer address changes.
5) Load demo data (optional)
   - Run `scripts/api/api-seed.sh` to add 3 engineers and 12 tasks through the API. It skips seeding if anyone is already in the database.
6) Delete everything
   - Run `scripts/web/web-delete.sh` to empty and delete the website bucket.
   - Run `scripts/api/api-down.sh` to delete the API stack. It waits until everything is gone, about 5 to 10 minutes. This also deletes the database and all of its data.
   - The two can run in either order.

The API stack has to exist before step 5, because `web-upload.sh` reads the load balancer address from it. Step 4 can run any time.

## Dev and prod
- Every script takes a stage, `dev` or `prod`. With no stage it uses `dev`.
  - `scripts/api/api-up.sh` deploys dev.
  - `scripts/api/api-up.sh prod` deploys prod.
- Each stage is a complete, separate copy with its own names, so both can run at the same time:

  | | dev | prod |
  |---|---|---|
  | API stack | agile-board-dev | agile-board-prod |
  | Website bucket | agile-board-web-dev-(account id) | agile-board-web-prod-(account id) |
  | VPC | agile-board-dev-vpc | agile-board-prod-vpc |
  | Database | agile-board-dev-db | agile-board-prod-db |

- Pass the same stage to every script. For example, to bring up and tear down prod:
  ```bash
  scripts/api/api-up.sh prod
  scripts/web/web-create.sh prod
  scripts/web/web-upload.sh prod
  scripts/web/web-delete.sh prod
  scripts/api/api-down.sh prod
  ```
- Both stages run the same code with the same settings. The stage only changes the names.
- The laptop and AWS also run the same code without edits:
  - The API reads `DB_URL` from `.env` on your laptop. In AWS, userdata sets `DB_SECRET_ID` instead, and the API reads the database username and password from Secrets Manager.
  - `ui/config.js` points at the local API. `web-upload.sh` replaces it in the bucket with the load balancer address, so the file in the repo never changes.


## What each script does

| Script | What it does |
|---|---|
| `scripts/api/api-up.sh` | Creates or updates the `agile-board-<stage>` stack from `deploy/template.yaml`, then prints the load balancer address. |
| `scripts/api/api-down.sh` | Deletes the stack and waits until every resource in it is gone. |
| `scripts/api/api-seed.sh` | Sends the demo data to the API through the load balancer. Creates nothing in AWS. |
| `scripts/web/web-create.sh` | Creates the bucket, turns on static website hosting, and adds a policy so anyone can read the pages. |
| `scripts/web/web-upload.sh` | Reads the load balancer address from the stack, uploads `ui/`, and writes `config.js` pointing at the API. |
| `scripts/web/web-delete.sh` | Empties and deletes the bucket. |

## What the API stack creates
`api-up.sh` creates all of this in one stack, and `api-down.sh` deletes all of it:

- Network: its own VPC. The load balancer and the instances sit in public subnets, and the database sits in private subnets that can't be reached from the internet.
- Security groups: each layer only accepts traffic from the layer in front of it. The internet can reach the load balancer, the load balancer can reach the instances, and the instances can reach the database.
- Database: a managed RDS PostgreSQL database. RDS creates its password and stores it in Secrets Manager, and the API reads it from there when it starts.
- API: EC2 instances in an Auto Scaling group behind an Application Load Balancer. The load balancer only sends traffic to instances that pass the health check, and the group adds or removes instances (1 to 3) as CPU load changes.


## Commands For Checking The Deployment
   - `curl http://<load balancer address>/health` - Check the API can reach the database.
   - CloudFormation console, the stack's Events tab - Find out why a create or delete failed (look for the first CREATE_FAILED).
   
