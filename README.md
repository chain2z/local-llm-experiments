# Local LLM Experiments

Windows-only local LLM utilities plus a small calculator app generated as a local project experiment.

## Projects

- `ask-ollama-file.ps1` / `ask-ollama-file.cmd`: send a local file and prompt to an Ollama chat model.
- `self-evolve-hermes.ps1` / `self-evolve-hermes.cmd`: run a small strategy-evolution benchmark against an Ollama model and write reports under `runs/`.
- `calculator-app/`: a basic Express + HTML/CSS/JavaScript calculator app.

## Requirements

- Windows PowerShell
- Ollama running locally
- Node.js and npm for `calculator-app`

## Ask Ollama About A File

```powershell
.\ask-ollama-file.cmd .\README.md "Summarize this project."
```

Useful options:

```powershell
.\ask-ollama-file.cmd .\README.md "Find unclear setup steps." -Model qwen3:14b -MaxTokens 800
```

## Hermes Self-Evolution Run

```powershell
.\self-evolve-hermes.cmd -RunName smoke -Generations 1 -Candidates 2
```

The script writes generated reports to `runs/`, which is ignored by Git because it is local run output.

## Calculator App

```powershell
cd .\calculator-app
npm.cmd install
npm.cmd start
```

Then open `http://localhost:3000`.

If PowerShell blocks `npm`, use `npm.cmd` as shown above.

## Repository Notes

This repo is intended as a single place for local LLM experiments. Generated output, dependencies, logs, and environment files are ignored.

## License

MIT. See `LICENSE`.
