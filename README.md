# USB Formatter - C1 Studios

Ferramenta Windows para formatar pendrives USB em **FAT32 com uma única partição ocupando todo o disco**, mantendo o estilo de particionamento (MBR/GPT) e atribuindo letra de unidade automaticamente.

## 🎯 Para que serve

- **Pendrives para impressoras 3D** (Creality, Ender, etc.) que exigem FAT32
- **Dispositivos legados** (TVs, autorrádios, equipamentos industriais) compatíveis apenas com FAT32
- **Boot drives UEFI/BIOS** que precisam de partição FAT32 única
- **Limpeza completa** de pendrives com partições corrompidas, ocultas ou múltiplas

## ⚙️ Como funciona a formatação

### Processo técnico (5 etapas)

| Etapa | Ação | Detalhes |
|-------|------|----------|
| **1/5** | **Limpeza da tabela de partições** | `Clear-Disk -RemoveData -RemoveOEM` remove todas as partições, dados e partições OEM. Se falhar, fallback automático para `diskpart clean` forçado. |
| **2/5** | **Inicialização do disco** | Preserva o estilo original (MBR ou GPT). Se o disco ficar `RAW` após limpeza, reinicializa no mesmo estilo. |
| **3/5** | **Criação da partição** | `New-Partition -UseMaximumSize -AssignDriveLetter` cria **uma única partição** ocupando 100% do espaço livre (iniciando em 1 MiB para alinhamento). No MBR, define tipo `0x0C` (FAT32 LBA). |
| **4/5** | **Formatação FAT32** | `Format-Volume -FileSystem FAT32 -AllocationUnitSize 4096 -NewFileSystemLabel 'CREALITY'` formata diretamente na partição. Cluster de 4 KB para melhor compatibilidade. |
| **5/5** | **Atribuição de letra + Validação** | Letra livre (D:–Z:) atribuída via `Set-Partition` com fallback `Add-PartitionAccessPath`. Validação final: 1 partição, FAT32, label `CREALITY`, offset 1 MiB, tipo MBR 0x0C, tamanho ≈ disco. |

### Proteções de segurança

- ✅ **Apenas discos USB** (`BusType -eq 'USB'`)
- ✅ **Bloqueia disco do sistema/boot** (`IsBoot`, `IsSystem`, contém `C:\`)
- ✅ **Bloqueia disco somente leitura/offline**
- ✅ **Confirma número de série** antes e depois da seleção
- ✅ **Validação pós-formatação** completa antes de reportar sucesso
- ✅ **Requer execução como Administrador** (elevação UAC automática)

## 📋 Requisitos

- Windows 10/11 (PowerShell 5.1+)
- Privilégios de Administrador
- Pendrive USB conectado

## 🚀 Como usar

1. **Baixe** os arquivos `USB-Formatter.ps1` e `USB-Formatter.bat`
2. **Clique duas vezes** em `USB-Formatter.bat`
3. Aceite o prompt **UAC** (Sim)
4. Na janela, clique **"Atualizar lista"**
5. Selecione o pendrive desejado
6. Clique **"FORMATAR PENDRIVE SELECIONADO"**
7. Confirme na caixa de diálogo (ação **irreversível**)
8. Aguarde a conclusão — mensagem "Pendrive preparado!"

## 📂 Estrutura dos arquivos

```
USB-Formatter-Final/
├── USB-Formatter.bat    # Launcher com elevação UAC automática
├── USB-Formatter.ps1    # Script principal (GUI WinForms + lógica PowerShell)
└── README.md            # Esta documentação
```

## ⚠️ Importante

- **APAGA TODOS OS DADOS** do pendrive selecionado — faça backup antes
- Funciona em **qualquer pendrive USB** (não apenas modelos específicos)
- O label `CREALITY` é fixo; edite o script se precisar de outro
- Cluster de 4 KB é padrão para máxima compatibilidade FAT32
- Não formata discos > 32 GB em FAT32 nativamente (limitação do Windows); para discos maiores, o script tentará mas o Windows pode falhar — use ferramentas terceiras nesses casos

## 🛠️ Detalhes técnicos para desenvolvedores

### Bindings PowerShell usados
- `Get-Disk`, `Clear-Disk`, `Initialize-Disk`, `New-Partition`, `Format-Volume`
- `Get-Partition`, `Set-Partition`, `Add-PartitionAccessPath`, `Get-Volume`
- `Update-HostStorageCache` (força refresh do subsistema de armazenamento)

### Por que não usa `Format-Volume -DriveLetter`?
A formatação é feita **pela partição** (`-Partition $partition`), não pela letra. Isso evita race conditions onde a letra ainda não existe ou aponta para volume errado. A letra é atribuída **após** a formatação confirmada.

### Fallback `diskpart clean`
Alguns pendrives (especialmente com partições OEM/ocultas) resistem ao `Clear-Disk`. O script detecta partições remanescentes e executa `diskpart clean` forçado via arquivo temporário, aguardando confirmação do Windows.

## 📜 Licença

MIT License — uso livre, modificação e distribuição permitidos.

## 👨‍💻 Autor

**C1 Studios** — Ferramenta criada para necessidades internas de formatação de mídia para impressoras 3D e equipamentos embarcados.