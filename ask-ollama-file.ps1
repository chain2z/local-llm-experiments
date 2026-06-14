[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$FilePath,

    [Parameter(Position = 1)]
    [string]$Prompt = "Read the file below and summarize what it says.",

    [string]$Model = "qwen3:14b",

    [string]$Endpoint = "http://127.0.0.1:11434/api/chat",

    [int]$ContextLength = 4096,

    [int]$MaxTokens = 1024,

    [switch]$Think,

    [int]$TimeoutSec = 900
)

$ErrorActionPreference = "Stop"

try {
    $item = Get-Item -LiteralPath $FilePath
    if ($item.PSIsContainer) {
        throw "Path is a directory, not a file: $FilePath"
    }

    $fileContent = Get-Content -Raw -LiteralPath $item.FullName
    $userContent = @"
Task:
$Prompt

File path:
$($item.FullName)

File contents begin:
$fileContent
File contents end.
"@

    $body = @{
        model = $Model
        stream = $false
        think = [bool]$Think
        options = @{
            temperature = 0.1
            num_ctx = $ContextLength
            num_predict = $MaxTokens
        }
        messages = @(
            @{
                role = "system"
                content = "You are a local assistant. The full file text is provided in the user message. Answer from that file content unless the user explicitly asks for something else."
            },
            @{
                role = "user"
                content = $userContent
            }
        )
    } | ConvertTo-Json -Depth 10

    $response = Invoke-RestMethod `
        -Uri $Endpoint `
        -Method Post `
        -ContentType "application/json" `
        -Body $body `
        -TimeoutSec $TimeoutSec

    if ($null -ne $response.message) {
        $answer = $response.message.content
    }
    elseif ($null -ne $response.choices -and $response.choices.Count -gt 0) {
        $answer = $response.choices[0].message.content
    }
    else {
        $answer = $null
    }

    if ([string]::IsNullOrWhiteSpace($answer)) {
        throw "Ollama returned an empty answer."
    }

    $answer.Trim()
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
