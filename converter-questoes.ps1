# converter-questoes.ps1
# Converte perguntas PM-AL.txt para questoes-data.js

$txtPath = Join-Path $PSScriptRoot "perguntas PM-AL.txt"
$jsPath  = Join-Path $PSScriptRoot "questoes-data.js"

$lines = [System.IO.File]::ReadAllLines($txtPath, [System.Text.Encoding]::UTF8)

$questoes = [System.Collections.Generic.List[hashtable]]::new()

$i = 0
$totalLines = $lines.Count

while ($i -lt $totalLines) {
    if ($lines[$i] -match '^\s*Pergunta\s+(\d+)\s*$') {
        $numero = [int]$Matches[1]
        $i++

        # Coleta enunciado
        $enunciadoLinhas = [System.Collections.Generic.List[string]]::new()
        while ($i -lt $totalLines -and $lines[$i] -notmatch '^\s*A[\)\.]\s') {
            $enunciadoLinhas.Add($lines[$i].TrimEnd())
            $i++
        }
        $enunciado = ($enunciadoLinhas | Where-Object { $_.Trim() -ne '' }) -join "`n"
        $enunciado = $enunciado.Trim()

        # Coleta opcoes
        $opcoes = [System.Collections.Generic.List[string]]::new()
        while ($i -lt $totalLines -and $lines[$i] -notmatch '^\s*Gabarito\s*:') {
            $l = $lines[$i].Trim()
            if ($l -match '^[A-E][\)\.]\s+(.+)$') {
                $opcoes.Add($Matches[1].Trim())
            }
            $i++
        }

        # Processa gabarito
        $fonte   = ''
        $correta = 0

        if ($i -lt $totalLines -and $lines[$i] -match '^\s*Gabarito\s*:\s*(.+)$') {
            $gabRaw = $Matches[1].Trim()
            if ($gabRaw -match '^([A-E])') {
                $letra = $Matches[1]
                $correta = [int][char]$letra - [int][char]'A'
            }
            $i++
        }

        # Extrai fonte do enunciado
        if ($enunciado -match '\(Fonte:\s*([^)]+)\)\s*$') {
            $fonte = $Matches[1].Trim()
            $enunciado = $enunciado -replace '\s*\(Fonte:[^)]+\)\s*$', ''
            $enunciado = $enunciado.Trim()
        }

        # Materia
        $materia = 'Legislacao / Direito'
        if ($numero -le 20) { $materia = 'Atualidades / Informatica' }

        if ($opcoes.Count -eq 0) { continue }

        $q = @{
            numero_original = $numero
            enunciado       = $enunciado
            opcoes          = $opcoes.ToArray()
            correta         = $correta
            materia         = $materia
            fonte           = $fonte
        }
        $questoes.Add($q)
    } else {
        $i++
    }
}

function EscapeJS([string]$s) {
    $s = $s -replace '\\', '\\'
    $s = $s -replace '"',  '\"'
    $s = $s -replace "`r`n", '\n'
    $s = $s -replace "`n",   '\n'
    $s = $s -replace "`t",   '\t'
    return $s
}

$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine("// questoes-data.js - gerado automaticamente por converter-questoes.ps1")
[void]$sb.AppendLine("// Total de questoes: $($questoes.Count)")
[void]$sb.AppendLine("var BANCO_QUESTOES = [")

for ($qi = 0; $qi -lt $questoes.Count; $qi++) {
    $q = $questoes[$qi]
    $num = $q.numero_original
    $mat = EscapeJS $q.materia
    $enu = EscapeJS $q.enunciado
    $cor = $q.correta
    $fon = EscapeJS $q.fonte
    $opcStr = ($q.opcoes | ForEach-Object { '"' + (EscapeJS $_) + '"' }) -join ', '

    $line = '  {"numero_original": ' + $num + ', "materia": "' + $mat + '", "enunciado": "' + $enu + '", "correta": ' + $cor + ', "fonte": "' + $fon + '", "opcoes": [' + $opcStr + ']}'
    if ($qi -lt $questoes.Count - 1) {
        [void]$sb.AppendLine($line + ',')
    } else {
        [void]$sb.AppendLine($line)
    }
}

[void]$sb.AppendLine('];')

[System.IO.File]::WriteAllText($jsPath, $sb.ToString(), [System.Text.Encoding]::UTF8)
Write-Host "OK: $jsPath criado com $($questoes.Count) questoes."
