# Windows wrapper for scripts/optimize.py (idempotent, cross-platform).
param([Parameter(ValueFromRemainingArguments = $true)] [string[]] $Rest)
$ErrorActionPreference = "Stop"
$script = Join-Path $PSScriptRoot "optimize.py"
if (Get-Command py -ErrorAction SilentlyContinue) {
    & py -3 $script @Rest
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
    & python $script @Rest
} else {
    Write-Error "Python 3 is required (py -3 or python)."
    exit 1
}
exit $LASTEXITCODE
