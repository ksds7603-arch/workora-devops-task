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

## What is not here yet

- No `Dockerfile`, `.dockerignore` or `compose.yaml` (Task 3)
- No release workflow (Task 4)
- No Kubernetes or Terraform files (Tasks 5 and 6)

You write these yourself. Never commit passwords, tokens or a real `.env` file.
