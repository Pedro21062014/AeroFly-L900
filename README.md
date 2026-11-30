# AeroFly L900 — Controlador Estilo DJI Fly (Android & iOS)

Aplicativo Flutter completo inspirado na interface **DJI Fly**, projetado para operar drones **LYZRC L900 / L900 Pro 5G** (ecossistema RX Drone / Wi-Fi UAV) ou treinar em **Simulador Físico 3D a 25 Hz**.

## Principais Recursos

- **Interface Fiel ao DJI Fly:**
  - **Home:** Cartão Hero com botão **GO FLY**, seletor rápido **Simulador 3D ↔ L900 Wi-Fi (UDP)**, **Fly Spots / Zonas GEO** pré-voo e checklist de segurança.
  - **Flight HUD:** Modos **C / N / S**, barra de status colorida, **Smart Battery Pill**, sinal Wi-Fi + satélites GPS, barra lateral esquerda (Decolar/Pousar, RTH, Câmera Frontal/Inferior, Modos Inteligentes), coluna direita de câmera (Zoom, Foto/Vídeo, PRO Exposure ISO/Shutter/EV/WB, Gimbal Slider), **Minimapa ↔ Radar de Atitude**, telemetria tabular (`D`, `H`, `H.S`, `V.S`) e **Joysticks Virtuais** (Mode 1 / Mode 2 / Mode 3).
  - **Motor Preditivo Bateria × Distância × Altura (Auto-RTH):** Calcula em tempo real se a carga restante (e tensão LiPo 2S 7.4V) cobre subida até altitude segura de RTH + trajeto de retorno + margem de vento + reserva mínima de pouso, iniciando contagem regressiva de 5s para Auto-RTH se atingir limite crítico.
  - **Modos Inteligentes:** **Follow GPS**, **FocusTrack** (toque na tela), **Órbita 360°** (raio & sentido), **Waypoints** (mapa interativo com altitude/velocidade/ação por ponto), **QuickShots** (Dronie, Rocket, Helix), **Modo Headless** e **Gestos**.
  - **Menu de 5 Abas (`•••`):** **Safety**, **Control**, **Camera** (4K, Codec H.264/H.265, Histograma, Grade 3x3, Guia 9:16, Zebra, `.SRT`), **Transmission** (Espectro de canais + Editor de Protocolo UDP L900), **About** (Monitor de pacotes Hex TX/RX).
  - **Álbum & Perfil:** Histórico de voos salvo localmente, leitor de telemetria `.SRT` e **Find My Drone** com última coordenada GPS e alerta LED/bipe.

## Como conectar ao L900 Pro Real

1. Conecte o celular na rede Wi-Fi 5G do L900 Pro.
2. Alterne o app para **L900 Wi-Fi (UDP)** na Home ou na aba **Transmission**.
3. Caso o seu lote de firmware utilize outra porta ou bytes de handshake, alterne os perfis integrados (`192.168.4.153:8090`, `172.16.10.1:8800`, `192.168.1.1:7070`) ou edite IP/Portas/Hex diretamente na aba **Transmission**.

## Builds Automáticos (GitHub Actions)

Cada push na branch `main` executa `flutter analyze`, `flutter test`, compila o `.apk` (Android) e empacota o `.ipa` (iOS sem assinatura para AltStore/Sideloadly/Xcode) automaticamente nos Artifacts e Releases.
