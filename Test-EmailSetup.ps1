<#
.SYNOPSIS
    Tests your email configuration and sends a test email

.DESCRIPTION
    This script helps verify that your Exchange Online email setup is working correctly.
    It validates your configuration and sends a test email.

.PARAMETER TestEmail
    Email address to send the test email to (defaults to sender email)

.PARAMETER UseOAuth
    Use OAuth 2.0 authentication instead of Basic Auth

.PARAMETER Interactive
    Run in interactive mode with menu options

.EXAMPLE
    .\Test-EmailSetup.ps1 -TestEmail "your-email@example.com"

.EXAMPLE
    .\Test-EmailSetup.ps1 -UseOAuth -TestEmail "test@example.com"

.EXAMPLE
    .\Test-EmailSetup.ps1 -Interactive
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$TestEmail,

    [Parameter(Mandatory = $false)]
    [switch]$UseOAuth,

    [Parameter(Mandatory = $false)]
    [switch]$Interactive
)

function Write-Banner {
    Write-Host "`n============================================" -ForegroundColor Cyan
    Write-Host "  Exchange Online Email Setup Test" -ForegroundColor Cyan
    Write-Host "============================================`n" -ForegroundColor Cyan
}

function Test-Prerequisites {
    Write-Host "Checking prerequisites..." -ForegroundColor Yellow

    $issues = @()

    # Check PowerShell version
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        $issues += "PowerShell 5.1 or later is required (Current: $($PSVersionTable.PSVersion))"
    } else {
        Write-Host "  [OK] PowerShell version: $($PSVersionTable.PSVersion)" -ForegroundColor Green
    }

    # Check if Send-ExchangeEmail.ps1 exists
    $scriptPath = Join-Path $PSScriptRoot "Send-ExchangeEmail.ps1"
    if (Test-Path $scriptPath) {
        Write-Host "  [OK] Send-ExchangeEmail.ps1 found" -ForegroundColor Green
    } else {
        $issues += "Send-ExchangeEmail.ps1 not found in $PSScriptRoot"
    }

    # Check internet connectivity
    try {
        $null = Test-NetConnection -ComputerName "smtp.office365.com" -Port 587 -InformationLevel Quiet -WarningAction SilentlyContinue
        Write-Host "  [OK] Can connect to smtp.office365.com:587" -ForegroundColor Green
    } catch {
        $issues += "Cannot connect to smtp.office365.com:587 - Check your internet connection"
    }

    if ($issues.Count -gt 0) {
        Write-Host "`nIssues found:" -ForegroundColor Red
        foreach ($issue in $issues) {
            Write-Host "  - $issue" -ForegroundColor Yellow
        }
        return $false
    }

    Write-Host "`nAll prerequisites met!" -ForegroundColor Green
    return $true
}

function Get-TestConfiguration {
    Write-Host "`n--- Configuration Setup ---`n" -ForegroundColor Cyan

    $config = @{}

    # Get sender email
    $config.From = Read-Host "Enter sender email address"

    # Get test recipient
    $defaultRecipient = $config.From
    $recipient = Read-Host "Enter test recipient email address (default: $defaultRecipient)"
    $config.To = if ([string]::IsNullOrWhiteSpace($recipient)) { $defaultRecipient } else { $recipient }

    # Choose authentication method
    Write-Host "`nAuthentication Methods:" -ForegroundColor Yellow
    Write-Host "  1. Basic Authentication (username/password)"
    Write-Host "  2. OAuth 2.0 (Azure AD app)"

    $authChoice = Read-Host "Select authentication method (1 or 2)"

    if ($authChoice -eq "2") {
        $config.UseOAuth = $true
        $config.TenantId = Read-Host "Enter Azure AD Tenant ID"
        $config.ClientId = Read-Host "Enter Application (Client) ID"

        Write-Host "`nOAuth Flow Options:" -ForegroundColor Yellow
        Write-Host "  1. Client Credentials (requires secret)"
        Write-Host "  2. Device Code (interactive)"

        $flowChoice = Read-Host "Select OAuth flow (1 or 2)"

        if ($flowChoice -eq "1") {
            $config.ClientSecret = Read-Host "Enter Client Secret" -AsSecureString
            $config.ClientSecret = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($config.ClientSecret)
            )
        } else {
            $config.UseDeviceCode = $true
        }
    } else {
        $config.UseOAuth = $false
    }

    return $config
}

function Send-TestEmail {
    param($Config)

    Write-Host "`n--- Sending Test Email ---`n" -ForegroundColor Cyan

    $testSubject = "Exchange Online Email Test - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    $testBody = @"
This is a test email from the Exchange Online SMTP Email Sender script.

Test Details:
- Sent: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
- From: $($Config.From)
- To: $($Config.To)
- Authentication: $(if ($Config.UseOAuth) { 'OAuth 2.0' } else { 'Basic Auth' })
- PowerShell Version: $($PSVersionTable.PSVersion)
- Script Location: $PSScriptRoot

If you received this email, your configuration is working correctly!
"@

    $scriptPath = Join-Path $PSScriptRoot "Send-ExchangeEmail.ps1"

    try {
        $params = @{
            From    = $Config.From
            To      = $Config.To
            Subject = $testSubject
            Body    = $testBody
        }

        if ($Config.UseOAuth) {
            $params.UseOAuth = $true
            $params.TenantId = $Config.TenantId
            $params.ClientId = $Config.ClientId

            if ($Config.UseDeviceCode) {
                $params.UseDeviceCode = $true
            } else {
                $params.ClientSecret = $Config.ClientSecret
            }
        }

        & $scriptPath @params

        Write-Host "`n[SUCCESS] Test email sent successfully!" -ForegroundColor Green
        Write-Host "Check the inbox of: $($Config.To)" -ForegroundColor Cyan

        return $true

    } catch {
        Write-Host "`n[ERROR] Failed to send test email" -ForegroundColor Red
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Yellow

        # Provide troubleshooting tips
        Write-Host "`nTroubleshooting Tips:" -ForegroundColor Cyan
        if (-not $Config.UseOAuth) {
            Write-Host "  1. Verify SMTP AUTH is enabled for the mailbox" -ForegroundColor Gray
            Write-Host "  2. If using MFA, use an App Password instead" -ForegroundColor Gray
            Write-Host "  3. Check that credentials are correct" -ForegroundColor Gray
        } else {
            Write-Host "  1. Verify Azure AD app registration is complete" -ForegroundColor Gray
            Write-Host "  2. Check that admin consent is granted for Mail.Send permission" -ForegroundColor Gray
            Write-Host "  3. Verify Tenant ID, Client ID, and Client Secret are correct" -ForegroundColor Gray
            Write-Host "  4. Review OAuth-Setup-Guide.md for detailed instructions" -ForegroundColor Gray
        }

        return $false
    }
}

function Show-Menu {
    while ($true) {
        Write-Banner

        Write-Host "What would you like to do?`n" -ForegroundColor Yellow
        Write-Host "  1. Run prerequisites check"
        Write-Host "  2. Send test email (Basic Auth)"
        Write-Host "  3. Send test email (OAuth 2.0)"
        Write-Host "  4. View documentation"
        Write-Host "  5. Exit`n"

        $choice = Read-Host "Select an option (1-5)"

        switch ($choice) {
            "1" {
                Write-Host ""
                Test-Prerequisites
                Read-Host "`nPress Enter to continue"
            }
            "2" {
                $config = Get-TestConfiguration
                $config.UseOAuth = $false
                Send-TestEmail -Config $config
                Read-Host "`nPress Enter to continue"
            }
            "3" {
                $config = Get-TestConfiguration
                $config.UseOAuth = $true
                Send-TestEmail -Config $config
                Read-Host "`nPress Enter to continue"
            }
            "4" {
                Write-Host "`nAvailable Documentation:" -ForegroundColor Cyan
                Write-Host "  - README.md: General overview and quick start"
                Write-Host "  - OAuth-Setup-Guide.md: Complete OAuth 2.0 setup instructions"
                Write-Host "  - Examples.ps1: 11 usage examples"
                Write-Host "  - config-template.ps1: Configuration template`n"
                Read-Host "Press Enter to continue"
            }
            "5" {
                Write-Host "`nGoodbye!" -ForegroundColor Cyan
                return
            }
            default {
                Write-Host "`nInvalid option. Please select 1-5." -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
    }
}

# ============================================================================
# Main Script
# ============================================================================

Write-Banner

if ($Interactive) {
    Show-Menu
} else {
    # Non-interactive mode
    if (-not (Test-Prerequisites)) {
        Write-Host "`nPlease resolve the issues above before continuing." -ForegroundColor Red
        exit 1
    }

    $config = @{
        UseOAuth = $UseOAuth
    }

    if ([string]::IsNullOrWhiteSpace($TestEmail)) {
        $config.From = Read-Host "`nEnter sender email address"
        $config.To = Read-Host "Enter test recipient email address (default: sender)"
        if ([string]::IsNullOrWhiteSpace($config.To)) {
            $config.To = $config.From
        }
    } else {
        $config.From = Read-Host "`nEnter sender email address"
        $config.To = $TestEmail
    }

    if ($UseOAuth) {
        $config.TenantId = Read-Host "Enter Azure AD Tenant ID"
        $config.ClientId = Read-Host "Enter Application (Client) ID"

        Write-Host "`nOAuth Flow: Use Device Code? (y/N)" -ForegroundColor Yellow
        $useDeviceCode = Read-Host

        if ($useDeviceCode -eq "y" -or $useDeviceCode -eq "Y") {
            $config.UseDeviceCode = $true
        } else {
            $config.ClientSecret = Read-Host "Enter Client Secret" -AsSecureString
            $config.ClientSecret = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($config.ClientSecret)
            )
        }
    }

    $result = Send-TestEmail -Config $config

    if ($result) {
        Write-Host "`nYour email setup is working correctly!" -ForegroundColor Green
        exit 0
    } else {
        Write-Host "`nEmail setup test failed. Please review the errors above." -ForegroundColor Red
        exit 1
    }
}
