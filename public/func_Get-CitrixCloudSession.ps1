function Get-CitrixCloudSession
{
<#
    .SYNOPSIS
        Returns non-secret details about the current Connect-CitrixCloud session.

    .DESCRIPTION
        The Get-CitrixCloudSession cmdlet returns the CustomerId, BaseUri, token expiry and auto-refresh state of the active Citrix
        Cloud session. It never returns the token or the credential. The other Citrix.Cloud component modules use it to find the
        correct API host (for example api.cloud.com or api.citrixcloud.jp) and call Get-CitrixAuthHeader for the headers.

        Nothing is returned when there is no active session.

    .EXAMPLE
        PS C:\> Get-CitrixCloudSession

        Shows the customer, API host and expiry time of the active session.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject

    .NOTES
        Copyright (c) 2024-2026 Oort Cloud Systems. All rights reserved.
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Not affiliated with or endorsed by Cloud Software Group or Citrix.

    .LINK
        Connect-CitrixCloud

    .LINK
        Get-CitrixAuthHeader

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html')]
    [OutputType([pscustomobject])]
    param ()
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "GetCitrixCloudSession"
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
            if ($session)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    CustomerId = $session.CustomerId
                    BaseUri = $session.BaseUri
                    ExpiresUtc = $session.ExpiresUtc
                    IsExpired = ([DateTime]::UtcNow -ge $session.ExpiresUtc)
                    AutoRefresh = [bool]$session.Credential
                })
            }
            else
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,No active Citrix Cloud session.")
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms.")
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
