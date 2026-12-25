# Korrigan - nettoyeur personnel pour Windows. Analyse d'abord, supprime seulement après confirmation.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$L = $env:LOCALAPPDATA
$W = $env:SystemRoot

# Caches des navigateurs (mots de passe, favoris et cookies ne sont pas touchés)
function Get-CacheChromium($base) {
    Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' } |
        ForEach-Object { "$($_.FullName)\Cache"; "$($_.FullName)\Code Cache"; "$($_.FullName)\GPUCache" }
}

$categories = @(
    @{ Nom = 'Fichiers temporaires (plus de 24 h)'; Dossiers = @($env:TEMP); Age = 24; Coche = $true }
    @{ Nom = 'Temporaires Windows (admin)'; Dossiers = @("$W\Temp"); Age = 24; Coche = $true }
    @{ Nom = 'Cache Windows Update (admin)'; Dossiers = @("$W\SoftwareDistribution\Download"); Age = 168; Coche = $false }
    @{ Nom = 'Rapports de plantage'; Dossiers = @("$L\CrashDumps", "$L\Microsoft\Windows\WER"); Coche = $true }
    @{ Nom = 'Cache Google Chrome'; Dossiers = @(Get-CacheChromium "$L\Google\Chrome\User Data"); Coche = $true }
    @{ Nom = 'Cache Microsoft Edge'; Dossiers = @(Get-CacheChromium "$L\Microsoft\Edge\User Data"); Coche = $true }
    @{ Nom = 'Cache Brave'; Dossiers = @(Get-CacheChromium "$L\BraveSoftware\Brave-Browser\User Data"); Coche = $true }
    @{ Nom = 'Cache Firefox'; Dossiers = @(Get-ChildItem "$L\Mozilla\Firefox\Profiles" -Directory -ErrorAction SilentlyContinue | ForEach-Object { "$($_.FullName)\cache2" }); Coche = $true }
    @{ Nom = 'Corbeille (tous les disques)'; Corbeille = $true; Coche = $false }
)

# Parcours qui ne suit jamais les raccourcis de dossiers (jonctions)
function Get-Fichiers($dossier, $heures) {
    $limite = (Get-Date).AddHours(-$heures)
    $pile = New-Object System.Collections.Stack
    $racine = Get-Item -LiteralPath $dossier -Force -ErrorAction SilentlyContinue
    if ($racine -and -not ($racine.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $pile.Push($racine.FullName) }
    while ($pile.Count) {
        foreach ($e in Get-ChildItem -LiteralPath $pile.Pop() -Force -ErrorAction SilentlyContinue) {
            if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($e.PSIsContainer) { $pile.Push($e.FullName) }
            elseif (-not $heures -or $e.LastWriteTime -lt $limite) { $e }
        }
    }
}

function Get-Corbeille {
    $items = @((New-Object -ComObject Shell.Application).Namespace(10).Items())
    $octets = 0
    foreach ($i in $items) { $octets += [int64]$i.ExtendedProperty('Size') }
    @{ Nombre = $items.Count; Octets = $octets }
}

$form = New-Object Windows.Forms.Form -Property @{ Text = 'Korrigan'; Size = '640,520'; StartPosition = 'CenterScreen'; Font = 'Segoe UI,10' }
$icone = Join-Path $PSScriptRoot 'korrigan.ico'
if (Test-Path $icone) { $form.Icon = New-Object Drawing.Icon($icone) }
$liste = New-Object Windows.Forms.ListView -Property @{ Location = '10,10'; Size = '604,360'; View = 'Details'; CheckBoxes = $true; FullRowSelect = $true; Anchor = 'Top,Bottom,Left,Right' }
[void]$liste.Columns.Add('Catégorie', 340)
[void]$liste.Columns.Add('Fichiers', 100)
[void]$liste.Columns.Add('Taille', 130)
foreach ($c in $categories) {
    $ligne = New-Object Windows.Forms.ListViewItem($c.Nom)
    [void]$ligne.SubItems.Add('-'); [void]$ligne.SubItems.Add('-')
    $ligne.Checked = $c.Coche; $ligne.Tag = $c
    [void]$liste.Items.Add($ligne)
}
$etat = New-Object Windows.Forms.Label -Property @{ Location = '10,378'; Size = '604,48'; Anchor = 'Bottom,Left,Right'; Text = 'Fermez vos navigateurs, puis cliquez sur Analyser.' }
$btnAnalyse = New-Object Windows.Forms.Button -Property @{ Text = 'Analyser'; Location = '10,432'; Size = '120,36'; Anchor = 'Bottom,Left' }
$btnDemarrage = New-Object Windows.Forms.Button -Property @{ Text = 'Démarrage'; Location = '136,432'; Size = '112,36'; Anchor = 'Bottom,Left' }
$btnProgrammes = New-Object Windows.Forms.Button -Property @{ Text = 'Désinstaller'; Location = '254,432'; Size = '112,36'; Anchor = 'Bottom,Left' }
$btnNettoie = New-Object Windows.Forms.Button -Property @{ Text = 'Nettoyer'; Location = '494,432'; Size = '120,36'; Anchor = 'Bottom,Right'; Enabled = $false }

$btnAPropos = New-Object Windows.Forms.Button -Property @{ Text = 'À propos'; Location = '372,432'; Size = '112,36'; Anchor = 'Bottom,Left' }
$btnAPropos.Add_Click({
    [void][Windows.Forms.MessageBox]::Show("Korrigan 1.2.0`n`nCréé par Régis Choisnel, avec l'aide de Claude (Anthropic).`n`nhttps://github.com/choisnel56-ui/Korrigan", 'À propos de Korrigan', 'OK', 'Information')
})
# Ces deux boutons ouvrent les outils déjà présents dans Windows
$btnDemarrage.Add_Click({ Start-Process 'ms-settings:startupapps' })
$btnProgrammes.Add_Click({ Start-Process 'appwiz.cpl' })

$btnAnalyse.Add_Click({
    $form.Enabled = $false
    $total = 0
    foreach ($ligne in $liste.Items) {
        $c = $ligne.Tag
        $ligne.SubItems[1].Text = '-'; $ligne.SubItems[2].Text = '-'
        if (-not $ligne.Checked) { continue }
        $etat.Text = "Analyse : $($c.Nom)..."; [Windows.Forms.Application]::DoEvents()
        if ($c.Corbeille) { $r = Get-Corbeille; $n = $r.Nombre; $o = $r.Octets }
        else {
            $m = $c.Dossiers | ForEach-Object { Get-Fichiers $_ $c.Age } | Measure-Object Length -Sum
            $n = [int]$m.Count; $o = [int64]$m.Sum
        }
        $ligne.SubItems[1].Text = "$n"; $ligne.SubItems[2].Text = '{0:N1} Mo' -f ($o / 1MB)
        $total += $o
    }
    $etat.Text = 'Analyse terminée : {0:N1} Mo dans les catégories cochées.' -f ($total / 1MB)
    $btnNettoie.Enabled = $true
    $form.Enabled = $true
})

# Toute modification des cases oblige à refaire une analyse avant de nettoyer
$liste.Add_ItemChecked({ $btnNettoie.Enabled = $false })

$btnNettoie.Add_Click({
    $rep = [Windows.Forms.MessageBox]::Show('Supprimer définitivement les éléments des catégories cochées ?', 'Korrigan', 'YesNo', 'Warning')
    if ($rep -ne 'Yes') { return }
    $form.Enabled = $false
    $libere = 0; $ignores = 0
    foreach ($ligne in $liste.CheckedItems) {
        $c = $ligne.Tag
        $etat.Text = "Nettoyage : $($c.Nom)..."; [Windows.Forms.Application]::DoEvents()
        if ($c.Corbeille) {
            $r = Get-Corbeille
            try { Clear-RecycleBin -Force -ErrorAction Stop; $libere += $r.Octets } catch { }
            continue
        }
        foreach ($f in ($c.Dossiers | ForEach-Object { Get-Fichiers $_ $c.Age })) {
            try { $taille = $f.Length; Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $libere += $taille }
            catch { $ignores++ }
        }
    }
    $etat.Text = '{0:N1} Mo libérés. {1} fichiers ignorés (utilisés ou protégés).' -f ($libere / 1MB), $ignores
    $btnNettoie.Enabled = $false
    $form.Enabled = $true
})

$form.Controls.AddRange(@($liste, $etat, $btnAnalyse, $btnDemarrage, $btnProgrammes, $btnAPropos, $btnNettoie))
[void]$form.ShowDialog()
