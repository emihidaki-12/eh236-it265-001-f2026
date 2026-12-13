# Run from the project directory. Override -Godot if the editor is elsewhere.
param([string]$Godot, [string]$Templates = ".godot/templates.tpz")
$ErrorActionPreference = "Stop"
if (!$Godot) {
    $Godot = (Get-Content .vscode/settings.json -Raw | ConvertFrom-Json).'godotTools.editorPath.godot4'
}
New-Item -ItemType Directory -Force .godot,build/web | Out-Null
New-Item -ItemType File -Force build/.gdignore | Out-Null
$name = 'web_nothreads_release.zip'
$installed = Join-Path $env:APPDATA "Godot/export_templates/4.8.stable/$name"
$cache = Join-Path $pwd ".godot/$name"
if (Test-Path $installed) {
    Copy-Item $installed $cache -Force
} elseif (!(Test-Path $cache)) {
    if (!(Test-Path $Templates)) { throw 'Install Godot 4.8 stable templates or pass -Templates path-to-tpz. See BROWSER.md.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $Templates))
    try {
        $entry = $archive.GetEntry("templates/$name")
        if (!$entry) { throw "Missing $name in template archive." }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$cache,$true)
    } finally { $archive.Dispose() }
}
# A pipeline waits for the Windows GUI executable even in headless mode.
& $Godot --headless --export-release Web build/web/index.html | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Web export failed ($LASTEXITCODE)." }
foreach ($ext in 'html','wasm','js','pck') {
    if (!(Test-Path "build/web/index.$ext")) { throw "Missing index.$ext" }
}
