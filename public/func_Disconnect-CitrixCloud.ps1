function Disconnect-CitrixCloud
{
<#
    .SYNOPSIS
        Removes the CWSAuth bearer token from interactive or non-interactive sessions.

    .DESCRIPTION
        The Disconnect-CitrixCloud cmdlet removes the session created by the Connect-CitrixCloud cmdlet. The session is shared by every
        Citrix.Cloud component module in the process, so disconnecting here disconnects all of them. This is necessary when the CwsAuth
        Bearer token expires after 60 minutes.

    .EXAMPLE
        PS C:\> Disconnect-CitrixCloud

        Clears your established connection to your Citrix Cloud tenant by disposing the cached CwsAuth bearer token and removing the session.

    .INPUTS
        None

    .OUTPUTS
        None

    .NOTES
        Copyright (c) 2024-2026 Oort Cloud Systems. All rights reserved.
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Not affiliated with or endorsed by Cloud Software Group or Citrix.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/en-us/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/en-us/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis')]
    [OutputType([void])]
    param ()
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "DisconnectCitrixCloud"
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
                # Remove the session first so no new reader can pick it up, then release the token. A stored Credential (auto-refresh)
                # belongs to the caller, so it is released from the session but not disposed.
                Set-CitrixCloudSessionState -Session $null
                if ($session.Token)
                {
                    $session.Token.Dispose()
                }
                $session.Credential = $null
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Citrix Cloud session cleared.")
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
