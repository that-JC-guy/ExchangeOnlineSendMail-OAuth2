<#
.SYNOPSIS
    Example usage scenarios for Send-ExchangeEmail.ps1

.DESCRIPTION
    This file demonstrates various ways to use the Send-ExchangeEmail.ps1 script
    with different authentication methods and features.
#>

# ============================================================================
# Example 1: Basic email with credential prompt
# ============================================================================
Write-Host "`n=== Example 1: Basic Email with Credential Prompt ===" -ForegroundColor Green

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Test Email" `
    -Body "This is a simple test email."


# ============================================================================
# Example 2: Email with multiple recipients (To, CC, BCC)
# ============================================================================
Write-Host "`n=== Example 2: Multiple Recipients ===" -ForegroundColor Green

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient1@example.com", "recipient2@example.com" `
    -CC "manager@contoso.com", "team@contoso.com" `
    -BCC "archive@contoso.com" `
    -Subject "Team Update" `
    -Body "This email goes to multiple recipients with CC and BCC."


# ============================================================================
# Example 3: HTML email with stored credentials
# ============================================================================
Write-Host "`n=== Example 3: HTML Email with Stored Credentials ===" -ForegroundColor Green

# Store credentials securely (do this once)
$credential = Get-Credential -Message "Enter your Exchange Online credentials"

$htmlBody = @"
<html>
<head>
    <style>
        body { font-family: Arial, sans-serif; }
        h1 { color: #0078D4; }
        .highlight { background-color: #FFF4CE; padding: 10px; }
    </style>
</head>
<body>
    <h1>Welcome to Our Service</h1>
    <p>This is an <strong>HTML formatted</strong> email.</p>
    <div class="highlight">
        <p>Important: Please review the attached documents.</p>
    </div>
    <p>Best regards,<br>Your Team</p>
</body>
</html>
"@

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "HTML Email Example" `
    -Body $htmlBody `
    -IsBodyHtml `
    -Credential $credential


# ============================================================================
# Example 4: Email with attachments
# ============================================================================
Write-Host "`n=== Example 4: Email with Attachments ===" -ForegroundColor Green

# First, create a sample file for testing
$tempFile = "C:\Temp\sample-report.txt"
$tempDir = Split-Path $tempFile -Parent
if (-not (Test-Path $tempDir)) {
    New-Item -Path $tempDir -ItemType Directory -Force | Out-Null
}
"Sample report content" | Out-File -FilePath $tempFile

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Monthly Report" `
    -Body "Please find the attached monthly report." `
    -Attachments $tempFile `
    -Credential $credential


# ============================================================================
# Example 5: Multiple attachments
# ============================================================================
Write-Host "`n=== Example 5: Multiple Attachments ===" -ForegroundColor Green

# Create additional sample files
$attachment1 = "C:\Temp\document1.txt"
$attachment2 = "C:\Temp\document2.txt"
"Document 1 content" | Out-File -FilePath $attachment1
"Document 2 content" | Out-File -FilePath $attachment2

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -CC "backup@contoso.com" `
    -Subject "Multiple Documents" `
    -Body "Please review the attached documents." `
    -Attachments $attachment1, $attachment2 `
    -Credential $credential


# ============================================================================
# Example 6: OAuth 2.0 with Client Credentials Flow
# ============================================================================
Write-Host "`n=== Example 6: OAuth 2.0 with Client Credentials ===" -ForegroundColor Green

# Note: You must first register an app in Azure AD and configure permissions
# See OAuth-Setup-Guide.md for detailed instructions

$tenantId = "your-tenant-id-here"          # Replace with your Azure AD Tenant ID
$clientId = "your-client-id-here"          # Replace with your App Registration Client ID
$clientSecret = "your-client-secret-here"  # Replace with your App Registration Secret

<#
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "OAuth Test Email" `
    -Body "This email was sent using OAuth 2.0 authentication." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -ClientSecret $clientSecret
#>

Write-Host "OAuth example commented out - configure your Azure AD app first" -ForegroundColor Yellow


# ============================================================================
# Example 7: OAuth 2.0 with Device Code Flow (Interactive)
# ============================================================================
Write-Host "`n=== Example 7: OAuth 2.0 with Device Code Flow ===" -ForegroundColor Green

# Device Code Flow is more secure and doesn't require storing secrets
# Good for personal use or interactive scenarios

<#
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "OAuth Device Code Test" `
    -Body "This email was sent using OAuth 2.0 Device Code Flow." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -UseDeviceCode
#>

Write-Host "OAuth Device Code example commented out - configure your Azure AD app first" -ForegroundColor Yellow


# ============================================================================
# Example 8: OAuth with HTML and Attachments
# ============================================================================
Write-Host "`n=== Example 8: OAuth with HTML and Attachments ===" -ForegroundColor Green

<#
$htmlBody = @"
<html>
<body>
    <h2>Monthly Report - $(Get-Date -Format 'MMMM yyyy')</h2>
    <p>Please find the attached quarterly report.</p>
    <ul>
        <li>Sales figures</li>
        <li>Budget analysis</li>
        <li>Projections</li>
    </ul>
</body>
</html>
"@

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "executive@contoso.com" `
    -CC "finance@contoso.com" `
    -Subject "Q4 Report" `
    -Body $htmlBody `
    -IsBodyHtml `
    -Attachments "C:\Reports\Q4-2024.pdf", "C:\Reports\Budget.xlsx" `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -ClientSecret $clientSecret
#>

Write-Host "OAuth with attachments example commented out - configure your Azure AD app first" -ForegroundColor Yellow


# ============================================================================
# Example 9: OAuth with Certificate (Thumbprint)
# ============================================================================
Write-Host "`n=== Example 9: OAuth with Certificate (Thumbprint) ===" -ForegroundColor Green

# Certificate-based authentication is MORE SECURE than client secrets
# The private key never leaves your system
# See OAuth-Setup-Guide.md for certificate setup instructions

$certThumbprint = "A1B2C3D4E5F6789012345678901234567890ABCD"  # Replace with your certificate thumbprint

<#
# First, verify the certificate is installed
$cert = Get-ChildItem Cert:\CurrentUser\My\$certThumbprint
if ($cert) {
    Write-Host "Certificate found: $($cert.Subject)" -ForegroundColor Green
    Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Gray
    Write-Host "  Expires: $($cert.NotAfter)" -ForegroundColor Gray
    Write-Host "  Has Private Key: $($cert.HasPrivateKey)" -ForegroundColor Gray
} else {
    Write-Host "Certificate not found!" -ForegroundColor Red
}

# Send email using certificate thumbprint
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "OAuth Certificate Test" `
    -Body "This email was sent using OAuth 2.0 with certificate authentication (thumbprint)." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -CertificateThumbprint $certThumbprint
#>

Write-Host "OAuth certificate example commented out - configure certificate first" -ForegroundColor Yellow


# ============================================================================
# Example 10: OAuth with Certificate (File Path)
# ============================================================================
Write-Host "`n=== Example 10: OAuth with Certificate (File Path) ===" -ForegroundColor Green

# Using a certificate file (.pfx) instead of certificate store
# Useful when certificate isn't installed in Windows certificate store

$certPath = "C:\SecureCerts\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString "YourSecurePassword123!" -AsPlainText -Force

<#
# Verify certificate file exists
if (Test-Path $certPath) {
    Write-Host "Certificate file found: $certPath" -ForegroundColor Green

    # Load and verify certificate
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($certPath, $certPassword)
    Write-Host "  Subject: $($cert.Subject)" -ForegroundColor Gray
    Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Gray
    Write-Host "  Expires: $($cert.NotAfter)" -ForegroundColor Gray
} else {
    Write-Host "Certificate file not found!" -ForegroundColor Red
}

# Send email using certificate file
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "OAuth Certificate File Test" `
    -Body "This email was sent using OAuth 2.0 with certificate file authentication." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -CertificatePath $certPath `
    -CertificatePassword $certPassword
#>

Write-Host "OAuth certificate file example commented out - configure certificate first" -ForegroundColor Yellow


# ============================================================================
# Example 11: Secure credential storage using Windows Credential Manager
# ============================================================================
Write-Host "`n=== Example 11: Secure Credential Storage ===" -ForegroundColor Green

# Install CredentialManager module if needed
if (-not (Get-Module -ListAvailable -Name CredentialManager)) {
    Write-Host "Installing CredentialManager module..." -ForegroundColor Yellow
    Install-Module -Name CredentialManager -Scope CurrentUser -Force
}

# Store credentials securely (do this once)
<#
$cred = Get-Credential -Message "Enter Exchange Online credentials"
New-StoredCredential -Target "ExchangeOnlineSMTP" -UserName $cred.UserName -Password $cred.Password -Persist LocalMachine
#>

# Retrieve and use stored credentials
<#
$storedCred = Get-StoredCredential -Target "ExchangeOnlineSMTP"
if ($storedCred) {
    .\Send-ExchangeEmail.ps1 `
        -From $storedCred.UserName `
        -To "recipient@example.com" `
        -Subject "Test with Stored Credentials" `
        -Body "This email uses credentials from Windows Credential Manager." `
        -Credential $storedCred
}
#>

Write-Host "Credential Manager example commented out - uncomment to use" -ForegroundColor Yellow


# ============================================================================
# Example 12: Batch sending with error handling
# ============================================================================
Write-Host "`n=== Example 12: Batch Email Sending ===" -ForegroundColor Green

$recipients = @(
    @{ Email = "user1@example.com"; Name = "John Doe" }
    @{ Email = "user2@example.com"; Name = "Jane Smith" }
    @{ Email = "user3@example.com"; Name = "Bob Johnson" }
)

<#
foreach ($recipient in $recipients) {
    try {
        $personalizedBody = "Hello $($recipient.Name),`n`nThis is your personalized message.`n`nBest regards"

        .\Send-ExchangeEmail.ps1 `
            -From "sender@contoso.com" `
            -To $recipient.Email `
            -Subject "Personalized Message for $($recipient.Name)" `
            -Body $personalizedBody `
            -Credential $credential `
            -ErrorAction Stop

        Write-Host "Successfully sent to $($recipient.Email)" -ForegroundColor Green
        Start-Sleep -Seconds 1  # Rate limiting

    } catch {
        Write-Host "Failed to send to $($recipient.Email): $($_.Exception.Message)" -ForegroundColor Red
        # Log the error or handle it appropriately
    }
}
#>

Write-Host "Batch sending example commented out - uncomment to use" -ForegroundColor Yellow


# ============================================================================
# Example 13: Using with App Password (for MFA-enabled accounts)
# ============================================================================
Write-Host "`n=== Example 13: Using App Password for MFA Accounts ===" -ForegroundColor Green

<#
# If your account has MFA enabled, generate an App Password from:
# https://mysignins.microsoft.com/security-info

$username = "sender@contoso.com"
$appPassword = "xxxx-xxxx-xxxx-xxxx"  # Replace with your generated app password

$securePassword = ConvertTo-SecureString $appPassword -AsPlainText -Force
$appPasswordCred = New-Object System.Management.Automation.PSCredential($username, $securePassword)

.\Send-ExchangeEmail.ps1 `
    -From $username `
    -To "recipient@example.com" `
    -Subject "Email sent with App Password" `
    -Body "This email was sent using an App Password for MFA-enabled account." `
    -Credential $appPasswordCred
#>

Write-Host "App Password example commented out - replace credentials to use" -ForegroundColor Yellow


# ============================================================================
# Clean up sample files
# ============================================================================
Write-Host "`nCleaning up sample files..." -ForegroundColor Gray
Remove-Item "C:\Temp\sample-report.txt" -ErrorAction SilentlyContinue
Remove-Item "C:\Temp\document1.txt" -ErrorAction SilentlyContinue
Remove-Item "C:\Temp\document2.txt" -ErrorAction SilentlyContinue

Write-Host "`nAll examples completed! Uncomment the examples you want to test." -ForegroundColor Cyan
Write-Host "Remember to replace placeholder values (email addresses, Azure AD IDs, etc.) with your actual values.`n" -ForegroundColor Yellow
