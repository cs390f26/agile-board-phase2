Agile Board Phase 2
-------------------
![Tests](https://github.com/cs390f26/agile-board-phase2/actions/workflows/RunPytest.yaml/badge.svg)<br>
![Lint](https://github.com/cs390f26/agile-board-phase2/actions/workflows/RunRuff.yaml/badge.svg)<br>

A simple agile board that lets a project manager create tasks, assign them to team members and track progress on a project.

In this phase the app is deployed on AWS. The pages are served from an S3 bucket, the Flask API runs on EC2 instances in an Auto Scaling group behind an Application Load Balancer, and the data is stored in Amazon RDS PostgreSQL. On a laptop the same code runs with a local static server, Flask and Postgres.

* [Development](docs/development.md) - How to set up and run the pages and the API on your laptop, and how to load or reset data.
* [Deploy](docs/deploy.md) - How to create and delete the API stack and the website bucket on AWS.
* [API](docs/open-api.yaml) - Describes the HTTP contract between the web browser (client) and the Flask API (server).
* [Pages](ui) - The HTML, CSS and JavaScript pages that get uploaded to the S3 bucket.
* [Agile Board AWS architecture](docs/agile-board-aws-architecture.png) - Aws Diagram
* [Team Workflows](docs/workflows.md) - Describes our GitHub workflows and team strategies for managing them.

Contributors
------------
* Jamell Alvarez
* Anthony Dayoub
* William Kerr
