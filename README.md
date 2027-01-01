# QRD A55 Audio Hub

Hub leve em PowerShell + WPF (tema escuro *Dark Glass*) para controlar perfis de equalização e microfone do headset **QRD A55** via **Equalizer APO** no Windows 10/11.

> **Aviso:** Projeto independente da comunidade, sem vínculo oficial com a fabricante do headset ou com o Equalizer APO.

## Recursos

- **Perfis de áudio (10 bandas + Preamp):** Competitivo, Imersão, Música, Referência e aba **Personalizado** (duplo clique para zerar).
- **Voz limpa no microfone:** filtro passa-altas e ajuste de clareza aplicados pelo Equalizer APO.
- **Auto-Perfil por aplicativo:** troca automática de perfil ao abrir um jogo ou app configurado, restaurando o anterior ao fechar.
- **Bandeja do sistema e inicialização silenciosa:** recolhe para perto do relógio e pode iniciar com o Windows via Agendador de Tarefas (argumento `--tray`, sem UAC).
- **Splash screen suave:** exibida ao abrir manualmente e ignorada no arranque automático (`--tray`).
- **Notificações OSD configuráveis:** posição (`TopCenter`, `TopRight`, `BottomRight`) e duração.
- **Atalhos globais:**
  - `Ctrl + Alt + M` — silenciar / ativar microfone
  - `Ctrl + Alt + P` — alternar perfil de áudio
- **Instância única** e manuais inclusos (`MANUAL_QRD_A55.html` e `MANUAL_ATALHOS.txt`).

## Requisitos

- Windows 10 ou 11 (64 bits) com PowerShell 5.1
- [Equalizer APO](https://sourceforge.net/projects/equalizerapo/) instalado e habilitado no dispositivo de saída e microfone do QRD A55

## Como usar

1. Instale o **Equalizer APO** e marque o fone e o microfone no Configurator (reinicie se solicitado).
2. Baixe `QRD-A55-Audio-Hub-v7.6.15.zip` na aba **Releases** deste repositório.
3. Extraia o conteúdo em `C:\QRD_A55_Hub\`.
4. Execute `QRD_A55_Audio_Hub.exe` (ou rode `RESTAURAR_AQUI.bat` como Administrador para já registrar a tarefa de inicialização com o Windows).

## Como compilar o `.exe` a partir do código-fonte

No PowerShell (com `ps2exe` instalado via `Install-Module ps2exe -Scope CurrentUser`):

```powershell
Import-Module ps2exe
Invoke-PS2EXE -inputFile ".\QRD_A55_Audio_Hub.ps1" -outputFile ".\QRD_A55_Audio_Hub.exe" -iconFile ".\qrd_a55.ico" -noConsole -STA -DPIAware -requireAdmin -title "QRD A55 Audio Hub" -product "QRD A55 Audio Hub" -description "Hub de audio para QRD A55" -version "7.6.15.0"
