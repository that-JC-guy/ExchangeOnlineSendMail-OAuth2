<#
.SYNOPSIS
    Configuration template for Send-ExchangeEmail.ps1

.DESCRIPTION
    Copy this file to config.ps1 and fill in your values.
    Add config.ps1 to .gitignore to keep credentials secure.

    DO NOT commit this file with real credentials!
#>

# ============================================================================
# BASIC AUTHENTICATION SETTINGS
# ============================================================================

# Your Exchange Online sender email
$SenderEmail = "sender@contoso.com"

# Uncomment to store credentials (use securely)
# $Username = "sender@contoso.com"
# $Password = ConvertTo-SecureString "your-password-or-app-password" -AsPlainText -Force
# $Credential = New-Object System.Management.Automation.PSCredential($Username, $Password)


# ============================================================================
# OAUTH 2.0 SETTINGS
# ============================================================================

# Azure AD Tenant ID
# Find at: Azure Portal > Azure AD > Overview > Tenant ID
$TenantId = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# Azure AD Application (Client) ID
# Find at: Azure Portal > App registrations > Your App > Application (client) ID
$ClientId = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# Azure AD Application Client Secret
# Create at: Azure Portal > App registrations > Your App > Certificates & secrets
# IMPORTANT: Store this securely! Never commit to source control.
$ClientSecret = "your-client-secret-here"

# ============================================================================
# CERTIFICATE-BASED AUTHENTICATION (RECOMMENDED for Production)
# ============================================================================

# Certificate authentication is MORE SECURE than client secrets
# Choose ONE of the following methods:

# Method 1: Certificate Thumbprint (from Windows Certificate Store)
# Find with: Get-ChildItem Cert:\CurrentUser\My | Format-List Subject, Thumbprint
$CertificateThumbprint = "A1B2C3D4E5F6789012345678901234567890ABCD"

# Method 2: Certificate File Path (PFX file)
$CertificatePath = "C:\SecureCerts\EmailSenderApp.pfx"
$CertificatePassword = ConvertTo-SecureString "YourCertPassword" -AsPlainText -Force


# ============================================================================
# SMTP SETTINGS (Optional - defaults work for Exchange Online)
# ============================================================================

$SmtpServer = "smtp.office365.com"
$SmtpPort = 587


# ============================================================================
# COMMON RECIPIENTS (Optional - for convenience)
# ============================================================================

$DefaultRecipients = @{
    IT_Team       = @("admin1@contoso.com", "admin2@contoso.com")
    Management    = @("manager1@contoso.com", "manager2@contoso.com")
    Support       = "support@contoso.com"
    Notifications = "notifications@contoso.com"
}


# ============================================================================
# USAGE EXAMPLES WITH THIS CONFIG
# ============================================================================

<#

# Example 1: Basic Auth with stored credentials
.\Send-ExchangeEmail.ps1 `
    -From $SenderEmail `
    -To "recipient@example.com" `
    -Subject "Test Email" `
    -Body "Hello World" `
    -Credential $Credential

# Example 2: OAuth with Client Secret
.\Send-ExchangeEmail.ps1 `
    -From $SenderEmail `
    -To "recipient@example.com" `
    -Subject "OAuth Test" `
    -Body "Sent via OAuth" `
    -UseOAuth `
    -TenantId $TenantId `
    -ClientId $ClientId `
    -ClientSecret $ClientSecret

# Example 3: OAuth with Certificate (Thumbprint) - RECOMMENDED
.\Send-ExchangeEmail.ps1 `
    -From $SenderEmail `
    -To "recipient@example.com" `
    -Subject "OAuth Certificate Test" `
    -Body "Sent via OAuth with Certificate" `
    -UseOAuth `
    -TenantId $TenantId `
    -ClientId $ClientId `
    -CertificateThumbprint $CertificateThumbprint

# Example 4: OAuth with Certificate (File Path)
.\Send-ExchangeEmail.ps1 `
    -From $SenderEmail `
    -To "recipient@example.com" `
    -Subject "OAuth Certificate File Test" `
    -Body "Sent via OAuth with Certificate File" `
    -UseOAuth `
    -TenantId $TenantId `
    -ClientId $ClientId `
    -CertificatePath $CertificatePath `
    -CertificatePassword $CertificatePassword

# Example 5: Using predefined recipient groups
.\Send-ExchangeEmail.ps1 `
    -From $SenderEmail `
    -To $DefaultRecipients.IT_Team `
    -CC $DefaultRecipients.Management `
    -Subject "System Alert" `
    -Body "Important notification for IT team" `
    -UseOAuth `
    -TenantId $TenantId `
    -ClientId $ClientId `
    -ClientSecret $ClientSecret

#>


# ============================================================================
# SECURE CREDENTIAL STORAGE OPTIONS
# ============================================================================

<#

# Option 1: Export/Import Encrypted Credential
# Export (do this once):
$cred = Get-Credential
$cred | Export-Clixml -Path "$PSScriptRoot\credential.xml"

# Import (use in scripts):
$Credential = Import-Clixml -Path "$PSScriptRoot\credential.xml"


# Option 2: Windows Credential Manager
# Requires CredentialManager module:
# Install-Module -Name CredentialManager -Scope CurrentUser

# Store (do this once):
New-StoredCredential -Target "ExchangeOnlineSMTP" -UserName "sender@contoso.com" -Password "your-password"

# Retrieve (use in scripts):
$Credential = Get-StoredCredential -Target "ExchangeOnlineSMTP"


# Option 3: Azure Key Vault (Enterprise)
# Requires Az.KeyVault module:
# Install-Module -Name Az.KeyVault -Scope CurrentUser

# Retrieve secret:
$secret = Get-AzKeyVaultSecret -VaultName "YourVault" -Name "EmailClientSecret" -AsPlainText
$ClientSecret = $secret


# Option 4: Environment Variables
# Set once (persists across sessions):
[Environment]::SetEnvironmentVariable("AZURE_TENANT_ID", "your-tenant-id", "User")
[Environment]::SetEnvironmentVariable("AZURE_CLIENT_ID", "your-client-id", "User")
[Environment]::SetEnvironmentVariable("AZURE_CLIENT_SECRET", "your-secret", "User")

# Use in scripts:
$TenantId = $env:AZURE_TENANT_ID
$ClientId = $env:AZURE_CLIENT_ID
$ClientSecret = $env:AZURE_CLIENT_SECRET

#>


# ============================================================================
# VALIDATION HELPER FUNCTIONS
# ============================================================================

function Test-EmailConfiguration {
    <#
    .SYNOPSIS
        Validates the email configuration settings
    #>

    Write-Host "`nValidating Email Configuration..." -ForegroundColor Cyan

    $issues = @()

    # Check sender email
    if ([string]::IsNullOrWhiteSpace($SenderEmail) -or $SenderEmail -eq "sender@contoso.com") {
        $issues += "Sender email not configured"
    }

    # Check OAuth settings if using OAuth
    if ($TenantId -eq "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx") {
        $issues += "Tenant ID not configured"
    }

    if ($ClientId -eq "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx") {
        $issues += "Client ID not configured"
    }

    if ($ClientSecret -eq "your-client-secret-here") {
        $issues += "Client Secret not configured"
    }

    # Report results
    if ($issues.Count -eq 0) {
        Write-Host "Configuration validated successfully!" -ForegroundColor Green
        return $true
    } else {
        Write-Host "Configuration issues found:" -ForegroundColor Red
        foreach ($issue in $issues) {
            Write-Host "  - $issue" -ForegroundColor Yellow
        }
        return $false
    }
}


# ============================================================================
# QUICK SEND HELPER FUNCTION
# ============================================================================

function Send-QuickEmail {
    <#
    .SYNOPSIS
        Quick email sending using config settings

    .EXAMPLE
        Send-QuickEmail -To "user@example.com" -Subject "Test" -Body "Hello"
    #>

    param(
        [Parameter(Mandatory = $true)]
        [string[]]$To,

        [Parameter(Mandatory = $true)]
        [string]$Subject,

        [Parameter(Mandatory = $true)]
        [string]$Body,

        [string[]]$CC,
        [string[]]$BCC,
        [string[]]$Attachments,
        [switch]$IsBodyHtml,
        [switch]$UseBasicAuth
    )

    $scriptPath = Join-Path $PSScriptRoot "Send-ExchangeEmail.ps1"

    if (-not (Test-Path $scriptPath)) {
        throw "Send-ExchangeEmail.ps1 not found in $PSScriptRoot"
    }

    if ($UseBasicAuth) {
        & $scriptPath `
            -From $SenderEmail `
            -To $To `
            -CC $CC `
            -BCC $BCC `
            -Subject $Subject `
            -Body $Body `
            -Attachments $Attachments `
            -IsBodyHtml:$IsBodyHtml `
            -Credential $Credential
    } else {
        & $scriptPath `
            -From $SenderEmail `
            -To $To `
            -CC $CC `
            -BCC $BCC `
            -Subject $Subject `
            -Body $Body `
            -Attachments $Attachments `
            -IsBodyHtml:$IsBodyHtml `
            -UseOAuth `
            -TenantId $TenantId `
            -ClientId $ClientId `
            -ClientSecret $ClientSecret
    }
}


# ============================================================================
# INSTRUCTIONS
# ============================================================================

<#

TO USE THIS CONFIGURATION:

1. Copy this file:
   Copy-Item config-template.ps1 config.ps1

2. Edit config.ps1 and fill in your values:
   - $SenderEmail
   - $TenantId (for OAuth)
   - $ClientId (for OAuth)
   - $ClientSecret (for OAuth)

3. Add to .gitignore (if using git):
   echo "config.ps1" >> .gitignore

4. Import in your scripts:
   . .\config.ps1

   # Then send emails easily:
   Send-QuickEmail -To "user@example.com" -Subject "Test" -Body "Hello"

5. Test your configuration:
   . .\config.ps1
   Test-EmailConfiguration

#>
