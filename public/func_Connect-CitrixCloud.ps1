function Connect-CitrixCloud
{
<#
    .SYNOPSIS
        Creates a CwsAuth bearer token for Citrix Cloud using a service principal.

    .DESCRIPTION
        The Connect-CitrixCloud cmdlet uses Invoke-RestMethod to perform an OAuth 2.0 client credentials grant against the Citrix Cloud
        API. The resulting CwsAuth bearer token is kept as a SecureString in the AppDomain (not script scope), so it survives
        Import-Module -Force and can be reused by the other Citrix.Cloud component modules through Get-CitrixAuthHeader. The token is
        valid for the lifetime reported by Citrix Cloud (normally 60 minutes).

        The service principal's Client ID and secret are supplied as a PSCredential (UserName = Client ID, Password = Client Secret).
        Create the service principal in Citrix Cloud under Identity and Access Management > API Access, and store the secret in a
        secret manager (for example the Microsoft.PowerShell.SecretManagement module), as it is only displayed once.

        Note: on macOS and Linux, .NET does not encrypt SecureString in memory. It prevents accidental exposure in logs and output,
        but it is not protection against memory inspection.

    .PARAMETER CustomerId
        The unique Citrix Cloud customer ID. It is shown in the top-right corner of the console, underneath your user name.
        A service principal belongs to a single customer.

    .PARAMETER Credential
        A PSCredential where UserName is the service principal Client ID and Password is the Client Secret.

    .PARAMETER Region
        Default uses https://api.cloud.com. Japan uses https://api.citrixcloud.jp for Citrix Cloud accounts set to the Japan region.

    .PARAMETER BaseUri
        Optional https base URI that overrides Region (for example for another Citrix Cloud environment).

    .PARAMETER TimeoutSec
        Request timeout in seconds. Defaults to 30.

    .PARAMETER EnableAutoRefresh
        Keeps the credential in the session (as a PSCredential) so an expired token can be refreshed automatically.
        Off by default; without it, an expired token requires running Connect-CitrixCloud again.

    .PARAMETER PassThru
        Returns non-secret session details (CustomerId, BaseUri, ExpiresUtc). The token is never returned.

    .EXAMPLE
        PS C:\> Connect-CitrixCloud -CustomerId 'abc123' -Credential (Get-Credential -Message 'Client ID and Secret')

        Prompts for the service principal Client ID and secret and connects to Citrix Cloud.

    .EXAMPLE
        PS C:\> Set-SecretStoreConfiguration -PasswordTimeout 3600
        PS C:\> Register-SecretVault -Name LocalStore -ModuleName Microsoft.PowerShell.SecretStore -DefaultVault
        PS C:\> Set-Secret -Name CitrixClientId -Secret (Read-Host -Prompt 'Citrix Client ID')
        PS C:\> Set-Secret -Name CitrixClientSecret -Secret (Read-Host -Prompt 'Citrix Client Secret' -AsSecureString)
        PS C:\> $cred = [pscredential]::new((Get-Secret -Name CitrixClientId -AsPlainText), (Get-Secret -Name CitrixClientSecret))
        PS C:\> Connect-CitrixCloud -CustomerId 'abc123' -Credential $cred -EnableAutoRefresh -Verbose

        Stores the client ID and secret in SecretManagement (the secret as a SecureString), reads them back into a PSCredential and
        connects with automatic token refresh enabled.

    .INPUTS
        System.String (CustomerId, by property name)

    .OUTPUTS
        None by default.
        System.Management.Automation.PSCustomObject when -PassThru is used.

    .NOTES
        Copyright (c) 2024-2026 Oort Cloud Systems. All rights reserved.
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Not affiliated with or endorsed by Cloud Software Group or Citrix.

    .LINK
        Disconnect-CitrixCloud

    .LINK
        Get-CitrixAuthHeader

    .LINK
        Get-CitrixCloudSession

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Low', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$CustomerId,
        # UserName = Client ID, Password = Client Secret
        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNull()]
        [pscredential]$Credential,
        [ValidateSet('Default', 'Japan')]
        [string]$Region = 'Default',
        [ValidateScript({ $_.IsAbsoluteUri -and $_.Scheme -eq 'https' })]
        [uri]$BaseUri,
        [ValidateRange(5, 300)]
        [int]$TimeoutSec = 30,
        [switch]$EnableAutoRefresh,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "ConnectCitrixCloud"
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Begin block completed in $($sw.ElapsedMilliseconds) ms.")
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $sw.Stop()
        }
    }
    process
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block for CustomerId '$CustomerId'.")
            if ($PSCmdlet.Stopping)
            {
                return
            }
            if ($PSBoundParameters.ContainsKey('BaseUri'))
            {
                $base = $BaseUri.GetLeftPart([System.UriPartial]::Authority)
            }
            else
            {
                $base = $script:CitrixCloudHosts[$Region]
            }
            if (-not $PSCmdlet.ShouldProcess("Citrix Cloud customer '$CustomerId' at '$base'", 'Request token and replace session.'))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $result = Request-CitrixCloudToken -BaseUri $base -CustomerId $CustomerId -Credential $Credential -TimeoutSec $TimeoutSec -ErrorAction Stop
            $credentialToKeep = $null
            if ($EnableAutoRefresh)
            {
                $credentialToKeep = $Credential
            }
            # Replacing an existing session is allowed (reconnect / switch tenant). Publish the new session first, then release the
            # old token, so a concurrent reader in another runspace never sees a disposed token.
            $previousSession = Get-CitrixCloudSessionState
            $session = [hashtable]::Synchronized(@{
                CustomerId = $CustomerId
                BaseUri = $base
                Token = $result.Token
                ExpiresUtc = $result.ExpiresUtc
                TimeoutSec = $TimeoutSec
                Credential = $credentialToKeep
            })
            Set-CitrixCloudSessionState -Session $session
            if ($previousSession -and $previousSession.Token)
            {
                $previousSession.Token.Dispose()
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Connected. Token expires $($result.ExpiresUtc.ToString('o')).")
            if ($PassThru)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    CustomerId = $CustomerId
                    BaseUri = $base
                    ExpiresUtc = $result.ExpiresUtc
                })
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms.")
        }
        catch
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,Process block failed: $($_.Exception.Message)")
            $err = [System.Management.Automation.ErrorRecord]::new($_.Exception, 'CitrixCloudAuthFailed', [System.Management.Automation.ErrorCategory]::AuthenticationError, $CustomerId)
            $PSCmdlet.ThrowTerminatingError($err)
        }
        finally
        {
            $sw.Stop()
        }
    }
    end
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start end block.")
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,End block completed in $($sw.ElapsedMilliseconds) ms. Finished $cmdName.")
        }
        catch
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,End block failed: $($_.Exception.Message)")
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $sw.Stop()
        }
    }
}
