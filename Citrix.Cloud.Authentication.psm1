<#
    Copyright (c) 2024-2026 Oort Cloud Systems. See LICENSE in the repository root.
    Not affiliated with or endorsed by Cloud Software Group or Citrix.
    Module Name: Citrix.Cloud.Authentication
    Description: Cross-platform (Windows PowerShell 5.1, and PowerShell 7 on Windows, macOS and Linux) module for authenticating to the Citrix Cloud REST APIs using a service principal (OAuth 2.0 client credentials grant). 
                 The other Citrix.Cloud component modules list this module under RequiredModules and call Get-CitrixAuthHeader / Get-CitrixCloudSession to reuse the session. The session itself is NOT kept in script
                 scope. It is parked in the AppDomain under this key (see priv_Get/Set-CitrixCloudSessionState) so it survives Import-Module -Force and is shared by every runspace in the process. Never Global.

    SECURITY NOTE: Token and credential protection
    The Citrix Cloud bearer token is held in memory as a SecureString for the lifetime of the session. It is never written to disk.
        - Windows (PowerShell 5.1 and 7): SecureString contents are encrypted in memory using DPAPI.
        - macOS and Linux: .NET does not encrypt SecureString in memory. It prevents accidental exposure in logs, transcripts and output, but it is NOT protection against memory inspection, core dumps, swap, or 
          a user with root or debugger access to the process.

    Get-CitrixAuthHeader converts the token to plain text only at the moment the header is built. Callers must not log, print or store the returned header.
    Connecting with -EnableAutoRefresh also keeps the service principal credential in memory for the life of the session. Avoid it on shared or untrusted hosts, and run Disconnect-CitrixCloud when finished.
    The session is shared by every Citrix.Cloud component module and every runspace in the PowerShell process. Any code running in the same process can read it, so module separation is not a security boundary.
    Store the service principal Client ID and secret in a secret manager (for example Microsoft.PowerShell.SecretManagement), not in scripts.
#>

$script:CitrixCloudSessionKey = 'Citrix.Cloud.RestApi.Session'

# Documented hosts: https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html
$script:CitrixCloudHosts = @{
    Default = 'https://api.cloud.com'
    Japan = 'https://api.citrixcloud.jp'
}

# Treat the token as expired slightly early to avoid using it right at the edge of its lifetime
$script:TokenExpirySkewSeconds = 60

# Windows PowerShell 5.1 does not negotiate TLS 1.2 by default on older .NET configurations
if ($PSVersionTable.PSVersion.Major -lt 6)
{
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

# SecretManagement and SecretStore are recommended, not required. Warn only: never throw and never install automatically.
$secretModuleNames = @('Microsoft.PowerShell.SecretManagement', 'Microsoft.PowerShell.SecretStore')
$missingSecretModules = @($secretModuleNames | Where-Object { -not (Get-Module -ListAvailable -Name $_) })
if ($missingSecretModules.Count -gt 0)
{
    Write-Warning ("Citrix.Cloud.Authentication: recommended module(s) not found: {0}. They are used to store the Citrix Cloud service principal secret securely and are not required to import this module. To install, run: Install-Module -Name {0} -Scope CurrentUser. Microsoft.PowerShell.SecretStore is a local vault, so you can skip it if you use another SecretManagement vault." -f ($missingSecretModules -join ', '))
}

# Join-Path and $PSScriptRoot keep this working on Linux/macOS, where paths are case-sensitive and use '/'
$privateFiles = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'private') -Filter 'priv_*.ps1' -File -Recurse -ErrorAction SilentlyContinue)
$publicFiles  = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'public')  -Filter 'func_*.ps1' -File -Recurse -ErrorAction SilentlyContinue)

# Private helpers first, then public cmdlets
foreach ($file in ($privateFiles + $publicFiles))
{
    try
    {
        . $file.FullName
    }
    catch
    {
        throw "Failed to load '$($file.FullName)': $($_.Exception.Message)"
    }
}
if ($publicFiles.Count -gt 0)
{
    Export-ModuleMember -Function ($publicFiles.BaseName | ForEach-Object { ($_ -split '_', 2)[1] })
}
