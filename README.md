# Popeye

Docker/Docker Compose project (Epitech DevOps, 2nd year): containerise and orchestrate a small multi-service voting application. Solo work, 26 February – 8 March 2024.

Epitech students: this repository is a portfolio piece. Do not copy it for your own submission.

![Poll page](docs/screenshots/poll.png) ![Results page](docs/screenshots/results.png)

## Architecture

```
browser ──> poll (Python/Flask, :5000) ──> redis <── worker (Java/Maven) ──> db (PostgreSQL) <── result (Node.js, :5001) <── browser
```

| Service | Role | Image |
|---|---|---|
| poll | vote page; pushes each vote to Redis | built from `poll/Dockerfile` (python) |
| redis | queue of pending votes | `redis:7` |
| worker | moves votes from Redis to PostgreSQL | multi-stage build (Maven + Temurin 21 JRE) |
| db | stores votes (`schema.sql` loaded at init, healthcheck with `pg_isready`) | `postgres:16` |
| result | live results page | built from `result/Dockerfile` (node:20-alpine) |

## What is mine, and what was replaced

My work, published as submitted: the three Dockerfiles and `docker-compose.yml` (three isolated networks `poll-tier` / `back-tier` / `result-tier`, a named volume for the database, `depends_on` ordering, `restart: always`, a database healthcheck).

The application code of the three services was provided by the school for the exercise, so it is **not published here**: it was removed from the whole git history. To keep the stack runnable, it is replaced by small stand-ins written for this portfolio copy, with the same roles and the same environment variables: `poll/app.py`, `worker/` (Java, `pom.xml` + `Worker.java`), `result/server.js`, their dependency files, and `schema.sql`. The stand-in pages look nothing like the original ones; the screenshots above show the stand-ins.

## Run

```bash
docker compose up --build
# vote:    http://localhost:5000
# results: http://localhost:5001   (JSON: /api/results)
```

## Test

```bash
tests/smoke.sh
```

Builds and starts the stack, checks that both pages answer, sends three votes through the poll page and checks that the worker moved them into PostgreSQL and that the result page counts them.

Status (Dec. 2026): `tests/smoke.sh` passes with Docker Compose: both pages answer, the three votes reach PostgreSQL (3 rows) and the result page reports `{"a":2,"b":1}`. The run was done on a build machine whose internet access goes through a proxy, so that copy only added proxy settings to the Dockerfiles for the downloads (Maven, pip, npm); the Dockerfiles in this repository are unchanged. The stand-ins were also run outside Docker: a voter who votes again replaces their vote, and an unknown option is rejected (400).

## Assignment (summary)

Containerise a simple web poll application whose code is provided: a Flask web app (poll) pushing votes to a Redis queue, a Java worker moving them to PostgreSQL, and a Node.js result page. Three images: poll on an official Python image, serving on port 80 with `flask run`; result on an official Node 20 Alpine image on port 80, with `node_modules` excluded from the build context; worker as a multi-stage build (`maven:3.9.6-eclipse-temurin-21-alpine` named `builder`, then `eclipse-temurin:21-jre-alpine`). No `ENTRYPOINT`, and environment variables set in Compose rather than in Dockerfiles. A Compose file with five services (poll on host port 5000, Redis 7 with port 6379 open, worker, PostgreSQL 16 with its schema created on first start, result on host port 5001), three networks (`poll-tier`, `result-tier`, `back-tier`, no links), one named volume `db-data`, databases started first, containers restarting on failure, and no password committed to the repository (`POSTGRES_PASSWORD` must be passed another way). Evaluation is by automated analysis of the Dockerfiles and the Compose file.

Compared with my Dockerfiles and Compose file: images, networks, volume, service ports, restart policy and no `ENTRYPOINT` follow the subject. Differences I can see: Redis uses `expose` for 6379 instead of publishing the port, and `POSTGRES_PASSWORD` is the placeholder `PWD` written in the Compose file, which the subject forbids for a real password.

## Known limitations (kept as submitted)

- Database credentials (`USER` / `PWD`) are placeholders written in `docker-compose.yml`, not secrets handling; use env files or Docker secrets for anything real.
- `result/Dockerfile` has a `WORKDIR` pointing at my school workstation path.
- `depends_on` only orders start-up (only `db` has a healthcheck, and the condition is not used), so services rely on `restart: always` to recover if a dependency is not ready. The stand-in worker also retries its connections every second.
- The Compose `version` key is obsolete in recent Docker Compose.
