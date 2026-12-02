$ErrorActionPreference = "Stop"
$RepoSkills = Join-Path $PSScriptRoot "skills"
$TargetSkills = Join-Path $HOME ".gemini\config\skills"

New-Item -ItemType Directory -Path $TargetSkills -Force | Out-Null
Write-Host "Synchronisation des skills vers $TargetSkills ..."
robocopy $RepoSkills $TargetSkills /E /XD .git node_modules __pycache__ .venv /NFL /NDL /NJH /NJS /NC /NS | Out-Null
$count = (Get-ChildItem -Path $TargetSkills -Directory).Count
Write-Host "Termine : $count skills installes dans $TargetSkills"
