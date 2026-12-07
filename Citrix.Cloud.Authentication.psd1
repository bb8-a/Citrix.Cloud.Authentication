# SPDX-License-Identifier: MIT
# Copyright (c) 2024-2026 Oort Cloud Systems. See LICENSE in the repository root.
# Not affiliated with or endorsed by Cloud Software Group or Citrix.
@{
    # Script module file associated with this manifest
    RootModule = 'Citrix.Cloud.Authentication.psm1'

    # Version number of this module
    ModuleVersion = '1.0.0'

    # Supported PSEditions (Windows PowerShell 5.1 = Desktop, PowerShell 7 = Core)
    CompatiblePSEditions = @('Desktop', 'Core')

    # ID used to uniquely identify this module
    GUID = '8976bd7f-b25c-4994-83e2-7eee70777468'

    # Author of this module
    Author = 'Oort Cloud Systems'

    # Company or vendor of this module
    CompanyName = 'Oort Cloud Systems'

    # Copyright statement for this module
    Copyright = '(c) 2024-2026 Oort Cloud Systems. All rights reserved. Licensed under the MIT License.'

    # Description of the functionality provided by this module
    Description = 'Authenticates to the Citrix Cloud REST APIs with a service principal (OAuth 2.0 client credentials) and shares the resulting session with other Citrix.Cloud component modules. Not affiliated with or endorsed by Cloud Software Group or Citrix.'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion = '5.1'

    # Functions to export from this module. Keep this list in step with the files in the public folder.
    FunctionsToExport = @(
        'Connect-CitrixCloud'
        'Disconnect-CitrixCloud'
        'Get-CitrixAuthHeader'
        'Get-CitrixCloudSession'
    )

    # Cmdlets, variables and aliases are not exported. Use explicit empty arrays rather than wildcards.
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()

    # Private data to pass to the module specified in RootModule
    PrivateData = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags = @('Citrix', 'CitrixCloud', 'REST', 'API', 'Authentication', 'OAuth', 'ServicePrincipal', 'Windows', 'Linux', 'macOS', 'PSEdition_Desktop', 'PSEdition_Core')

            # A URL to the license for this module
            LicenseUri = 'https://github.com/bb8-a/Citrix.Cloud.Authentication/blob/main/LICENSE'

            # A URL to the main website for this project
            ProjectUri = 'https://github.com/bb8-a/Citrix.Cloud.Authentication'

            # Release notes for this module
            ReleaseNotes = 'Initial release. Connect-CitrixCloud, Disconnect-CitrixCloud, Get-CitrixAuthHeader and Get-CitrixCloudSession. The session is stored in the AppDomain and shared by Citrix.Cloud component modules.'
        }
    }

    # HelpInfo URI of this module
    # HelpInfoURI = ''
}
