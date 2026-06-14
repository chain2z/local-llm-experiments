[CmdletBinding()]
param(
    [string]$Model = "hermes3:8b",
    [string]$Endpoint = "http://127.0.0.1:11434/api/chat",
    [int]$Generations = 4,
    [int]$Candidates = 3,
    [int]$ContextLength = 8192,
    [int]$MaxTokens = 512,
    [double]$Temperature = 0.6,
    [string]$TasksPath = "",
    [string]$RunName = "",
    [switch]$NoPull,
    [switch]$Think,
    [int]$TimeoutSec = 900
)

$ErrorActionPreference = "Stop"

function Require-Command {
    param([Parameter(Mandatory = $true)][string]$Name)

    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command not found: $Name"
    }
}

function Ensure-OllamaModel {
    param([Parameter(Mandatory = $true)][string]$Name)

    Require-Command "ollama"

    if ($NoPull) {
        return
    }

    $listOutput = & ollama list
    if ($LASTEXITCODE -ne 0) {
        throw "Could not list Ollama models."
    }

    $installed = @(
        $listOutput |
            Select-Object -Skip 1 |
            ForEach-Object {
                $line = [string]$_
                if (-not [string]::IsNullOrWhiteSpace($line)) {
                    ($line -split "\s+")[0]
                }
            }
    )

    if ($installed -notcontains $Name) {
        Write-Host "Pulling Ollama model $Name..."
        & ollama pull $Name
        if ($LASTEXITCODE -ne 0) {
            throw "Ollama pull failed for model: $Name"
        }
    }
}

function Invoke-OllamaChat {
    param(
        [Parameter(Mandatory = $true)][array]$Messages,
        [double]$ChatTemperature = 0.2,
        [int]$ChatMaxTokens = $MaxTokens
    )

    $body = @{
        model = $Model
        stream = $false
        think = [bool]$Think
        options = @{
            temperature = $ChatTemperature
            num_ctx = $ContextLength
            num_predict = $ChatMaxTokens
        }
        messages = $Messages
    } | ConvertTo-Json -Depth 20

    $response = Invoke-RestMethod `
        -Uri $Endpoint `
        -Method Post `
        -ContentType "application/json" `
        -Body $body `
        -TimeoutSec $TimeoutSec

    if ($null -ne $response.message -and -not [string]::IsNullOrWhiteSpace($response.message.content)) {
        return ([string]$response.message.content).Trim()
    }

    if ($null -ne $response.choices -and $response.choices.Count -gt 0) {
        $content = $response.choices[0].message.content
        if (-not [string]::IsNullOrWhiteSpace($content)) {
            return ([string]$content).Trim()
        }
    }

    throw "Ollama returned an empty response."
}

function Get-DefaultTasks {
    @(
        [pscustomobject]@{
            id = "arithmetic_order"
            prompt = "Compute exactly: (47 * 18) - (96 / 3) + 11."
            accepted = @("825")
        },
        [pscustomobject]@{
            id = "budget_split"
            prompt = "Maya has 120 dollars. She spends 25 percent of it, earns 18 dollars, then splits all remaining money equally among 3 people. How many dollars does each person get?"
            accepted = @("36")
        },
        [pscustomobject]@{
            id = "grid_walk"
            prompt = "Start at coordinate x=2,y=3. Move north 3, east 2, south 1, then west 4. What final coordinate is reached? Use x,y format."
            accepted = @("0,5", "x=0,y=5")
        },
        [pscustomobject]@{
            id = "weekday_mod"
            prompt = "If day 1 is Monday, what weekday is day 19?"
            accepted = @("Friday")
        },
        [pscustomobject]@{
            id = "set_intersection"
            prompt = "Set A is {2, 3, 5, 8}. Set B is {1, 3, 8, 13}. What is the sum of the numbers in their intersection?"
            accepted = @("11")
        },
        [pscustomobject]@{
            id = "unique_letters"
            prompt = "Take the word stapler. Keep each unique letter once, sort the letters in reverse alphabetical order, and return the resulting string."
            accepted = @("tsrplea")
        },
        [pscustomobject]@{
            id = "direction_turns"
            prompt = "You face north. Turn right, then left, then left, then right. Which direction do you face?"
            accepted = @("north")
        },
        [pscustomobject]@{
            id = "weight_units"
            prompt = "Which is heavier: 2 kg of feathers or 1800 g of steel?"
            accepted = @("2 kg of feathers", "feathers", "2kg feathers")
        },
        [pscustomobject]@{
            id = "json_extract"
            prompt = 'Given this JSON: {"name":"Ari","city":"Oslo","score":17}. What is the city value?'
            accepted = @("Oslo")
        },
        [pscustomobject]@{
            id = "constraint_choice"
            prompt = "Choose the only number that is odd, greater than 40, and divisible by 7: 28, 35, 42, 49, 56."
            accepted = @("49")
        },
        [pscustomobject]@{
            id = "mini_cipher"
            prompt = "In a tiny code, dak means red, lum means square, and dak-lum means red square. What does lum mean?"
            accepted = @("square")
        },
        [pscustomobject]@{
            id = "sequence_squares"
            prompt = "The sequence is 4, 9, 16, 25. What are the next two numbers?"
            accepted = @("36,49", "36 and 49")
        }
    )
}

function Load-Tasks {
    if ([string]::IsNullOrWhiteSpace($TasksPath)) {
        return @(Get-DefaultTasks)
    }

    $raw = Get-Content -Raw -LiteralPath $TasksPath
    $loaded = $raw | ConvertFrom-Json
    if ($loaded -is [array]) {
        return @($loaded)
    }
    return @($loaded)
}

function Get-TaskAcceptedAnswers {
    param([Parameter(Mandatory = $true)]$Task)

    $names = @($Task.PSObject.Properties.Name)
    if ($names -contains "accepted") {
        return @($Task.accepted)
    }
    if ($names -contains "expected") {
        return @($Task.expected)
    }
    throw "Task '$($Task.id)' must have either accepted or expected answers."
}

function Normalize-Answer {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) {
        return ""
    }

    $value = $Text.Trim().ToLowerInvariant()
    $value = $value -replace "\s+", " "
    $value = $value -replace "dollars?", ""
    $value = $value -replace "\bthe\b", ""
    $value = $value -replace "[^a-z0-9]+", ""
    return $value
}

function Get-FinalAnswer {
    param([Parameter(Mandatory = $true)][string]$Text)

    $matches = [regex]::Matches($Text, "(?im)^\s*FINAL\s*:\s*(.+?)\s*$")
    if ($matches.Count -gt 0) {
        return $matches[$matches.Count - 1].Groups[1].Value.Trim()
    }

    $lines = $Text -split "\r?\n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    if ($lines.Count -eq 0) {
        return ""
    }
    return ([string]$lines[$lines.Count - 1]).Trim()
}

function Test-TaskAnswer {
    param(
        [Parameter(Mandatory = $true)]$Task,
        [AllowNull()][string]$Answer
    )

    $normalizedAnswer = Normalize-Answer $Answer
    foreach ($expected in (Get-TaskAcceptedAnswers $Task)) {
        $normalizedExpected = Normalize-Answer ([string]$expected)
        if ($normalizedAnswer -eq $normalizedExpected) {
            return $true
        }

        if ($normalizedExpected.Length -gt 2 -and $normalizedAnswer.Contains($normalizedExpected)) {
            return $true
        }

        $expectedNumbers = @([regex]::Matches([string]$expected, "-?\d+(?:\.\d+)?") | ForEach-Object { $_.Value })
        $answerNumbers = @([regex]::Matches([string]$Answer, "-?\d+(?:\.\d+)?") | ForEach-Object { $_.Value })
        if ($expectedNumbers.Count -eq 1 -and $answerNumbers.Count -eq 1 -and $expectedNumbers[0] -eq $answerNumbers[0]) {
            return $true
        }
    }
    return $false
}

function Invoke-Task {
    param(
        [Parameter(Mandatory = $true)][string]$Strategy,
        [Parameter(Mandatory = $true)]$Task
    )

    $messages = @(
        @{
            role = "system"
            content = "You are Hermes running inside a bounded self-evolution benchmark. Use the provided strategy, solve the task, and always end with exactly one line in the form FINAL: <answer>. Do not reveal hidden chain-of-thought."
        },
        @{
            role = "user"
            content = @"
Current strategy:
$Strategy

Task:
$($Task.prompt)

Return the concise answer on the final line as FINAL: <answer>.
"@
        }
    )

    $started = Get-Date
    $raw = Invoke-OllamaChat -Messages $messages -ChatTemperature 0.1 -ChatMaxTokens $MaxTokens
    $elapsedMs = [int]((Get-Date) - $started).TotalMilliseconds
    $answer = Get-FinalAnswer $raw

    [pscustomobject]@{
        id = $Task.id
        prompt = $Task.prompt
        accepted = @(Get-TaskAcceptedAnswers $Task)
        answer = $answer
        correct = (Test-TaskAnswer -Task $Task -Answer $answer)
        elapsed_ms = $elapsedMs
        raw = $raw
    }
}

function Invoke-Evaluation {
    param(
        [Parameter(Mandatory = $true)][string]$Strategy,
        [Parameter(Mandatory = $true)][array]$Tasks,
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][int]$Generation
    )

    Write-Host "Evaluating $Label..."
    $results = @()
    foreach ($task in $Tasks) {
        $result = Invoke-Task -Strategy $Strategy -Task $task
        $results += $result
        $status = if ($result.correct) { "ok" } else { "miss" }
        Write-Host ("  [{0}] {1}: {2}" -f $status, $result.id, $result.answer)
    }

    $score = @($results | Where-Object { $_.correct }).Count
    [pscustomobject]@{
        label = $Label
        generation = $Generation
        score = $score
        total = $Tasks.Count
        strategy = $Strategy
        results = $results
    }
}

function ConvertTo-FailureSummary {
    param([Parameter(Mandatory = $true)]$Evaluation)

    $misses = @($Evaluation.results | Where-Object { -not $_.correct })
    if ($misses.Count -eq 0) {
        return "No misses yet. Improve robustness without making the strategy verbose."
    }

    $lines = @()
    foreach ($miss in $misses) {
        $lines += ("- {0}: expected one of [{1}], got [{2}]" -f $miss.id, (($miss.accepted | ForEach-Object { [string]$_ }) -join "; "), $miss.answer)
    }
    return ($lines -join [Environment]::NewLine)
}

function ConvertFrom-JsonArrayText {
    param([Parameter(Mandatory = $true)][string]$Text)

    $trimmed = $Text.Trim()
    try {
        return @($trimmed | ConvertFrom-Json)
    }
    catch {
        $match = [regex]::Match($trimmed, "(?s)\[[\s\S]*\]")
        if ($match.Success) {
            return @($match.Value | ConvertFrom-Json)
        }
    }

    $fallback = @(
        $trimmed -split "\r?\n" |
            ForEach-Object { $_.Trim() -replace "^\d+[\).\-\s]+", "" -replace '^[-*]\s+', "" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    )
    return $fallback
}

function New-StrategyCandidates {
    param(
        [Parameter(Mandatory = $true)][string]$BestStrategy,
        [Parameter(Mandatory = $true)]$BestEvaluation,
        [Parameter(Mandatory = $true)][int]$Generation
    )

    $failureSummary = ConvertTo-FailureSummary $BestEvaluation
    $messages = @(
        @{
            role = "system"
            content = "You create concise strategy prompts for a local LLM benchmark. Output only a JSON array of strings. Do not solve benchmark tasks or ask for hidden chain-of-thought."
        },
        @{
            role = "user"
            content = @"
We are evolving the strategy prompt for Hermes.

Current best score: $($BestEvaluation.score)/$($BestEvaluation.total)
Generation to propose: $Generation

Current best strategy:
$BestStrategy

Observed failures:
$failureSummary

Write exactly $Candidates new candidate strategies. Each strategy must be under 120 words, improve reliability on exact-answer reasoning tasks, preserve the instruction to end with FINAL: <answer>, and ask for private checks rather than exposed chain-of-thought. Output only a valid JSON array of strings.
"@
        }
    )

    $raw = Invoke-OllamaChat -Messages $messages -ChatTemperature $Temperature -ChatMaxTokens 900
    $parsed = @(ConvertFrom-JsonArrayText $raw)

    $cleaned = @()
    foreach ($candidate in $parsed) {
        $text = ([string]$candidate).Trim()
        if (-not [string]::IsNullOrWhiteSpace($text) -and $cleaned -notcontains $text) {
            $cleaned += $text
        }
    }

    while ($cleaned.Count -lt $Candidates) {
        $cleaned += $BestStrategy
    }

    return @($cleaned | Select-Object -First $Candidates)
}

function Write-RunReport {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)]$Run
    )

    $best = $Run.best
    $lines = @()
    $lines += "# Hermes self-evolution report"
    $lines += ""
    $lines += "- Model: $($Run.model)"
    $lines += "- Score: $($best.score)/$($best.total)"
    $lines += "- Generations: $($Run.generations)"
    $lines += "- Candidates per generation: $($Run.candidates_per_generation)"
    $lines += "- Started: $($Run.started_at)"
    $lines += "- Finished: $($Run.finished_at)"
    $lines += ""
    $lines += "## Best strategy"
    $lines += ""
    $lines += $best.strategy
    $lines += ""
    $lines += "## Score history"
    $lines += ""
    foreach ($evaluation in $Run.evaluations) {
        $lines += ("- {0}: {1}/{2}" -f $evaluation.label, $evaluation.score, $evaluation.total)
    }
    $lines += ""
    $lines += "## Misses in best run"
    $lines += ""
    $misses = @($best.results | Where-Object { -not $_.correct })
    if ($misses.Count -eq 0) {
        $lines += "- None"
    }
    else {
        foreach ($miss in $misses) {
            $lines += ("- {0}: expected [{1}], got [{2}]" -f $miss.id, (($miss.accepted | ForEach-Object { [string]$_ }) -join "; "), $miss.answer)
        }
    }

    Set-Content -LiteralPath $Path -Value ($lines -join [Environment]::NewLine) -Encoding UTF8
}

if ($Generations -lt 0) {
    throw "Generations must be zero or greater."
}

if ($Candidates -lt 1) {
    throw "Candidates must be at least one."
}

Ensure-OllamaModel -Name $Model

$tasks = @(Load-Tasks)
if ($tasks.Count -eq 0) {
    throw "No tasks were loaded."
}

if ([string]::IsNullOrWhiteSpace($RunName)) {
    $RunName = Get-Date -Format "yyyyMMdd-HHmmss"
}

$runDir = Join-Path (Get-Location) ("runs\hermes-self-evolve-{0}" -f $RunName)
New-Item -ItemType Directory -Force -Path $runDir | Out-Null

$seedStrategy = "Read the task carefully, identify the exact requested output, compute or reason step by step internally, check units and constraints, verify the final answer against the question, then end with exactly FINAL: <answer>."

$startedAt = (Get-Date).ToString("o")
$evaluations = @()
$best = Invoke-Evaluation -Strategy $seedStrategy -Tasks $tasks -Label "seed" -Generation 0
$evaluations += $best

for ($generation = 1; $generation -le $Generations; $generation++) {
    Write-Host ""
    Write-Host "Generation $generation..."
    $candidateStrategies = @(New-StrategyCandidates -BestStrategy $best.strategy -BestEvaluation $best -Generation $generation)

    for ($index = 0; $index -lt $candidateStrategies.Count; $index++) {
        $label = "gen{0}-candidate{1}" -f $generation, ($index + 1)
        $evaluation = Invoke-Evaluation -Strategy $candidateStrategies[$index] -Tasks $tasks -Label $label -Generation $generation
        $evaluations += $evaluation

        if ($evaluation.score -gt $best.score) {
            $best = $evaluation
            Write-Host ("  New best: {0}/{1}" -f $best.score, $best.total)
        }
        elseif ($evaluation.score -eq $best.score -and $evaluation.strategy.Length -lt $best.strategy.Length) {
            $best = $evaluation
            Write-Host ("  Tie accepted with shorter strategy: {0}/{1}" -f $best.score, $best.total)
        }
    }
}

$finishedAt = (Get-Date).ToString("o")
$run = [pscustomobject]@{
    model = $Model
    endpoint = $Endpoint
    started_at = $startedAt
    finished_at = $finishedAt
    generations = $Generations
    candidates_per_generation = $Candidates
    task_count = $tasks.Count
    best = $best
    evaluations = $evaluations
}

$jsonPath = Join-Path $runDir "run.json"
$reportPath = Join-Path $runDir "report.md"
$run | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $jsonPath -Encoding UTF8
Write-RunReport -Path $reportPath -Run $run

Write-Host ""
Write-Host ("Best score: {0}/{1}" -f $best.score, $best.total)
Write-Host "Report: $reportPath"
Write-Host "Raw log: $jsonPath"
