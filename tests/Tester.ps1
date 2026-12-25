# Teste l'installateur. -Complet ajoute un nettoyage réel : réservé à une machine jetable.
param([Parameter(Mandatory)][string]$Setup, [switch]$Complet)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$script:echecs = 0
function Verifier($nom, $ok) { if ($ok) { "OK     $nom" } else { "ECHEC  $nom"; $script:echecs++ } }
function Trouver($parent, $prop, $valeur, $secondes = 30) {
    $cond = New-Object Windows.Automation.PropertyCondition($prop, $valeur)
    $fin = (Get-Date).AddSeconds($secondes)
    do { $e = $parent.FindFirst('Descendants', $cond); if ($e) { return $e }; Start-Sleep -Milliseconds 300 } while ((Get-Date) -lt $fin)
}
$Nom = [Windows.Automation.AutomationElement]::NameProperty
Add-Type -Name Win -Namespace Np -MemberDefinition '[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);'
function Cliquer($e) { [void][Np.Win]::PostMessage([IntPtr]$e.Current.NativeWindowHandle, 0xF5, [IntPtr]::Zero, [IntPtr]::Zero) }
function Attendre-Actif($e) { $fin = (Get-Date).AddSeconds(180); while (-not $e.Current.IsEnabled -and (Get-Date) -lt $fin) { Start-Sleep -Milliseconds 500 }; $e.Current.IsEnabled }

$app = "$env:LOCALAPPDATA\Programs\Korrigan"
$menu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Korrigan\Korrigan.lnk"
$bureau = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Korrigan.lnk'

$p = Start-Process $Setup -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/TASKS=bureau' -PassThru -Wait
Verifier 'installation silencieuse' ($p.ExitCode -eq 0)
Verifier 'programme copié' (Test-Path "$app\Korrigan.ps1")
Verifier 'icône copiée' (Test-Path "$app\korrigan.ico")
Verifier 'raccourci menu Démarrer' (Test-Path $menu)
Verifier 'raccourci Bureau' (Test-Path $bureau)
$err = $null
[void][Management.Automation.Language.Parser]::ParseFile("$app\Korrigan.ps1", [ref]$null, [ref]$err)
Verifier 'script sans erreur de syntaxe' ($err.Count -eq 0)

$anciens = @($env:TEMP, $env:LOCALAPPDATA)
if ($Complet) {
    $faux = Join-Path $anciens[0] 'np-test'
    $cache = "$faux\local\Google\Chrome\User Data\Default\Cache"
    New-Item -ItemType Directory -Force "$faux\temp", $cache, "$faux\dehors" | Out-Null
    $aSupprimer = "$faux\temp\vieux.tmp", "$cache\data_0"
    $aGarder = "$faux\temp\recent.tmp", "$faux\local\Google\Chrome\User Data\Default\Login Data", "$faux\dehors\important.txt"
    ($aSupprimer + $aGarder) | ForEach-Object { Set-Content -LiteralPath $_ 'test'; (Get-Item -LiteralPath $_).LastWriteTime = (Get-Date).AddDays(-3) }
    (Get-Item "$faux\temp\recent.tmp").LastWriteTime = Get-Date
    New-Item -ItemType Junction -Path "$faux\temp\lien" -Target "$faux\dehors" | Out-Null
    $env:TEMP = "$faux\temp"; $env:LOCALAPPDATA = "$faux\local"
    $proc = Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-STA','-File',"`"$app\Korrigan.ps1`"" -PassThru
    $env:TEMP = $anciens[0]; $env:LOCALAPPDATA = $anciens[1]
} else {
    Start-Process $menu
    $proc = $null
}

$racine = [Windows.Automation.AutomationElement]::RootElement
$fenetre = $null; $fin = (Get-Date).AddSeconds(60)
while (-not $fenetre -and (Get-Date) -lt $fin) {
    $ps = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$app\Korrigan.ps1*" } | Select-Object -First 1
    if ($ps) { $fenetre = $racine.FindFirst('Children', (New-Object Windows.Automation.AndCondition((New-Object Windows.Automation.PropertyCondition($Nom, 'Korrigan')), (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, [int]$ps.ProcessId))))) }
    Start-Sleep -Milliseconds 500
}
Verifier 'la fenêtre s''ouvre' ($null -ne $fenetre)
if ($fenetre) {
    Cliquer (Trouver $fenetre $Nom 'Analyser')
    $nettoyer = Trouver $fenetre $Nom 'Nettoyer'
    Verifier 'analyse terminée' (Attendre-Actif $nettoyer)
    if ($Complet) {
        Cliquer $nettoyer
        $oui = Trouver $fenetre ([Windows.Automation.AutomationElement]::AutomationIdProperty) '6'
        Verifier 'confirmation demandée' ($null -ne $oui)
        Cliquer $oui
        $fin = (Get-Date).AddSeconds(180)
        while ((Test-Path -LiteralPath $aSupprimer[0]) -and (Get-Date) -lt $fin) { Start-Sleep 1 }
        Start-Sleep 10
        foreach ($f in $aSupprimer) { Verifier "supprimé : $(Split-Path $f -Leaf)" (-not (Test-Path -LiteralPath $f)) }
        foreach ($f in $aGarder) { Verifier "conservé : $(Split-Path $f -Leaf)" (Test-Path -LiteralPath $f) }
    }
    Stop-Process -Id $ps.ProcessId -Force
}

$u = Start-Process "$app\unins000.exe" -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -PassThru -Wait
Start-Sleep 5
Verifier 'désinstallation' ($u.ExitCode -eq 0 -and -not (Test-Path "$app\Korrigan.ps1") -and -not (Test-Path $menu) -and -not (Test-Path $bureau))
"Échecs : $script:echecs"
exit $script:echecs