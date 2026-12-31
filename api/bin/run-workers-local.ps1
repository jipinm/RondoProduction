# Runs the booking and email workers every minute for local testing. Stop with Ctrl+C.
# On a server, use two cron entries instead.
param([string]$Php = 'E:\xampp\php\php.exe')
while ($true) {
    & $Php "$PSScriptRoot\booking-reliability-worker.php"
    & $Php "$PSScriptRoot\notification-outbox-worker.php"
    Start-Sleep -Seconds 60
}
