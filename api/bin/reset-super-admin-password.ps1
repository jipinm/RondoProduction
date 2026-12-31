$ErrorActionPreference = 'Stop'

$resetScript = Join-Path $PSScriptRoot 'reset-password.php'
$phpPath = 'E:\xampp\php\php.exe'

if (-not (Test-Path $phpPath)) {
    $phpCommand = Get-Command php -ErrorAction SilentlyContinue
    if ($null -eq $phpCommand) {
        throw 'PHP was not found. Set phpPath in this script to the XAMPP PHP executable.'
    }
    $phpPath = $phpCommand.Source
}

& $phpPath $resetScript --list
if ($LASTEXITCODE -ne 0) {
    throw 'Unable to list super-admin accounts; no password was changed.'
}

$adminId = Read-Host 'Enter the ID of the super-admin account to reset'
if ($adminId -notmatch '^\d+$') {
    throw 'The super-admin ID must be numeric.'
}

$passwordSecure = Read-Host 'New password' -AsSecureString
$confirmSecure = Read-Host 'Confirm new password' -AsSecureString
$passwordPlain = $null
$confirmPlain = $null
$previousPassword = $env:RONDO_SUPER_ADMIN_PASSWORD

try {
    $passwordBstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($passwordSecure)
    try {
        $passwordPlain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordBstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordBstr)
    }

    $confirmBstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($confirmSecure)
    try {
        $confirmPlain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($confirmBstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($confirmBstr)
    }

    if ($passwordPlain -cne $confirmPlain) {
        throw 'The passwords do not match.'
    }

    $env:RONDO_SUPER_ADMIN_PASSWORD = $passwordPlain
    & $phpPath $resetScript --reset $adminId
    if ($LASTEXITCODE -ne 0) {
        throw 'The password reset failed; see the error above.'
    }
} finally {
    if ($null -eq $previousPassword) {
        Remove-Item Env:\RONDO_SUPER_ADMIN_PASSWORD -ErrorAction SilentlyContinue
    } else {
        $env:RONDO_SUPER_ADMIN_PASSWORD = $previousPassword
    }

    $passwordPlain = $null
    $confirmPlain = $null
    $passwordSecure.Dispose()
    $confirmSecure.Dispose()
}
