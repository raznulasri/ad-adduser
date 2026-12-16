Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Pastikan modul Active Directory dimuatkan
Import-Module ActiveDirectory -ErrorAction SilentlyContinue

# ==========================================
# 1. KONFIGURASI FORM UTAMA
# ==========================================
$form = New-Object System.Windows.Forms.Form
$form.Text = "Cipta Akaun Pengguna Active Directory"
$form.Size = New-Object System.Drawing.Size(560, 830)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

$yPos = 20
$controls = @{}
$isClearing = $false

function Add-InputField {
    param (
        [string]$Key,
        [string]$LabelText,
        [string]$DefaultValue = "",
        [bool]$IsPassword = $false,
        [bool]$IsDropdown = $false,
        [string[]]$DropdownItems = @()
    )

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $LabelText
    $lbl.Location = New-Object System.Drawing.Point(25, $script:yPos)
    $lbl.Size = New-Object System.Drawing.Size(165, 25)
    $form.Controls.Add($lbl)

    if ($IsDropdown) {
        $inputCtrl = New-Object System.Windows.Forms.ComboBox
        $inputCtrl.DropDownStyle = "DropDown"
        $inputCtrl.Items.AddRange($DropdownItems)
        $inputCtrl.Text = $DefaultValue
    } else {
        $inputCtrl = New-Object System.Windows.Forms.TextBox
        $inputCtrl.Text = $DefaultValue
        if ($IsPassword) {
            $inputCtrl.UseSystemPasswordChar = $true
        }
    }

    $inputCtrl.Location = New-Object System.Drawing.Point(200, ($script:yPos - 3))
    $inputCtrl.Size = New-Object System.Drawing.Size(315, 25)
    $form.Controls.Add($inputCtrl)

    $script:controls[$Key] = $inputCtrl
    $script:yPos += 35
}

# Gabungkan OU (tanpa DC) dengan Domain (menjadi DC=gagah,DC=net) di belakang tabir
function Resolve-FullOUPath {
    param (
        [string]$OUInput,
        [string]$DomainName
    )

    $ouTrimmed = $OUInput.Trim().TrimEnd(",")
    if ($ouTrimmed -match "(?i)(^|,)DC=") {
        return $ouTrimmed
    }

    $dcParts = @()
    foreach ($part in ($DomainName.Trim() -split "\.")) {
        if (-not [string]::IsNullOrWhiteSpace($part)) {
            $dcParts += "DC=$part"
        }
    }

    if ($dcParts.Count -gt 0) {
        return "$ouTrimmed,$($dcParts -join ',')"
    }

    return $ouTrimmed
}

# ==========================================
# 2. MEDAN INPUT BORANG
# ==========================================
Add-InputField -Key "FirstName"  -LabelText "First Name:"                   -DefaultValue "Raznul Asri"
Add-InputField -Key "LastName"   -LabelText "Last Name:"                    -DefaultValue "Abdul Razak"
Add-InputField -Key "Username"   -LabelText "Username (Logon):"             -DefaultValue "raznul.razak"
Add-InputField -Key "StaffID"    -LabelText "Staff ID:"                     -DefaultValue "A123457"
Add-InputField -Key "Title"      -LabelText "Jawatan (Title):"              -DefaultValue "Senior HR Executive"
Add-InputField -Key "Department" -LabelText "Jabatan (Dept):"               -DefaultValue "HR"
Add-InputField -Key "Division"   -LabelText "Division:"                     -DefaultValue "Corporate Services"
Add-InputField -Key "Office"     -LabelText "Pejabat (Office):"             -DefaultValue "HQ"
Add-InputField -Key "Fax"        -LabelText "HOD:"                          -DefaultValue "Kyo Kusanagi"
Add-InputField -Key "Manager"    -LabelText "Direct Supervisor(Username):"  -DefaultValue "ahmad.muzaffar"
Add-InputField -Key "Company"    -LabelText "Syarikat:"                     -DefaultValue "Kukuh Global Sdn Bhd"
Add-InputField -Key "City"       -LabelText "Bandar:"                       -DefaultValue "Petaling Jaya"
Add-InputField -Key "State"      -LabelText "Negeri (State):"               -DefaultValue "Selangor"
Add-InputField -Key "Domain"     -LabelText "Domain:"                       -DefaultValue "gagah.net"

$ouList = @(
    "OU=HR,OU=EndUsers",
    "OU=IT,OU=EndUsers",
    "OU=Finance,OU=EndUsers",
    "OU=Operations,OU=EndUsers"
)
Add-InputField -Key "OUPath"     -LabelText "OU Path:"            -DefaultValue "OU=HR,OU=EndUsers" -IsDropdown $true -DropdownItems $ouList
Add-InputField -Key "Password"   -LabelText "Password Sementara:" -IsPassword $true

# Auto-jana Username apabila FirstName atau LastName ditaip
$autoUsername = {
    if ($script:isClearing) { return }

    $fnText = $controls["FirstName"].Text.Trim()
    $lnText = $controls["LastName"].Text.Trim()

    if ($fnText -and $lnText) {
        $fn = $fnText.Split(" ")[0].ToLower()
        $ln = $lnText.Split(" ")[-1].ToLower()
        $controls["Username"].Text = "$fn.$ln"
    }
}
$controls["FirstName"].Add_TextChanged($autoUsername)
$controls["LastName"].Add_TextChanged($autoUsername)

# ==========================================
# 3. BUTANG TINDAKAN & KOTAK OUTPUT
# ==========================================
$btnCreate = New-Object System.Windows.Forms.Button
$btnCreate.Text = "Cipta Akaun AD"
$btnCreate.Location = New-Object System.Drawing.Point(200, ($yPos + 5))
$btnCreate.Size = New-Object System.Drawing.Size(120, 35)
$btnCreate.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)
$btnCreate.ForeColor = [System.Drawing.Color]::White
$btnCreate.FlatStyle = "Flat"
$btnCreate.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnCreate)

$btnCopy = New-Object System.Windows.Forms.Button
$btnCopy.Text = "Salin Output"
$btnCopy.Location = New-Object System.Drawing.Point(328, ($yPos + 5))
$btnCopy.Size = New-Object System.Drawing.Size(95, 35)
$btnCopy.Enabled = $false
$form.Controls.Add($btnCopy)

$btnClear = New-Object System.Windows.Forms.Button
$btnClear.Text = "Clear"
$btnClear.Location = New-Object System.Drawing.Point(431, ($yPos + 5))
$btnClear.Size = New-Object System.Drawing.Size(84, 35)
$form.Controls.Add($btnClear)

$yPos += 50

$txtOutput = New-Object System.Windows.Forms.TextBox
$txtOutput.Multiline = $true
$txtOutput.ScrollBars = "Vertical"
$txtOutput.ReadOnly = $true
$txtOutput.Location = New-Object System.Drawing.Point(25, $yPos)
$txtOutput.Size = New-Object System.Drawing.Size(490, 150)
$txtOutput.Font = New-Object System.Drawing.Font("Consolas", 9)
$txtOutput.BackColor = [System.Drawing.Color]::WhiteSmoke
$form.Controls.Add($txtOutput)

# ==========================================
# 4. LOGIK BUTANG & SEMAKAN AKAUN SEDIA ADA
# ==========================================
$btnCreate.Add_Click({
    $FirstName  = $controls["FirstName"].Text.Trim()
    $LastName   = $controls["LastName"].Text.Trim()
    $Username   = $controls["Username"].Text.Trim()
    $StaffID    = $controls["StaffID"].Text.Trim()
    $Title      = $controls["Title"].Text.Trim()
    $Department = $controls["Department"].Text.Trim()
    $Division   = $controls["Division"].Text.Trim()
    $Office     = $controls["Office"].Text.Trim()
    $Fax        = $controls["Fax"].Text.Trim()
    $Manager    = $controls["Manager"].Text.Trim()
    $Company    = $controls["Company"].Text.Trim()
    $City       = $controls["City"].Text.Trim()
    $State      = $controls["State"].Text.Trim()
    $Domain     = $controls["Domain"].Text.Trim()
    $FullOUPath = Resolve-FullOUPath -OUInput $controls["OUPath"].Text -DomainName $Domain
    $PlainPass  = $controls["Password"].Text

    # Validasi input asas
    if ([string]::IsNullOrWhiteSpace($FirstName) -or [string]::IsNullOrWhiteSpace($Username) -or [string]::IsNullOrWhiteSpace($PlainPass)) {
        [System.Windows.Forms.MessageBox]::Show("Sila isi sekurang-kurangnya First Name, Username dan Password Sementara.", "Maklumat Tidak Lengkap", "OK", "Warning")
        return
    }

    try {
        # ------------------------------------------
        # SEMAK SAMA ADA USER / UPN SUDAH WUJUD
        # ------------------------------------------
        $upn = "$Username@$Domain"
        $existingBySam = Get-ADUser -Filter "SamAccountName -eq '$Username'" -ErrorAction Stop
        $existingByUpn = Get-ADUser -Filter "UserPrincipalName -eq '$upn'" -ErrorAction Stop

        if ($existingBySam -or $existingByUpn) {
            $foundUser = if ($existingBySam) { $existingBySam } else { $existingByUpn }
            $existingDetails = Get-ADUser $foundUser.DistinguishedName -Properties DisplayName, SamAccountName, UserPrincipalName, Enabled, DistinguishedName

            $warnText = @"
DIHENTIKAN: Akaun sudah wujud dalam Active Directory!
--------------------------------------------------
Display Name : $($existingDetails.DisplayName)
Login Name   : $($existingDetails.SamAccountName)
UPN          : $($existingDetails.UserPrincipalName)
Status       : $(if ($existingDetails.Enabled) { "Enabled" } else { "Disabled" })
OU / DN      : $($existingDetails.DistinguishedName)
"@

            $txtOutput.Text = $warnText
            $btnCopy.Enabled = $false
            [System.Windows.Forms.MessageBox]::Show(
                "Akaun '$Username' atau '$upn' sudah wujud. Proses mencipta akaun dihentikan.",
                "Akaun Sudah Wujud",
                "OK",
                "Warning"
            )
            return
        }

        # ------------------------------------------
        # CIPTA AKAUN BARU JIKA BELUM WUJUD
        # ------------------------------------------
        $SecurePassword = ConvertTo-SecureString $PlainPass -AsPlainText -Force

        $UserParams = @{
            Name                  = "$FirstName $LastName".Trim()
            GivenName             = $FirstName
            Surname               = $LastName
            DisplayName           = "$FirstName $LastName".Trim()
            Description           = $StaffID
            EmailAddress          = "$Username@kukuhglobal.com"
            Title                 = $Title
            Department            = $Department
            Company               = $Company
            City                  = $City
            SamAccountName        = $Username
            UserPrincipalName     = "$Username@$Domain"
            Path                  = $FullOUPath
            AccountPassword       = $SecurePassword
            ChangePasswordAtLogon = $true
            Enabled               = $true
            ErrorAction           = "Stop"
        }

        if (-not [string]::IsNullOrWhiteSpace($Office)) {
            $UserParams["Office"] = $Office
        }

        if (-not [string]::IsNullOrWhiteSpace($State)) {
            $UserParams["State"] = $State
        }

        if (-not [string]::IsNullOrWhiteSpace($Fax)) {
            $UserParams["Fax"] = $Fax
        }

        if (-not [string]::IsNullOrWhiteSpace($Division)) {
            $UserParams["OtherAttributes"] = @{ division = $Division }
        }

        if (-not [string]::IsNullOrWhiteSpace($Manager)) {
            $UserParams["Manager"] = $Manager
        }

        New-ADUser @UserParams

        $createdUser = Get-ADUser $Username -Properties DisplayName, Description, EmailAddress, Title, Department, Division, Office, Fax, Company, City, State, Manager

        $managerDisplay = "Tiada"
        if ($createdUser.Manager) {
            $managerDisplay = (Get-ADUser $createdUser.Manager -Properties DisplayName).DisplayName
        }

        $resultText = @"
Akaun AD '$($createdUser.DisplayName)' berjaya dicipta!
--------------------------------------------------
Login Name   : $($createdUser.SamAccountName)
TempPassword : $PlainPass
DisplayName  : $($createdUser.DisplayName)
Staff ID     : $($createdUser.Description)
EmailAddress : $($createdUser.EmailAddress)
Title        : $($createdUser.Title)
Department   : $($createdUser.Department)
Division     : $($createdUser.Division)
Office       : $($createdUser.Office)
HOD          : $($createdUser.Fax)
Company      : $($createdUser.Company)
City         : $($createdUser.City)
State        : $($createdUser.State)
Supervisor   : $managerDisplay
OU Path      : $FullOUPath
Enabled      : $($createdUser.Enabled)
"@

        $txtOutput.Text = $resultText
        $btnCopy.Enabled = $true
        [System.Windows.Forms.MessageBox]::Show("Akaun '$($createdUser.DisplayName)' berjaya dicipta!", "Berjaya", "OK", "Information")

    } catch {
        $txtOutput.Text = "RALAT: $($_.Exception.Message)"
        [System.Windows.Forms.MessageBox]::Show("Gagal memproses akaun:`n$($_.Exception.Message)", "Ralat Active Directory", "OK", "Error")
    }
})

$btnCopy.Add_Click({
    if (-not [string]::IsNullOrWhiteSpace($txtOutput.Text)) {
        [System.Windows.Forms.Clipboard]::SetText($txtOutput.Text)
        [System.Windows.Forms.MessageBox]::Show("Maklumat akaun telah disalin ke clipboard!", "Disalin", "OK", "Information")
    }
})

$btnClear.Add_Click({
    $script:isClearing = $true

    $fieldsToClear = @("FirstName", "LastName", "Username", "StaffID", "Title", "Division", "Office", "Fax", "Manager", "Password")
    foreach ($key in $fieldsToClear) {
        $controls[$key].Text = ""
    }

    $txtOutput.Text = ""
    $btnCopy.Enabled = $false
    $controls["FirstName"].Focus()

    $script:isClearing = $false
})

# Paparkan Form
[void]$form.ShowDialog()