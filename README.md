![CI](https://github.com/ksds7603-arch/workora-devops-task/actions/workflows/ci.yml/badge.svg)

# Notes app: Workora DevOps starter

A small Python web app for Workora DevOps Tasks 1 to 6. It keeps short notes and counts visits.
It is made up for practice.

## Run it on your computer

You need Python 3.10 or newer.

```
python -m venv .venv
.venv\Scripts\activate            (Windows)
source .venv/bin/activate         (Mac or Linux)
pip install -r requirements.txt -r requirements-dev.txt
python app.py
```

Then open http://localhost:8000

## Check it

```
pytest
flake8
```

Both should pass before you change anything.

## Routes

| Route | What it does |
|---|---|
| `GET /` | Home page |
| `GET /health` | Returns `{"status": "ok"}` and whether Redis is connected |
| `GET /version` | Returns the release number from `APP_VERSION` |
| `GET /visits` | Adds one to the visit counter and shows it |
| `GET /api/notes` | Lists all notes |
| `POST /api/notes` | Adds a note: `{"text": "Buy milk"}` (1 to 200 characters) |
| `GET /api/notes/<id>` | Shows one note |
| `DELETE /api/notes/<id>` | Deletes a note |

Try it from a second terminal:

```
curl -X POST -H "Content-Type: application/json" -d "{\"text\": \"Buy milk\"}" http://localhost:8000/api/notes
curl http://localhost:8000/api/notes
```

Notes are kept in memory, so they disappear when the app restarts. That is on purpose: the
visit counter is the part you make permanent with Redis in Task 3.

## Settings

The app reads its settings from environment variables:

| Variable | Default | Used for |
|---|---|---|
| `PORT` | `8000` | The port the app listens on |
| `APP_VERSION` | `dev` | The release number shown on `/version` (Task 4) |
| `REDIS_URL` | not set | For example `redis://redis:6379/0`. Without it, visits are counted in memory (Task 3) |

## Continuous integration

Continuous integration (CI) means every change is checked automatically in a clean environment before it reaches `main`. Instead of relying on someone remembering to run tests on their own computer, GitHub Actions runs the same checks on every change.

Every push to `main` and every pull request targeting `main` runs the workflow in [`.github/workflows/ci.yml`](.github/workflows/ci.yml). It can also be triggered manually from the Actions tab via `workflow_dispatch`. The job runs with minimum permissions (`contents: read`) so it can only read the repository.

### What each step does

| Step | What it does, in plain words | Why it is there |
|---|---|---|
| `on: push` and `pull_request` | Starts the workflow whenever code is pushed to `main` or a pull request targets `main` (`workflow_dispatch` also allows manual runs) | Checks changes automatically before and after merging |
| `runs-on: ubuntu-latest` | GitHub starts a fresh temporary Linux computer for the job and discards it afterward | Guarantees every run starts clean, proving the repository contains everything it needs |
| Check out the code (`actions/checkout@v7`) | Copies the repository at the commit being checked onto the runner | The runner starts empty, so without this step there is no code to test |
| Set up Python (`actions/setup-python@v7`) | Installs Python `3.13` and caches pip downloads keyed on `requirements*.txt` | Creates a consistent Python environment and speeds up later runs by reusing downloaded packages |
| Install the packages | Runs `python -m pip install -r requirements.txt -r requirements-dev.txt` | Installs both runtime dependencies (Flask, Redis) and development tools (`pytest`, `flake8`) |
| Check the code style with flake8 | Runs `flake8` using the rules in `.flake8` | Catches syntax issues, unused imports, and PEP 8 formatting problems |
| Run the tests with pytest | Runs `python -m pytest` using the settings in `pytest.ini` | Verifies the app routes and behavior still work and detects regressions |

### A failing run, then a passing run

- Pull request that broke a test on purpose: [PR #3 — `test: demonstrate failing note length check`](https://github.com/ksds7603-arch/workora-devops-task/pull/3)
- The failed run (`ab82623`): [GitHub Actions failed run](https://github.com/ksds7603-arch/workora-devops-task/actions/runs/53004291277/job/164118000630?pr=3)
- The passing run after the fix (`49b86dd`): [GitHub Actions passing run](https://github.com/ksds7603-arch/workora-devops-task/actions/runs/53005268827/job/164121252765?pr=3)

In PR #3, `MAX_NOTE_LENGTH` in `app.py` was temporarily lowered from `200` to `100`. GitHub Actions ran `pytest` and caught the regression immediately: `tests/test_app.py::test_a_200_character_note_is_accepted` failed with `AssertionError: assert 400 == 201` (`1 failed, 10 passed`). Restoring `MAX_NOTE_LENGTH = 200` in the same pull request turned the check green again (`11 passed`).

![Failing CI check log](docs/ci-failing-check.png)

![PR #3 showing failed commit and passing fix](docs/pr3-failed-and-passed.png)

![Passing CI check run](docs/ci-passing-check.png)

### The required check

The `protect-main` ruleset on `main` requires the `test` status check to pass before merging. Any pull request whose `flake8` or `pytest` check fails is blocked from being merged until the underlying issue is fixed and the check turns green.

## Run it with Docker Compose

The app and Redis each run in their own container.
The `app` container serves the Flask notes API on port `8000`, and the `redis` container stores the persistent visit counter on port `6379` (not published outside the Compose network).
Compose places both services on the same network, so the app reaches Redis using the service name `redis` via `REDIS_URL=redis://redis:6379/0`.

### Before the first run

```bash
cp .env.example .env
```

`.env` holds your local runtime settings (and real secrets in production apps), so it is listed in `.gitignore` and `.dockerignore` and must never be committed to Git or baked into a Docker image.

### Commands

| Command | What it does |
|---|---|
| `docker compose up --build -d` | Builds the `app` image from the `Dockerfile` and starts both `app` and `redis` containers in the background. |
| `docker compose ps` | Lists the running Compose containers along with their state, ports, and health check status. |
| `docker compose logs app` | Prints the logs from the `app` container (add `-f` to follow new log lines in real time). |
| `docker compose down` | Stops and removes the containers and the Compose network, while keeping named volumes like `redis-data`. |
| `docker compose down --volumes` | Stops and removes the containers, network, and named volumes (`redis-data`), wiping stored Redis data. |

### Settings

| Setting | Example value | What it is for |
|---|---|---|
| `REDIS_URL` | `redis://redis:6379/0` | Connection URL telling the app where to reach Redis (`redis` is the Compose service name, `6379` is the port, `0` is the DB index). |
| `APP_VERSION` | `dev` | Release/version string returned by `GET /version` and displayed on the home page. |

### Health checks and start order

- **`redis` health check**: runs `redis-cli ping` every `5s` (timeout `3s`, retries `5`) to confirm Redis replies with `PONG` and is ready to accept connections.
- **`app` health check**: runs a short Python `urllib.request.urlopen("http://localhost:8000/health", timeout=2)` check every `10s` (timeout `3s`, retries `3`, start period `10s`) because `python:3.13-slim` does not include `curl`.
- **`depends_on` with `condition: service_healthy`**: tells Compose to wait until the `redis` container passes its health check before starting the `app` container.

<!-- TODO: Replace with your screenshot of `docker compose ps` showing both services healthy -->
![docker compose ps showing both app and redis healthy](docs/compose-ps-healthy.png)

### The visit counter survives a restart

1. After a few visits to `http://localhost:8000/visits`:
   <!-- TODO: Replace with your screenshot showing visits counted in redis (e.g. visits: 3) -->
   ![Visits before restart](docs/visits-before-restart.png)

2. After `docker compose down` and `docker compose up -d`: the count continues from where it left off.
   <!-- TODO: Replace with your screenshot showing visits continuing after down/up (e.g. visits: 4) -->
   ![Visits after down and up](docs/visits-after-down-up.png)

3. After `docker compose down --volumes` and `docker compose up -d`: the count starts again from `1`.
   <!-- TODO: Replace with your screenshot showing visits reset to 1 after down --volumes -->
   ![Visits after down --volumes](docs/visits-after-down-volumes.png)

The visit counter survived the first restart because `docker compose down` removes containers and networks but leaves the named volume `redis-data` intact (mounted at `/data` in the Redis container). It reset after `docker compose down --volumes` because `--volumes` deletes the `redis-data` volume along with its saved data.

### The image

Build and verify the image:

```bash
docker build -t notes-app .
docker run --rm notes-app whoami
docker image ls notes-app
```

- Expected `whoami` output: `appuser`
- Image size (`docker image ls notes-app`): `<!-- TODO: paste size after building locally -->`

The app does not run as `root` because running as an ordinary user (`appuser`) limits the damage if a vulnerability in the application is ever exploited.

## What is not here yet

- No release workflow (Task 4)
- No Kubernetes or Terraform files (Tasks 5 and 6)

You write these yourself. Never commit passwords, tokens or a real `.env` file.
