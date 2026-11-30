$ErrorActionPreference = 'Stop'
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $argsList = '-NoProfile -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argsList
    exit
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$form = New-Object Windows.Forms.Form
$form.Text = 'USB Formatter - C1 Studios'
$form.Size = New-Object Drawing.Size(940,690)
$form.MinimumSize = New-Object Drawing.Size(940,690)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object Drawing.Font('Segoe UI',9)
$form.BackColor = [Drawing.Color]::FromArgb(245,247,250)
$header = New-Object Windows.Forms.Label
$header.Text = 'USB FORMATTER'
$header.Font = New-Object Drawing.Font('Segoe UI',19,[Drawing.FontStyle]::Bold)
$header.Location = New-Object Drawing.Point(20,15)
$header.Size = New-Object Drawing.Size(500,38)
$form.Controls.Add($header)
$subtitle = New-Object Windows.Forms.Label
$subtitle.Text = 'Uma particao FAT32, ocupando todo o pendrive, com letra automatica.'
$subtitle.Location = New-Object Drawing.Point(23,55)
$subtitle.Size = New-Object Drawing.Size(850,25)
$form.Controls.Add($subtitle)
$warning = New-Object Windows.Forms.Label
$warning.Text = 'ATENCAO: formatar apaga TODOS os dados do pendrive selecionado. Confira cuidadosamente o disco, modelo e capacidade.'
$warning.ForeColor = [Drawing.Color]::DarkRed
$warning.Font = New-Object Drawing.Font('Segoe UI',9,[Drawing.FontStyle]::Bold)
$warning.Location = New-Object Drawing.Point(23,88)
$warning.Size = New-Object Drawing.Size(875,30)
$form.Controls.Add($warning)
$list = New-Object Windows.Forms.ListView
$list.Location = New-Object Drawing.Point(22,130)
$list.Size = New-Object Drawing.Size(875,235)
$list.View = [Windows.Forms.View]::Details
$list.FullRowSelect = $true
$list.GridLines = $true
$list.MultiSelect = $false
[void]$list.Columns.Add('Disco',55)
[void]$list.Columns.Add('Modelo',230)
[void]$list.Columns.Add('Numero de serie',205)
[void]$list.Columns.Add('Capacidade',105)
[void]$list.Columns.Add('Estilo atual',100)
[void]$list.Columns.Add('Estado',100)
$form.Controls.Add($list)
$refresh = New-Object Windows.Forms.Button
$refresh.Text = 'Atualizar lista'
$refresh.Location = New-Object Drawing.Point(22,377)
$refresh.Size = New-Object Drawing.Size(140,34)
$form.Controls.Add($refresh)
$format = New-Object Windows.Forms.Button
$format.Text = 'FORMATAR PENDRIVE SELECIONADO'
$format.Location = New-Object Drawing.Point(175,377)
$format.Size = New-Object Drawing.Size(300,34)
$format.BackColor = [Drawing.Color]::FromArgb(37,99,235)
$format.ForeColor = [Drawing.Color]::White
$format.FlatStyle = 'Flat'
$form.Controls.Add($format)
$info = New-Object Windows.Forms.Label
$info.Text = 'Preserva MBR/GPT; apaga particoes; cria uma particao FAT32 com tamanho maximo; atribui uma letra.'
$info.Location = New-Object Drawing.Point(23,425)
$info.Size = New-Object Drawing.Size(870,42)
$form.Controls.Add($info)
$log = New-Object Windows.Forms.TextBox
$log.Location = New-Object Drawing.Point(22,475)
$log.Size = New-Object Drawing.Size(875,145)
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = 'Vertical'
$log.Font = New-Object Drawing.Font('Consolas',9)
$form.Controls.Add($log)
function Write-Log([string]$Message) {
    $log.AppendText(('[' + (Get-Date -Format 'HH:mm:ss') + '] ' + $Message + [Environment]::NewLine))
}
function Refresh-Disks {
    $list.Items.Clear()
    try {
        $all = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' } | Sort-Object Number)
        foreach ($disk in $all) {
            $size = [math]::Round($disk.Size / 1GB, 2)
            $item = New-Object Windows.Forms.ListViewItem([string]$disk.Number)
            [void]$item.SubItems.Add([string]$disk.FriendlyName)
            [void]$item.SubItems.Add([string]$disk.SerialNumber)
            [void]$item.SubItems.Add(($size.ToString('0.00') + ' GB'))
            [void]$item.SubItems.Add([string]$disk.PartitionStyle)
            [void]$item.SubItems.Add([string]$disk.OperationalStatus)
            $item.Tag = $disk
            [void]$list.Items.Add($item)
        }
        Write-Log ("Discos USB encontrados: " + $all.Count)
        if ($all.Count -eq 0) { Write-Log 'Conecte um pendrive e clique em Atualizar lista.' }
    } catch { Write-Log ('Erro ao listar discos: ' + $_.Exception.Message) }
}
$refresh.Add_Click({ Refresh-Disks })
$format.Add_Click({
    if ($list.SelectedItems.Count -ne 1) {
        [Windows.Forms.MessageBox]::Show('Selecione exatamente um pendrive.','USB Formatter','OK','Warning') | Out-Null
        return
    }
    $selected = $list.SelectedItems[0].Tag
    $number = [int]$selected.Number
    $serial = [string]$selected.SerialNumber
    $model = [string]$selected.FriendlyName
    try {
        $disk = Get-Disk -Number $number
        if ($disk.SerialNumber -ne $serial -or $disk.FriendlyName -ne $model) { throw 'O disco mudou desde a selecao. Atualize a lista.' }
        if ($disk.BusType -ne 'USB') { throw 'Protecao: dispositivo nao identificado como USB.' }
        if ($disk.IsBoot -or $disk.IsSystem) { throw 'Protecao: disco de inicializacao/sistema.' }
        if ($disk.IsReadOnly -or $disk.IsOffline) { throw 'O disco esta somente leitura ou offline.' }
        $systemLetter = $env:SystemDrive.TrimEnd(':')
        $systemPartition = Get-Partition -DriveLetter $systemLetter -ErrorAction SilentlyContinue
        if ($systemPartition -and $disk.Number -eq $systemPartition.DiskNumber) { throw 'Protecao: disco contem a unidade do Windows.' }
    } catch {
        [Windows.Forms.MessageBox]::Show($_.Exception.Message,'Nao foi possivel continuar','OK','Error') | Out-Null
        return
    }
    $capacity = [math]::Round($disk.Size / 1GB,2)
    $confirm = [Windows.Forms.MessageBox]::Show(
        ("TODOS OS DADOS SERAO APAGADOS!" + [Environment]::NewLine + [Environment]::NewLine + "Disco: " + $number + [Environment]::NewLine + "Modelo: " + $model + [Environment]::NewLine + "Serie: " + $serial + [Environment]::NewLine + "Capacidade: " + $capacity + " GB" + [Environment]::NewLine + [Environment]::NewLine + "Deseja continuar?"),
        'Confirmacao de formatacao','YesNo','Warning')
    if ($confirm -ne [Windows.Forms.DialogResult]::Yes) { return }
    $refresh.Enabled = $false
    $format.Enabled = $false
    try {
        $disk = Get-Disk -Number $number
        if ($disk.SerialNumber -ne $serial -or $disk.BusType -ne 'USB' -or $disk.IsBoot -or $disk.IsSystem) {
            throw 'Verificacao final de seguranca falhou. Operacao cancelada.'
        }
        $style = [string]$disk.PartitionStyle
        if ($style -notin @('MBR','GPT')) { $style = 'MBR' }
        Write-Log ("Iniciando disco $number ($model), serie $serial.")
        Write-Log ("Estilo de particionamento mantido: $style.")
        Write-Log 'Etapa 1/5: limpando a tabela de particoes.'
        Clear-Disk -Number $number -RemoveData -RemoveOEM -Confirm:$false -ErrorAction Stop
        $diskAfterClear = $null
        for ($attempt = 1; $attempt -le 20; $attempt++) {
            Update-HostStorageCache
            Start-Sleep -Milliseconds 1000
            $diskAfterClear = Get-Disk -Number $number -ErrorAction Stop
            Write-Log ("  Aguardando limpeza... tentativa $($attempt): particoes=$($diskAfterClear.NumberOfPartitions)")
            if ($diskAfterClear.NumberOfPartitions -eq 0) { break }
        }
        if ($diskAfterClear.NumberOfPartitions -ne 0) {
            Write-Log "Clear-Disk nao removeu; tentando diskpart clean (forcado)..."
            $diskpartScript = "select disk $number`nclean`nexit"
            $diskpartPath = [IO.Path]::GetTempFileName() + '.txt'
            $diskpartScript | Out-File -FilePath $diskpartPath -Encoding ascii
            $result = Start-Process -FilePath 'diskpart.exe' -ArgumentList "/s `"$diskpartPath`"" -Wait -PassThru -NoNewWindow
            Remove-Item -Force $diskpartPath -ErrorAction SilentlyContinue
            if ($result.ExitCode -ne 0) { throw "diskpart clean falhou (codigo $($result.ExitCode))." }
            Write-Log "diskpart clean executado. Aguardando confirmacao..."
            for ($attempt = 1; $attempt -le 20; $attempt++) {
                Update-HostStorageCache
                Start-Sleep -Milliseconds 1000
                $diskAfterClear = Get-Disk -Number $number -ErrorAction Stop
                Write-Log ("  Aguardando diskpart... tentativa $($attempt): particoes=$($diskAfterClear.NumberOfPartitions)")
                if ($diskAfterClear.NumberOfPartitions -eq 0) { break }
            }
        }
        if ($diskAfterClear.NumberOfPartitions -ne 0) {
            throw ('A limpeza nao foi confirmada pelo Windows. Particoes restantes: ' + $diskAfterClear.NumberOfPartitions + '.')
        }
        if ([string]$diskAfterClear.PartitionStyle -eq 'RAW') {
            Write-Log ("Etapa 2/5: inicializando em " + $style + '.')
            Initialize-Disk -Number $number -PartitionStyle $style -ErrorAction Stop | Out-Null
        } elseif ([string]$diskAfterClear.PartitionStyle -eq $style) {
            Write-Log ("Etapa 2/5: estilo " + $style + ' preservado; disco ja inicializado.')
        } else {
            throw ("Estilo inesperado apos limpeza: " + $diskAfterClear.PartitionStyle + '.')
        }
        $diskReady = $null
        for ($attempt = 1; $attempt -le 20; $attempt++) {
            Update-HostStorageCache
            Start-Sleep -Milliseconds 500
            $diskReady = Get-Disk -Number $number -ErrorAction Stop
            if ($diskReady.NumberOfPartitions -eq 0 -and $diskReady.LargestFreeExtent -gt 1MB) { break }
        }
        if ($diskReady.NumberOfPartitions -ne 0 -or $diskReady.LargestFreeExtent -le 1MB) {
            throw ('O Windows nao confirmou espaco livre suficiente apos a limpeza. Particoes: ' + $diskReady.NumberOfPartitions + '; espaco livre: ' + $diskReady.LargestFreeExtent + ' bytes.')
        }
        Write-Log 'Etapa 3/5: criando particao com tipo FAT32 e atribuindo letra automatica.'
        if ($style -eq 'MBR') {
            $partition = New-Partition -DiskNumber $number -UseMaximumSize -MbrType FAT32 -AssignDriveLetter -ErrorAction Stop
        } else {
            $partition = New-Partition -DiskNumber $number -UseMaximumSize -AssignDriveLetter -ErrorAction Stop
        }
        Update-HostStorageCache
        $partition = Get-Partition -DiskNumber $number -PartitionNumber $partition.PartitionNumber -ErrorAction Stop
        if ($partition.Offset -ne 1MB) {
            throw ('O Windows criou uma particao com deslocamento invalido (' + $partition.Offset + ' bytes). Formatacao cancelada por seguranca.')
        }
        if ($style -eq 'MBR' -and [int]$partition.MbrType -ne 12) {
            throw ('Tipo MBR incorreto: ' + $partition.MbrType + '. Esperado 12 (FAT32 LBA).')
        }
        if ($partition.Size -lt ($disk.Size - 8MB)) {
            throw ('A particao criada nao ocupa praticamente todo o pendrive. Particao: ' + $partition.Size + ' bytes; disco: ' + $disk.Size + ' bytes. Formatacao cancelada.')
        }
        Write-Log ('Particao criada em 1 MiB com ' + [math]::Round($partition.Size/1GB,2) + ' GB; validacao de tamanho aprovada.')
        Write-Log 'Formatando diretamente pela particao em FAT32, rotulo CREALITY; a letra ja foi atribuida automaticamente.'
        $null = Format-Volume -Partition $partition -FileSystem FAT32 -NewFileSystemLabel 'CREALITY' -AllocationUnitSize 4096 -Confirm:$false -Force -ErrorAction Stop
        $volumeReady = $false
        for ($attempt = 1; $attempt -le 30; $attempt++) {
            Update-HostStorageCache
            Start-Sleep -Milliseconds 500
            $partition = Get-Partition -DiskNumber $number -PartitionNumber $partition.PartitionNumber -ErrorAction Stop
            $checkVolume = Get-Volume -Partition $partition -ErrorAction SilentlyContinue
            if ($checkVolume -and $checkVolume.FileSystem -eq 'FAT32' -and $checkVolume.Size -gt 0) { $volumeReady = $true; break }
        }
        if (-not $volumeReady) {
            $fs = if ($checkVolume) { [string]$checkVolume.FileSystem } else { 'volume nao localizado' }
            throw ('Formatacao direta pela particao nao confirmada. Sistema detectado: ' + $fs + '.')
        }
        Write-Log 'FAT32 confirmado. Atribuindo letra explicitamente...'
        $availableLetter = $null
        $usedLetters = @()
        $usedLetters += @(Get-Partition | Where-Object { $_.DriveLetter } | ForEach-Object { [string]$_.DriveLetter })
        $usedLetters += @(Get-Volume | Where-Object { $_.DriveLetter } | ForEach-Object { [string]$_.DriveLetter })
        $usedLetters += @(Get-PSDrive -PSProvider FileSystem | ForEach-Object { [string]$_.Name })
        foreach ($code in 68..90) {
            $candidate = [string][char]$code
            if ($usedLetters -notcontains $candidate) { $availableLetter = $candidate; break }
        }
        if (-not $availableLetter) { throw 'Nao ha letra livre entre D: e Z: para atribuir ao pendrive.' }
        Write-Log ("Letra escolhida: " + $availableLetter + ':')
        try {
            Set-Partition -DiskNumber $number -PartitionNumber $partition.PartitionNumber -NewDriveLetter $availableLetter -ErrorAction Stop
        } catch {
            Write-Log ('Set-Partition falhou; tentando Add-PartitionAccessPath: ' + $_.Exception.Message)
            Add-PartitionAccessPath -DiskNumber $number -PartitionNumber $partition.PartitionNumber -AccessPath ($availableLetter + ':\') -ErrorAction Stop
        }
        $letterReady = $false
        for ($attempt = 1; $attempt -le 20; $attempt++) {
            Update-HostStorageCache
            Start-Sleep -Milliseconds 500
            $partition = Get-Partition -DiskNumber $number -PartitionNumber $partition.PartitionNumber -ErrorAction Stop
            if (-not [string]::IsNullOrWhiteSpace([string]$partition.DriveLetter)) { $letterReady = $true; break }
        }
        if (-not $letterReady) {
            Write-Log 'Tentativa final com Add-PartitionAccessPath...'
            Add-PartitionAccessPath -DiskNumber $number -PartitionNumber $partition.PartitionNumber -AccessPath ($availableLetter + ':\') -ErrorAction Stop
            Update-HostStorageCache
            $partition = Get-Partition -DiskNumber $number -PartitionNumber $partition.PartitionNumber -ErrorAction Stop
        }
        if ([string]::IsNullOrWhiteSpace([string]$partition.DriveLetter)) {
            throw 'O FAT32 foi formatado, mas nao foi possivel atribuir uma letra a unidade.'
        }
        $driveLetter = [string]$partition.DriveLetter
        Write-Log ("Letra confirmada: " + $driveLetter + ':')
        Write-Log ('FAT32 ja formatado e confirmado. Validando unidade ' + $driveLetter + ':')
        $volumeReady = $false
        for ($attempt = 1; $attempt -le 20; $attempt++) {
            Update-HostStorageCache
            Start-Sleep -Milliseconds 500
            $checkVolume = Get-Volume -DriveLetter $driveLetter -ErrorAction SilentlyContinue
            if ($checkVolume -and $checkVolume.FileSystem -eq 'FAT32' -and $checkVolume.Size -gt 0) { $volumeReady = $true; break }
        }
        if (-not $volumeReady) {
            $checkVolume = Get-Volume -DriveLetter $driveLetter -ErrorAction SilentlyContinue
            $fs = if ($checkVolume) { [string]$checkVolume.FileSystem } else { 'volume nao localizado' }
            throw ("Formatacao nao confirmada pelo Windows na unidade " + $driveLetter + ': Sistema detectado: ' + $fs + '.')
        }
        Write-Log ("FAT32 confirmado em " + $driveLetter + ':')
        Write-Log 'Etapa 5/5: validando particao, FAT32 e letra.'
        Update-HostStorageCache
        $parts = @(Get-Partition -DiskNumber $number -ErrorAction Stop)
        if ($parts.Count -ne 1) { throw ('Validacao: encontradas ' + $parts.Count + ' particoes, esperado 1.') }
        $parts[0] = Get-Partition -DiskNumber $number -PartitionNumber $parts[0].PartitionNumber -ErrorAction Stop
        $check = Get-Volume -Partition $parts[0] -ErrorAction Stop
        if ($check.FileSystem -ne 'FAT32') { throw ('Validacao: sistema de arquivos=' + $check.FileSystem + ', esperado FAT32.') }
        if ($check.FileSystemLabel -ne 'CREALITY') { throw ('Validacao: rotulo=' + $check.FileSystemLabel + ', esperado CREALITY.') }
        if ($parts[0].Offset -ne 1MB) { throw ('Validacao: inicio da particao invalido (' + $parts[0].Offset + ' bytes); esperado pelo menos 1 MiB.') }
        if ($style -eq 'MBR' -and [int]$parts[0].MbrType -ne 12) { throw ('Validacao: tipo MBR=' + $parts[0].MbrType + ', esperado 12 (FAT32 LBA).') }
        if ([string]::IsNullOrWhiteSpace([string]$parts[0].DriveLetter)) { throw 'Validacao: a particao continua sem letra.' }
        if ($parts[0].Size -lt ($disk.Size - 8MB)) { throw ('Validacao: particao nao ocupa praticamente todo o disco. Particao=' + $parts[0].Size + '; disco=' + $disk.Size + '.') }
        Write-Log 'SUCESSO: formatacao e verificacoes concluidas.'
        Write-Log ("Particoes: 1 | FAT32 | Estilo: $style | Unidade: " + $check.DriveLetter + ':')
        Write-Log ("Tamanho: " + [math]::Round($parts[0].Size/1GB,2) + ' GB')
        [Windows.Forms.MessageBox]::Show(
            ("Pendrive preparado!" + [Environment]::NewLine + [Environment]::NewLine + "Particoes: 1" + [Environment]::NewLine + "Sistema: FAT32" + [Environment]::NewLine + "Estilo: " + $style + [Environment]::NewLine + "Unidade: " + $check.DriveLetter + ':'),
            'Concluido','OK','Information') | Out-Null
        Refresh-Disks
    } catch {
        Write-Log ('ERRO: ' + $_.Exception.Message)
        [Windows.Forms.MessageBox]::Show(("Erro:" + [Environment]::NewLine + $_.Exception.Message + [Environment]::NewLine + "Confira o log."),
            'Erro na formatacao','OK','Error') | Out-Null
        Refresh-Disks
    } finally {
        $refresh.Enabled = $true
        $format.Enabled = $true
    }
})
Write-Log 'USB Formatter iniciado. Nenhum disco foi alterado ao abrir o programa.'
Refresh-Disks
[void]$form.ShowDialog()








