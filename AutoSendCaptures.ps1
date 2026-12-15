# Envoie automatiquement les nouvelles captures (video/image) du PC vers le Samsung S23 via Phone Link.
# Plan B : si Phone Link echoue pendant plus de 10 minutes, une copie est deposee dans Google Drive.
# Des que Phone Link reussit, la copie de secours sur Drive est supprimee.
$src      = 'C:\Users\YOUR_NAME\Videos\Captures'          # <- folder where Windows saves your captures
$phone    = 'C:\Users\YOUR_NAME\CrossDevice\YOUR_PHONE_NAME\storage'   # <- your phone's storage as shown by Phone Link
$dstVideo = Join-Path $phone 'DCIM\Screen recordings'
$dstImage = Join-Path $phone 'DCIM\Screenshots'
$driveDir = 'G:\My Drive\Captures-secours'     # dossier Drive separe, jamais synchronise avec Captures
$driveDelayMin = 10
$state    = Join-Path $PSScriptRoot 'sent.txt'
$driveSt  = Join-Path $PSScriptRoot 'drive.txt'
$log      = Join-Path $PSScriptRoot 'log.txt'

function Log($m){ "$(Get-Date -Format 's') $m" | Add-Content -Path $log -Encoding utf8 }

if(-not (Test-Path $state)){
  Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName } | Set-Content $state -Encoding utf8
  Log 'Initialisation: fichiers existants ignores'
}
if(-not (Test-Path $driveSt)){ New-Item -ItemType File $driveSt | Out-Null }

$sizes = @{}
while($true){
  try{
    $sent    = @(Get-Content $state -ErrorAction SilentlyContinue)
    $onDrive = @(Get-Content $driveSt -ErrorAction SilentlyContinue)
    $phoneOk = Test-Path -LiteralPath $phone

    # Nettoyage : fichiers envoyes au telephone dont la copie de secours existe encore sur Drive
    foreach($p in $onDrive){
      if($sent -contains $p){
        $dcopy = Join-Path $driveDir (Split-Path $p -Leaf)
        if(Test-Path -LiteralPath $dcopy){ Remove-Item -LiteralPath $dcopy -Force; Log "Copie Drive supprimee (envoye au S23): $(Split-Path $p -Leaf)" }
        Set-Content $driveSt (@(Get-Content $driveSt) | ? { $_ -ne $p }) -Encoding utf8
      }
    }

    if(Test-Path -LiteralPath $src){
      Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -match '^\.(mp4|png)$' -and $sent -notcontains $_.FullName } |
        ForEach-Object {
          $f = $_
          $prev = $sizes[$f.FullName]; $sizes[$f.FullName] = $f.Length
          $stable = ($prev -eq $f.Length -and $f.LastWriteTime -lt (Get-Date).AddSeconds(-30))
          if(-not $stable){ return }

          $done = $false
          if($phoneOk){
            $dst = if($f.Extension -eq '.mp4'){ $dstVideo } else { $dstImage }
            try{
              New-Item -ItemType Directory -Force $dst | Out-Null
              Copy-Item -LiteralPath $f.FullName -Destination $dst -Force
              $copy = Join-Path $dst $f.Name
              if((Test-Path -LiteralPath $copy) -and (Get-Item -LiteralPath $copy).Length -eq $f.Length){
                Add-Content $state $f.FullName -Encoding utf8
                Log "Envoye au S23: $($f.Name)"
                $done = $true
              } else { Log "Copie S23 incomplete: $($f.Name)" }
            } catch { Log "Echec Phone Link: $($f.Name) - $($_.Exception.Message)" }
          }

          # Plan B : Phone Link n'a pas reussi apres $driveDelayMin minutes
          if(-not $done -and $f.LastWriteTime -lt (Get-Date).AddMinutes(-$driveDelayMin) -and $onDrive -notcontains $f.FullName -and (Test-Path 'G:\My Drive')){
            try{
              New-Item -ItemType Directory -Force $driveDir | Out-Null
              Copy-Item -LiteralPath $f.FullName -Destination $driveDir -Force
              $dcopy = Join-Path $driveDir $f.Name
              if((Test-Path -LiteralPath $dcopy) -and (Get-Item -LiteralPath $dcopy).Length -eq $f.Length){
                Add-Content $driveSt $f.FullName -Encoding utf8
                Log "Plan B: copie deposee sur Drive: $($f.Name)"
              }
            } catch { Log "Echec Drive: $($f.Name) - $($_.Exception.Message)" }
          }
        }
    }
  } catch { Log "Erreur: $($_.Exception.Message)" }
  Start-Sleep -Seconds 20
}
