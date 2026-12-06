# Conselho dos Guardiões — Seletor PT-BR KPF v0.1.5
# Lê somente KPFs com a assinatura PTBR-CDG-TRANSLATION.

if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    $argList = "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
    Start-Process powershell.exe -ArgumentList $argList -WorkingDirectory (Split-Path -Parent $PSCommandPath)
    exit
}

trap {
    try {
        Add-Type -AssemblyName PresentationFramework -ErrorAction SilentlyContinue
        [System.Windows.MessageBox]::Show(
            "O Seletor encontrou um erro:`n`n$($_.Exception.Message)`n`nLinha: $($_.InvocationInfo.ScriptLineNumber)",
            "Conselho dos Guardiões — Erro"
        ) | Out-Null
    } catch {
        Write-Host "ERRO: $($_.Exception.Message)"
        Read-Host "Pressione Enter para fechar"
    }
    break
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.IO.Compression.FileSystem

$ErrorActionPreference = 'Stop'
$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ModsRoot = Join-Path $ScriptRoot 'mods'
$Signature = 'PTBR-CDG-TRANSLATION'
$script:camMod = $null
$script:items = @()

function Find-CamModIni {
    $savedGames = Join-Path $env:USERPROFILE 'Saved Games'
    if (-not (Test-Path $savedGames)) { return $null }

    $all = @(Get-ChildItem $savedGames -Filter 'cam_mod.ini' -File -Recurse -ErrorAction SilentlyContinue)
    if ($all.Count -eq 0) { return $null }

    $scored = foreach ($f in $all) {
        $score = 0
        $dir = $f.DirectoryName
        if ($f.FullName -match '(?i)nightdive') { $score += 50 }
        if ($f.FullName -match '(?i)thief') { $score += 40 }
        if ($f.FullName -match '(?i)remaster') { $score += 20 }
        if (Test-Path (Join-Path $dir 'cam_user.cfg')) { $score += 30 }
        if (Test-Path (Join-Path $dir 'kexengine.cfg')) { $score += 20 }
        [pscustomobject]@{ File = $f; Score = $score }
    }

    return ($scored | Sort-Object Score -Descending | Select-Object -First 1).File.FullName
}

function Read-TranslationManifest([string]$kpfPath) {
    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($kpfPath)
        $entry = $zip.Entries | Where-Object { $_.FullName -ieq 'translation.json' } | Select-Object -First 1
        if (-not $entry) { return $null }

        $reader = [System.IO.StreamReader]::new($entry.Open(), [System.Text.Encoding]::UTF8)
        try { $raw = $reader.ReadToEnd() } finally { $reader.Dispose() }
        $j = $raw | ConvertFrom-Json

        if ([string]$j.signature -ne $Signature) { return $null }
        if ([string]$j.type -ne 'fm_translation') { return $null }

        $stem = [System.IO.Path]::GetFileNameWithoutExtension($kpfPath)
        $packageId = if ($j.package_id) { [string]$j.package_id } else { $stem }
        if ($packageId -ne $stem) { $packageId = $stem }

        [pscustomobject]@{
            DisplayName = if ($j.display_name) { [string]$j.display_name } else { $stem }
            Version = if ($j.version) { [string]$j.version } else { '' }
            Author = if ($j.author) { [string]$j.author } else { 'Conselho dos Guardiões' }
            FmId = if ($j.fm_id) { [string]$j.fm_id } else { '' }
            Description = if ($j.description) { [string]$j.description } else { 'Tradução PT-BR.' }
            PackageId = $packageId
            FilePath = $kpfPath
            IsNone = $false
        }
    } catch {
        return $null
    } finally {
        if ($zip) { $zip.Dispose() }
    }
}

function Get-Translations {
    if (-not (Test-Path $ModsRoot)) { New-Item -ItemType Directory $ModsRoot | Out-Null }

    $items = New-Object System.Collections.Generic.List[object]
    $items.Add([pscustomobject]@{
        DisplayName = 'Sem tradução de FM'
        Version = ''
        Author = 'Conselho dos Guardiões'
        FmId = ''
        Description = 'Use esta opção para jogar a campanha original ou qualquer FM sem tradução.'
        PackageId = ''
        FilePath = ''
        IsNone = $true
    })

    foreach ($kpf in Get-ChildItem $ModsRoot -Filter '*.kpf' -File | Sort-Object Name) {
        $item = Read-TranslationManifest $kpf.FullName
        if ($item) { $items.Add($item) }
    }
    return $items
}

function Get-ConfigValue([string]$camMod, [string]$name) {
    if (-not $camMod -or -not (Test-Path $camMod)) { return '' }
    $content = [System.IO.File]::ReadAllText($camMod)
    $pattern = '(?m)^\s*' + [regex]::Escape($name) + '\s+(.+?)\s*$'
    $m = [regex]::Match($content, $pattern)
    if ($m.Success) { return $m.Groups[1].Value.Trim() }
    return ''
}

function Set-ConfigValue([string]$camMod, [string]$name, [string]$value) {
    $content = [System.IO.File]::ReadAllText($camMod)
    $newLine = "$name $value"
    $pattern = '(?m)^\s*' + [regex]::Escape($name) + '\s+.*$'

    if ([regex]::IsMatch($content, $pattern)) {
        $content = [regex]::Replace($content, $pattern, $newLine, 1)
    } else {
        if (-not $content.EndsWith("`r`n")) { $content += "`r`n" }
        $content += $newLine + "`r`n"
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($camMod, $content, $utf8NoBom)
}

function Get-UberModPath([string]$camMod) {
    return Get-ConfigValue $camMod 'uber_mod_path'
}

function Get-ActivePackage([string]$uber) {
    $m = [regex]::Match($uber, '(?i)(?:^|\+)kpf:/mods/([^+]+)')
    if ($m.Success) { return $m.Groups[1].Value.Trim() }
    return ''
}

function Remove-CdgPackagesFromModPath([string]$modPath) {
    if ([string]::IsNullOrWhiteSpace($modPath)) { return '' }

    $known = @{}
    foreach ($item in $script:items) {
        if (-not $item.IsNone -and $item.PackageId) {
            $known[$item.PackageId.ToLowerInvariant()] = $true
        }
    }

    $kept = New-Object System.Collections.Generic.List[string]
    foreach ($part in @($modPath -split '\+' | Where-Object { $_ })) {
        $trimmed = $part.Trim()
        $m = [regex]::Match($trimmed, '(?i)^\*?kpf:/mods/([^+]+)$')
        if ($m.Success -and $known.ContainsKey($m.Groups[1].Value.Trim().ToLowerInvariant())) {
            continue
        }
        $kept.Add($trimmed)
    }

    return ($kept -join '+')
}

function Set-Translation([string]$camMod, [string]$packageId) {
    if (-not $camMod -or -not (Test-Path $camMod)) { throw 'cam_mod.ini não encontrado.' }

    $running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '(?i)^Thief.*Remaster' }
    if ($running) { throw 'Feche o Thief Remastered antes de trocar a tradução.' }

    $backup = "$camMod.conselho_backup"
    if (-not (Test-Path $backup)) { Copy-Item $camMod $backup -Force }

    $currentModPath = Get-ConfigValue $camMod 'mod_path'
    $cleanModPath = Remove-CdgPackagesFromModPath $currentModPath

    if ([string]::IsNullOrWhiteSpace($packageId)) {
        $newModPath = $cleanModPath
        $newUber = './res+kpf:/ubermod'
    } else {
        $translationMod = "kpf:/mods/$packageId"
        $newModPath = if ($cleanModPath) { "$translationMod+$cleanModPath" } else { $translationMod }
        $newUber = "$translationMod+./res+kpf:/ubermod"
    }

    if ($newModPath) { Set-ConfigValue $camMod 'mod_path' $newModPath }
    Set-ConfigValue $camMod 'uber_mod_path' $newUber

    $verifyUber = Get-UberModPath $camMod
    $verifyMod = Get-ConfigValue $camMod 'mod_path'

    if ($verifyUber -ne $newUber) {
        throw "Falha ao confirmar uber_mod_path.`nEsperado: $newUber`nEncontrado: $verifyUber"
    }

    if ($packageId -and $verifyMod -notmatch [regex]::Escape("kpf:/mods/$packageId")) {
        throw "O KPF não foi confirmado no mod_path.`nEncontrado: $verifyMod"
    }

    [pscustomobject]@{ Uber = $verifyUber; Mod = $verifyMod }
}

function Find-ThiefExe {
    $candidates = @(
        (Join-Path $ScriptRoot 'Thief1Remastered.exe'),
        (Join-Path $ScriptRoot 'Thief The Dark Project Remastered.exe')
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    return $null
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Conselho dos Guardiões — Seletor PT-BR"
        Width="900" Height="630" MinWidth="780" MinHeight="540"
        WindowStartupLocation="CenterScreen"
        Background="#100F0D" Foreground="#E7D9B6">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#29241B"/>
            <Setter Property="Foreground" Value="#E8D5A4"/>
            <Setter Property="BorderBrush" Value="#96783C"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="15,9"/>
            <Setter Property="Margin" Value="5"/>
            <Setter Property="FontSize" Value="14"/>
        </Style>
        <Style TargetType="ListBoxItem">
            <Setter Property="Padding" Value="12,10"/>
            <Setter Property="Margin" Value="0,2"/>
            <Setter Property="Foreground" Value="#E7D9B6"/>
            <Setter Property="Background" Value="#191713"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
        </Style>
    </Window.Resources>

    <Grid Margin="24">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <StackPanel Grid.Row="0" Margin="0,0,0,14">
            <TextBlock Text="CONSELHO DOS GUARDIÕES" FontSize="28" FontWeight="SemiBold" Foreground="#C9A758"/>
            <TextBlock Text="Seletor de Traduções — Thief Remastered" FontSize="17" Foreground="#B8AA8A" Margin="0,3,0,0"/>
        </StackPanel>

        <Grid Grid.Row="1">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="345"/>
                <ColumnDefinition Width="16"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <Border Grid.Column="0" Background="#161511" BorderBrush="#4B4030" BorderThickness="1" Padding="8">
                <ListBox x:Name="TranslationList" Background="Transparent" BorderThickness="0"/>
            </Border>

            <Border Grid.Column="2" Background="#161511" BorderBrush="#4B4030" BorderThickness="1" Padding="20">
                <StackPanel>
                    <TextBlock x:Name="SelectedName" Text="Selecione uma tradução" FontSize="23" Foreground="#D7B968" TextWrapping="Wrap"/>
                    <TextBlock x:Name="SelectedMeta" FontSize="13" Foreground="#8E846E" Margin="0,5,0,14"/>
                    <TextBlock x:Name="SelectedDescription" FontSize="15" Foreground="#CEC2A7" TextWrapping="Wrap"/>

                    <Separator Margin="0,20,0,14" Background="#4B4030"/>

                    <TextBlock Text="TRADUÇÃO ATIVA" Foreground="#7F7562" FontSize="11" FontWeight="SemiBold"/>
                    <TextBlock x:Name="CurrentStatus" Text="Detectando..." FontSize="17" Foreground="#E2C77B" Margin="0,5,0,0" TextWrapping="Wrap"/>

                    <TextBlock Text="CAM_MOD.INI" Foreground="#7F7562" FontSize="11" FontWeight="SemiBold" Margin="0,18,0,0"/>
                    <TextBlock x:Name="CamPath" FontSize="11" Foreground="#716958" Margin="0,5,0,0" TextWrapping="Wrap"/>

                    <TextBlock Text="UBER_MOD_PATH" Foreground="#7F7562" FontSize="11" FontWeight="SemiBold" Margin="0,14,0,0"/>
                    <TextBlock x:Name="UberPathText" FontSize="11" Foreground="#716958" Margin="0,5,0,0" TextWrapping="Wrap"/>

                    <TextBlock Text="MOD_PATH" Foreground="#7F7562" FontSize="11" FontWeight="SemiBold" Margin="0,14,0,0"/>
                    <TextBlock x:Name="ModPathText" FontSize="11" Foreground="#716958" Margin="0,5,0,0" TextWrapping="Wrap"/>
                </StackPanel>
            </Border>
        </Grid>

        <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,16,0,4">
            <Button x:Name="ApplyButton" Content="Aplicar seleção" MinWidth="150"/>
            <Button x:Name="ApplyLaunchButton" Content="Aplicar e iniciar Thief" MinWidth="185"/>
            <Button x:Name="OpenModsButton" Content="Abrir pasta Mods" MinWidth="135"/>
            <Button x:Name="RefreshButton" Content="Atualizar Lista" MinWidth="125"/>
        </StackPanel>

        <Border x:Name="CampaignWarning" Grid.Row="3" Background="#241D13" BorderBrush="#9A7036"
                BorderThickness="1" Padding="10" Margin="0,8,0,4" Visibility="Collapsed">
            <TextBlock TextWrapping="Wrap" Foreground="#E6C477" FontSize="13">
                ⚠ Há uma tradução de FM ativa. Se for jogar a campanha original ou uma FM sem tradução, escolha “Sem tradução de FM” antes.
            </TextBlock>
        </Border>

        <TextBlock Grid.Row="4" Text="Conselho dos Guardiões • Arquivo de traduções de Thief"
                   HorizontalAlignment="Center" Foreground="#625B4D" FontSize="11" Margin="0,8,0,0"/>
    </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$TranslationList = $window.FindName('TranslationList')
$SelectedName = $window.FindName('SelectedName')
$SelectedMeta = $window.FindName('SelectedMeta')
$SelectedDescription = $window.FindName('SelectedDescription')
$CurrentStatus = $window.FindName('CurrentStatus')
$CamPath = $window.FindName('CamPath')
$UberPathText = $window.FindName('UberPathText')
$ModPathText = $window.FindName('ModPathText')
$CampaignWarning = $window.FindName('CampaignWarning')
$ApplyButton = $window.FindName('ApplyButton')
$ApplyLaunchButton = $window.FindName('ApplyLaunchButton')
$OpenModsButton = $window.FindName('OpenModsButton')
$RefreshButton = $window.FindName('RefreshButton')

function Refresh-UI {
    $previousPackage = ''
    $previousIndex = $TranslationList.SelectedIndex
    if ($previousIndex -ge 0 -and $previousIndex -lt $script:items.Count) {
        $previousPackage = $script:items[$previousIndex].PackageId
    }

    $script:camMod = Find-CamModIni
    $script:items = @(Get-Translations)
    $TranslationList.Items.Clear()

    foreach ($it in $script:items) {
        $label = $it.DisplayName
        if ($it.Version) { $label += "  •  v$($it.Version)" }
        [void]$TranslationList.Items.Add($label)
    }

    $active = ''
    if ($script:camMod) {
        $CamPath.Text = $script:camMod
        $uber = Get-UberModPath $script:camMod
        $UberPathText.Text = $uber
        $ModPathText.Text = Get-ConfigValue $script:camMod 'mod_path'
        $active = Get-ActivePackage $uber

        if (-not $active) {
            $CurrentStatus.Text = 'Sem tradução de FM'
            $CampaignWarning.Visibility = 'Collapsed'
        } else {
            $found = $script:items | Where-Object { -not $_.IsNone -and $_.PackageId -eq $active } | Select-Object -First 1
            $CurrentStatus.Text = if ($found) { $found.DisplayName } else { "Outro caminho ativo: $active" }
            $CampaignWarning.Visibility = 'Visible'
        }
    } else {
        $CamPath.Text = 'cam_mod.ini não encontrado em Saved Games.'
        $UberPathText.Text = ''
        $ModPathText.Text = ''
        $CurrentStatus.Text = 'Indisponível'
        $CampaignWarning.Visibility = 'Collapsed'
    }

    $targetPackage = if ($previousPackage) { $previousPackage } else { $active }
    $targetIndex = 0

    if ($targetPackage) {
        for ($i = 0; $i -lt $script:items.Count; $i++) {
            if ($script:items[$i].PackageId -eq $targetPackage) {
                $targetIndex = $i
                break
            }
        }
    }

    if ($TranslationList.Items.Count -gt 0) { $TranslationList.SelectedIndex = $targetIndex }
}

$TranslationList.Add_SelectionChanged({
    $idx = $TranslationList.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $script:items.Count) { return }

    $it = $script:items[$idx]
    $SelectedName.Text = $it.DisplayName

    $parts = @()
    if ($it.Version) { $parts += "v$($it.Version)" }
    if ($it.Author) { $parts += $it.Author }
    if ($it.FmId) { $parts += $it.FmId }

    $SelectedMeta.Text = ($parts -join '  •  ')
    $SelectedDescription.Text = $it.Description
})

function Apply-CurrentSelection([bool]$launch) {
    try {
        $idx = $TranslationList.SelectedIndex
        if ($idx -lt 0 -or $idx -ge $script:items.Count) {
            [System.Windows.MessageBox]::Show('Selecione uma opção.', 'Conselho dos Guardiões') | Out-Null
            return
        }
        if (-not $script:camMod) {
            [System.Windows.MessageBox]::Show('cam_mod.ini não encontrado.', 'Conselho dos Guardiões') | Out-Null
            return
        }

        $it = $script:items[$idx]
        $selectedPackage = $it.PackageId
        $written = Set-Translation $script:camMod $selectedPackage

        Refresh-UI

        for ($i = 0; $i -lt $script:items.Count; $i++) {
            if ($script:items[$i].PackageId -eq $selectedPackage) {
                $TranslationList.SelectedIndex = $i
                break
            }
        }

        if ($launch) {
            $exe = Find-ThiefExe
            if ($exe) {
                Start-Process $exe -WorkingDirectory $ScriptRoot
                $window.Close()
            } else {
                [System.Windows.MessageBox]::Show(
                    "A seleção foi aplicada e confirmada no cam_mod.ini, mas o executável do Thief não foi encontrado ao lado do Seletor.`n`nUBER: $($written.Uber)`nMOD: $($written.Mod)",
                    'Conselho dos Guardiões'
                ) | Out-Null
            }
        } else {
            [System.Windows.MessageBox]::Show(
                "Seleção aplicada e confirmada no cam_mod.ini:`n`n$($it.DisplayName)`n`nUBER: $($written.Uber)`nMOD: $($written.Mod)",
                'Conselho dos Guardiões'
            ) | Out-Null
        }
    } catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Conselho dos Guardiões') | Out-Null
    }
}

$ApplyButton.Add_Click({ Apply-CurrentSelection $false })
$ApplyLaunchButton.Add_Click({ Apply-CurrentSelection $true })
$RefreshButton.Add_Click({ Refresh-UI })
$OpenModsButton.Add_Click({
    if (-not (Test-Path $ModsRoot)) { New-Item -ItemType Directory $ModsRoot | Out-Null }
    Start-Process explorer.exe $ModsRoot
})

Refresh-UI
[void]$window.ShowDialog()
