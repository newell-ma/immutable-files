# Run once per fresh clone (Windows / PowerShell).
# Tells git to use the in-repo `.githooks/` directory instead of `.git/hooks/`.
git config core.hooksPath .githooks
Write-Host "core.hooksPath set to .githooks"
