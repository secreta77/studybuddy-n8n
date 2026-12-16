# StudyBuddy

A Telegram study assistant for the IT Academy STEP Front-End course, built entirely in **n8n** with AI agents.
The student writes (text or voice) in Georgian; the bot answers from the course materials, writes notes, runs quizzes,
checks code exercises, and reports progress.

> Exam project for the STEP n8n course (December 2026). Passed.

**Architecture page:** `docs/index.html` (open it in a browser, or publish `/docs` with GitHub Pages).

## What it does

| Command | What happens |
|---|---|
| any question | Answer from the knowledge base (RAG over Qdrant), with the lecture number as source |
| `/notes topic` | A fixed-format study note: main idea, concepts, example, common mistake, source |
| `/quiz topic` | 5 multiple-choice questions on buttons. Weak topics from your history are used. Retry (🔁) or new quiz on weak topics (🆕) |
| `/task topic [easy\|medium\|hard]` | A code exercise. A checker agent gives hints; the solution appears after the 3rd failed attempt |
| `/skip` | Cancel the active exercise |
| 🎙️ voice message | Speech to text (ElevenLabs Scribe v3), answer from the knowledge base, spoken reply (Gemini TTS) |
| `/stats` | Progress summary: scores, improvement, strongest and weakest topic |

## Design rules

- **AI writes, code decides.** Quiz scores, attempt counts and statistics are computed in Code nodes, not by the model.
- **A second AI checks the first.** A shared *Reviewer* workflow verifies generated quizzes and exercises. If the reviewer fails, the original passes through (fail-open).
- **Answers come from the materials.** The agent searches Qdrant first and cites lecture and source.
- **Failures are visible.** Any error triggers an *Error Alert* workflow that messages the owner on Telegram.

## Workflows (`workflows/`)

10 workflows, 7 AI agents. `main-agent.json` routes every message with a Switch node.

`main-agent` (Teacher Agent, router, /skip) · `quiz-start` (Quizmaster Agent) · `quiz-answer` · `task-start` (Trainer Agent) ·
`task-check` (Checker Agent) · `voice` (Voice Agent) · `stats` (Analyst Agent) · `reviewer` (Reviewer Agent) ·
`error-alert` · `knowledge-loader` (one-time, loads the knowledge base into Qdrant).

Stack: n8n 3.6, Telegram Bot API, Claude Haiku 5.5, Qdrant (vector store), Gemini embeddings (3072) and Gemini TTS,
ElevenLabs Scribe v3, n8n Data Tables (`quiz_sessions`, `quiz_history`, `quiz_attempts`, `tasks_active`, `task_history`).

## Run it yourself (free, on your own computer)

Needs Docker Desktop and `brew install cloudflared` (free tunnel so Telegram can reach your computer over HTTPS).

1. `cd deploy && cp .env.example .env` and put a long random string in `N8N_ENCRYPTION_KEY`.
2. `./start.sh`. This starts n8n and a tunnel, and prints the editor address (http://localhost:5678).
3. Create the owner account. Then create the tables: import `deploy/setup-data-tables.json`, activate it, call its webhook once (`POST /webhook/setup-tables`), then deactivate it. Note the 5 table IDs it returns.
4. In every workflow JSON, replace the old table IDs (see `workflows/*.json`) with your new IDs, and replace `YOUR_TELEGRAM_CHAT_ID` in `error-alert.json`. Import all workflows (`n8n import:workflow`).
5. Create credentials with the same names: **StudyBuddy Dev** (Telegram bot token), **Anthropic - StudyBuddy**, **Gemini - StudyBuddy** (Google AI Studio key),
   **ElevenLabs - StudyBuddy** (header `xi-api-key`), **Qdrant account** (URL and API key). Secrets are never stored in this repo.
6. Load the knowledge base once with `knowledge-loader` (Qdrant collection `studybuddy`, 3072 dimensions, cosine).
7. Publish the workflows (sub-workflows first, `main-agent` last).

The tunnel address changes each time you run `./start.sh`; n8n re-registers the Telegram webhook automatically.
Stop everything with `./stop.sh`.

## Demo

Short video of the bot in Telegram (question with sources, notes, quiz, code task, stats): [docs/studybuddy-demo.mp4](docs/studybuddy-demo.mp4)

Live architecture page: https://secreta77.github.io/studybuddy-n8n/

`docs/demo-script.md` is a 10-minute walkthrough.
