# QRD A55 Audio Hub

Hub leve em PowerShell + WPF (tema escuro *Dark Glass*) para controlar perfis de equalizaÃ§Ã£o e microfone do headset **QRD A55** via **Equalizer APO** no Windows 10/11.

> **Aviso:** Projeto independente da comunidade, sem vÃ­nculo oficial com a fabricante do headset ou com o Equalizer APO.

## Recursos

- **Perfis de Ã¡udio (10 bandas + Preamp):** Competitivo, ImersÃ£o, MÃºsica, ReferÃªncia e aba **Personalizado** (duplo clique para zerar).
- **Voz limpa no microfone:** filtro passa-altas e ajuste de clareza aplicados pelo Equalizer APO.
- **Auto-Perfil por aplicativo:** troca automÃ¡tica de perfil ao abrir um jogo ou app configurado, restaurando o anterior ao fechar.
- **Bandeja do sistema e inicializaÃ§Ã£o silenciosa:** recolhe para perto do relÃ³gio e pode iniciar com o Windows via Agendador de Tarefas (argumento `--tray`, sem UAC).
- **Splash screen suave:** exibida ao abrir manualmente e ignorada no arranque automÃ¡tico (`--tray`).
- **NotificaÃ§Ãµes OSD configurÃ¡veis:** posiÃ§Ã£o (`TopCenter`, `TopRight`, `BottomRight`) e duraÃ§Ã£o.
- **Atalhos globais:**
  - `Ctrl + Alt + M` â€” silenciar / ativar microfone
  - `Ctrl + Alt + P` â€” alternar perfil de Ã¡udio
- **InstÃ¢ncia Ãºnica** e manuais inclusos (`MANUAL_QRD_A55.html` e `MANUAL_ATALHOS.txt`).

## Requisitos

- Windows 10 ou 11 (64 bits) com PowerShell 5.1
- [Equalizer APO](https://sourceforge.net/projects/equalizerapo/) instalado e habilitado no dispositivo de saÃ­da e microfone do QRD A55

## Como usar

1. Instale o **Equalizer APO** e marque o fone e o microfone no Configurator (reinicie se solicitado).
2. Baixe `QRD-A55-Audio-Hub-v7.6.15.zip` na aba **Releases** deste repositÃ³rio.
3. Extraia o conteÃºdo em `C:\QRD_A55_Hub\`.
4. Execute `QRD_A55_Audio_Hub.exe` (ou rode `RESTAURAR_AQUI.bat` como Administrador para jÃ¡ registrar a tarefa de inicializaÃ§Ã£o com o Windows).

## Como compilar o `.exe` a partir do cÃ³digo-fonte

No PowerShell (com `ps2exe` instalado via `Install-Module ps2exe -Scope CurrentUser`):

```powershell
Import-Module ps2exe
Invoke-PS2EXE -inputFile ".\QRD_A55_Audio_Hub.ps1" -outputFile ".\QRD_A55_Audio_Hub.exe" -iconFile ".\qrd_a55.ico" -noConsole -STA -DPIAware -requireAdmin -title "QRD A55 Audio Hub" -product "QRD A55 Audio Hub" -description "Hub de audio para QRD A55" -version "7.6.15.0"
```

## Estrutura

| Arquivo | FunÃ§Ã£o |
| --- | --- |
| `QRD_A55_Audio_Hub.ps1` | CÃ³digo-fonte principal (WPF + lÃ³gica + splash) |
| `qrd_a55.ico` / `splash_qrd.png` | Ãcone e imagem da tela de inicializaÃ§Ã£o |
| `qrd_profiles_tuning.txt` | DefiniÃ§Ãµes de referÃªncia dos perfis |
| `hub_state.baseline.json` | Estado inicial padrÃ£o |
| `RESTAURAR_AQUI.bat` | Assistente para registrar o inÃ­cio automÃ¡tico no Windows |
| `MANUAL_QRD_A55.html` / `MANUAL_ATALHOS.txt` | Guia rÃ¡pido e lista de atalhos |

## LicenÃ§a

DistribuÃ­do sob a licenÃ§a [MIT](LICENSE).