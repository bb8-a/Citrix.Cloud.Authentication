function Get-CitrixAuthHeader
{
<#
    .SYNOPSIS
        Returns the HTTP headers needed to call a Citrix Cloud API with the current Connect-CitrixCloud session.

    .DESCRIPTION
        The Get-CitrixAuthHeader cmdlet is the supported way for the other Citrix.Cloud component modules (citrix.cloud, citrix.daas,
        citrix.monitor.service and so on) to reuse the session created by Connect-CitrixCloud. It returns a hashtable containing the
        Authorization (CwsAuth Bearer), Citrix-CustomerId and Accept headers.

        The SecureString token is converted to plain text only at the moment the header is built. If the token has expired and the
        session was created with -EnableAutoRefresh, a new token is requested automatically; otherwise an error asks you to run
        Connect-CitrixCloud again.

        Security: the returned hashtable contains the bearer token in plain text. Pass it straight to Invoke-RestMethod, and never log,
        print or store it.

    .EXAMPLE
        PS C:\> $headers = Get-CitrixAuthHeader
        PS C:\> Invoke-RestMethod -Uri "$((Get-CitrixCloudSession).BaseUri)/cvad/manage/Me" -Headers $headers

        Calls a Citrix Cloud API using the active session.

    .INPUTS
        None

    .OUTPUTS
        System.Collections.Hashtable

    .NOTES
        Copyright (c) 2024-2026 Oort Cloud Systems. All rights reserved.
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Not affiliated with or endorsed by Cloud Software Group or Citrix.

    .LINK
        Connect-CitrixCloud

    .LINK
        Get-CitrixCloudSession

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html')]
    [OutputType([hashtable])]
    param ()
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "GetCitrixAuthHeader"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block.")
            $session = Get-CitrixCloudSessionState
            if (-not $session)
            {
                $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new('Not connected to Citrix Cloud. Run Connect-CitrixCloud first.'), 'CitrixCloudNotConnected', [System.Management.Automation.ErrorCategory]::ConnectionError, $null))
            }
            if ([DateTime]::UtcNow -ge $session.ExpiresUtc)
            {
                if (-not $session.Credential)
                {
                    $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new('The Citrix Cloud token has expired. Run Connect-CitrixCloud again, or connect with -EnableAutoRefresh.'), 'CitrixCloudTokenExpired', [System.Management.Automation.ErrorCategory]::AuthenticationError, $null))
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Token expired. Refreshing for CustomerId '$($session.CustomerId)'.")
                $refreshed = Request-CitrixCloudToken -BaseUri $session.BaseUri -CustomerId $session.CustomerId -Credential $session.Credential -TimeoutSec $session.TimeoutSec -ErrorAction Stop
                # Swap in the new token first, then release the old one
                $oldToken = $session.Token
                $session.Token = $refreshed.Token
                $session.ExpiresUtc = $refreshed.ExpiresUtc
                if ($oldToken)
                {
                    $oldToken.Dispose()
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Token refreshed. Expires $($session.ExpiresUtc.ToString('o')).")
            }
            # Decrypt only at the moment the header is built. The token is never written to the verbose stream.
            $plainToken = [System.Net.NetworkCredential]::new('', $session.Token).Password
            $header = @{
                Authorization = "CwsAuth Bearer=$plainToken"
                'Citrix-CustomerId' = $session.CustomerId
                Accept = 'application/json'
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms (CustomerId: $($session.CustomerId)).")
            $PSCmdlet.WriteObject($header)
        }
        catch
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,Process block failed: $($_.Exception.Message)")
            $PSCmdlet.ThrowTerminatingError($_)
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
