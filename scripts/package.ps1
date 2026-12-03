# Creates the clean Moodle submission ZIP next to the repository folder:
#
#   NeonGridArena-Submission.zip
#     NeonGrid-Arena-Report.pdf
#     NeonGridArena/   src, web, scripts (build/run only), docs/SETUP.md, docs/img, README.md
#
# Team-only material (demo script, study guides, team guide, CONTRIBUTING, report sources) stays in GitHub.
# Run docs/report/make-pdf.ps1 first if you edited the report (e.g. to add member names).
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$zip = Join-Path (Split-Path $root -Parent) "NeonGridArena-Submission.zip"
$stageRoot = Join-Path $env:TEMP "neongrid-package"
$stage = Join-Path $stageRoot "NeonGridArena"
if (Test-Path $stageRoot) { Remove-Item -Recurse -Force $stageRoot }
New-Item -ItemType Directory -Force $stage, "$stage\scripts", "$stage\docs\img" | Out-Null

# Source code and the web client
Copy-Item -Recurse src, web $stage

# Only the scripts needed to build and run
foreach ($s in @("build.ps1", "build.sh", "run-server.ps1", "run-client.ps1", "run-bots.ps1")) {
  Copy-Item "scripts\$s" "$stage\scripts\"
}

# Screenshots used by the README
foreach ($img in @("02-home.jpg", "03-game.jpg", "04-friend-room.jpg", "07-control-overview.jpg")) {
  Copy-Item "docs\report\img\$img" "$stage\docs\img\"
}

# Read/write as UTF-8 without BOM (Get-Content/Set-Content would garble the box-drawing characters)
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Read-Text($p) { [IO.File]::ReadAllText((Join-Path $root $p), $utf8) }
function Write-Text($p, $text) { [IO.File]::WriteAllText((Join-Path $stage $p), $text, $utf8) }

# README: point at the copied screenshots and drop links to team-only files
$readme = (Read-Text "README.md") -replace "docs/report/img/", "docs/img/"
$readme = ($readme -split "`n" | Where-Object {
  $_ -notmatch "demo-script\.html|member-b-guide\.html|CONTRIBUTING|Team-Guide|\.gitignore\s*$"
}) -join "`n"
$readme = $readme -replace "report/ +project report and team guide \(HTML sources, PDFs, screenshots\)", "img/                   screenshots used in this README"
$readme = $readme -replace "Project report: \*\*\[docs/report/NeonGrid-Arena-Report\.pdf\]\(docs/report/NeonGrid-Arena-Report\.pdf\)\*\*\.", "Project report: **NeonGrid-Arena-Report.pdf** (next to this folder in the submission ZIP)."
$readme = $readme -replace "(?s)\r?\n## Working on the project\r?\n.*?(?=\r?\n## Team)", ""
$readme = $readme -replace " and are not committed\.", "."
$readme = $readme -replace "setup guide for teammates", "step-by-step setup guide"
$readme = $readme -replace " run-bots \S package", " run-bots"
Write-Text "README.md" $readme

# Setup guide: getting the project from the ZIP, no team-only links
$setup = Read-Text "docs\SETUP.md"
$setup = $setup -replace "(?s)\*\*Option A.*?Either way, the project folder", "Extract ``NeonGridArena-Submission.zip`` (right-click it, then **Extract All...**), for example to ``D:\NeonGrid``, and open the ``NeonGridArena`` folder inside it.`n`nThe project folder"
$setup = $setup -replace "More detail: .*", "More detail: ``README.md`` (features, rules, folder structure) and the project report PDF."
Write-Text "docs\SETUP.md" $setup

# The report sits at the top of the ZIP
Copy-Item docs\report\NeonGrid-Arena-Report.pdf (Join-Path $stageRoot "NeonGrid-Arena-Report.pdf")

if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $stageRoot "*") -DestinationPath $zip
Remove-Item -Recurse -Force $stageRoot
Write-Host "Created $zip" -ForegroundColor Cyan
