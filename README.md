# New Relic AI Monitoring Demo – Application

Source code of the three microservices used in the *Monitoring with New Relic AI* assignment.
Kubernetes deployment lives in the
[deployment repository](https://github.com/tailetan/newrelic-ai-monitoring-deployment).

| Folder | Service | Tech | New Relic |
|---|---|---|---|
| `dotnet/` | **backend-api**: user CRUD REST API, `/health`, error-simulation endpoints | .NET 8, EF Core, PostgreSQL | .NET agent (profiler) – APM, logs in context, distributed tracing |
| `react-crud-app/` | **frontend**: user management UI and the **Ask AI Chatbot** page; Node.js server proxies `/api/*` | React 17, Express | Node.js agent – APM, distributed tracing |
| `python/` | **ai-chatbot**: `POST /chat` → LLM through the OpenAI client (Ollama or OpenAI) | Flask, openai 1.x | Python agent – **AI Monitoring** (LLM events, tokens, prompts/responses) |
| `Document/` | Assignment report: steps performed and screenshots of the results | Word | – |

Each service has two Dockerfiles:

* `Dockerfile` builds the plain application (`:withoutnewrelic`).
* `Dockerfile-with-NewRelic` builds the application with the New Relic agent (`:withnewrelic`).

## Build the images (Windows, no Docker)

The images are built **inside the minikube cluster** (set up by the deployment repo), so no Docker Desktop or registry is needed:

```powershell
.\build-images.ps1 all               # or: with-newrelic | without-newrelic
minikube image ls | Select-String newrelic-demo
```

Linux/K3s alternative with Docker Hub: `DOCKER_USER=<user> ./script.sh with-newrelic`.

## Changes compared with the original demo

* **python:** The chatbot uses `openai` 1.x with a configurable `OPENAI_BASE_URL` and `MODEL`. That lets it use a free local
  **Ollama** model instead of paid OpenAI. The agent is started with `newrelic-admin run-program`, so
  the OpenAI client is instrumented before import. The Dockerfiles were swapped in the original and are now correct.
  A token-count callback was added for AI Monitoring.
* **react-crud-app:** New **Ask AI Chatbot** page (`/chat`) that calls the existing `/api/chat` route.
* **dotnet:** The New Relic agent is installed from the APT repo with a `signed-by` keyring instead of the deprecated `apt-key`.

## Run locally (optional)

```powershell
# backend-api (needs PostgreSQL; connection string in dotnet/appsettings.json)
cd dotnet; dotnet run

# ai-chatbot (needs an OpenAI key, or Ollama on http://localhost:11434)
cd python; pip install -r requirements.txt
$env:OPENAI_BASE_URL='http://localhost:11434/v1'; $env:MODEL='qwen2.5:0.5b'; python app.py

# frontend
cd react-crud-app; npm install; npm run build; npm start   # http://localhost:5000
```
