# Local LLM Experiments

A small collection of **Windows-native tooling for working with locally hosted LLMs** via [Ollama](https://ollama.com/), plus a self-contained web app built alongside them. Everything here runs entirely on your own machine: no API keys, no cloud calls, no data leaving the host.

> **Status:** Active sandbox. These are focused utilities I use and iterate on, not a framework. Each is independently runnable.

---

## Why this exists

Running LLMs locally is cheap, private, and offline-friendly, but the tooling around Ollama is mostly Linux-first and assumes you'll wire things together yourself. This repo collects small, practical PowerShell utilities that close that gap on Windows, where `bash`-based examples don't translate cleanly.

<!-- TODO: One sentence on what you personally use these for. Recruiters respond to a real motivation. -->

---

## What's inside

| Tool | What it does | Stack |
|------|--------------|-------|
| **`ask-ollama-file`** | Pipe any local file plus a prompt to an Ollama chat model from the command line. | PowerShell |
| **`self-evolve-hermes`** | Iterated benchmark: a model proposes and refines a strategy across multiple generations, scoring each candidate. | PowerShell |
| **`calculator-app`** | A small Express + vanilla JS/HTML/CSS calculator: a clean, dependency-light web app. | Node.js, Express, JS |

---

## Project structure

```text
local-llm-experiments/
|-- ask-ollama-file.ps1       # Core: file + prompt -> Ollama
|-- ask-ollama-file.cmd       # Windows wrapper
|-- self-evolve-hermes.ps1    # Core: generational strategy benchmark
|-- self-evolve-hermes.cmd    # Windows wrapper
|-- calculator-app/           # Standalone Express web app
|-- .gitignore                # Ignores runs/, node_modules/, env files
|-- LICENSE                   # MIT
`-- README.md
```

The `.cmd` files are thin wrappers so the tools run from `cmd.exe` as well as PowerShell.

---

## Requirements

- **Windows** with PowerShell
- **[Ollama](https://ollama.com/)** running locally (for the LLM tools)
- **Node.js + npm** (for `calculator-app` only)

---

## Usage

### `ask-ollama-file` - query a model about a file

Send a file and a prompt to a local model and get a response in your terminal.

```powershell
.\ask-ollama-file.cmd .\README.md "Summarize this project."
```

Options let you pick the model and cap the response length:

```powershell
.\ask-ollama-file.cmd .\README.md "Find unclear setup steps." -Model qwen3:14b -MaxTokens 800
```

| Flag | Purpose | Default |
|------|---------|---------|
| `-FilePath` | Local file to send to the model | required |
| `-Prompt` | Task prompt to pair with the file | `Read the file below and summarize what it says.` |
| `-Model` | Ollama model tag to use | `qwen3:14b` |
| `-Endpoint` | Ollama chat API endpoint | `http://127.0.0.1:11434/api/chat` |
| `-ContextLength` | Context window passed to Ollama | `4096` |
| `-MaxTokens` | Max tokens in the response | `1024` |
| `-Think` | Enables model thinking mode when supported | off |
| `-TimeoutSec` | HTTP request timeout in seconds | `900` |

---

### `self-evolve-hermes` - generational strategy benchmark

Runs a local model through repeated **generations**: each generation produces a set of **candidate** strategies, which are scored, and the best inform the next round. It is a simple evolutionary loop for probing how well a model reasons and refines its own output over time.

```powershell
.\self-evolve-hermes.cmd -RunName smoke -Generations 1 -Candidates 2
```

| Flag | Purpose | Default |
|------|---------|---------|
| `-Model` | Ollama model tag to benchmark | `hermes3:8b` |
| `-Endpoint` | Ollama chat API endpoint | `http://127.0.0.1:11434/api/chat` |
| `-Generations` | How many refinement rounds to run | `4` |
| `-Candidates` | How many strategies to generate per generation | `3` |
| `-ContextLength` | Context window passed to Ollama | `8192` |
| `-MaxTokens` | Max tokens for task answers | `512` |
| `-Temperature` | Temperature for candidate strategy generation | `0.6` |
| `-TasksPath` | Optional JSON task file | built-in task set |
| `-RunName` | Label for this run, used in output path | timestamp if omitted |
| `-NoPull` | Skip automatic `ollama pull` for missing model | off |
| `-Think` | Enables model thinking mode when supported | off |
| `-TimeoutSec` | HTTP request timeout in seconds | `900` |

Reports are written to `runs/`, which is git-ignored since it is local output. See `examples/` for a sample report.

---

### `calculator-app` - Express web app

A minimal calculator served by Express, with a plain HTML/CSS/JS front end and no build step.

![Calculator screenshot](calculator-app/screenshot.png)

```powershell
cd .\calculator-app
npm.cmd install
npm.cmd start
```

Then open **http://localhost:3000**.

> If PowerShell blocks `npm`, use `npm.cmd` as shown above (a common Windows execution-policy quirk).

Run the API tests with:

```powershell
npm.cmd test
```

---

## Notes

This repo is a single home for local-LLM tooling experiments. Generated reports, dependencies, logs, and environment files are intentionally git-ignored so the tracked tree stays clean.

## License

[MIT](LICENSE) - free to use, modify, and distribute.
