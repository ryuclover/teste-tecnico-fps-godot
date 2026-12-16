# Jogo de Tiro 3D Simples (Godot 4.7.2 - Mobile)

Protótipo FPS em primeira pessoa feito em Godot 4.7.2 utilizando o renderer **Mobile**.

## Controles
- **W / A / S / D:** Movimentação
- **Mouse:** Girar câmera
- **Espaço:** Pular
- **Shift:** Agachar
- **Botão Esquerdo do Mouse:** Atirar
- **ESC:** Soltar o cursor do mouse (clique na tela para capturar novamente)

## Estrutura do Projeto
- `main.tscn` / `main.gd`: Arena com `CSGBox3D`, `HUD` (`PontosLabel` + `Mira`), `Timer` aleatório e 3 `Marker3D` de spawn (`+50` pontos por inimigo abatido).
- `characters/player/`: Cena e scripts do jogador (`player.gd` para movimentação com `lerp` e câmera; `arma.gd` para disparo via `RayCast3D`, feixe visual e áudio).
- `characters/enemy/`: Cena e script do inimigo (`enemy.gd` persegue o jogador, pisca vermelho ao ser atingido e emite `morreu`).
- `assets/`: Modelos 3D (`Quaternius - Universal Base Characters`) e efeito sonoro (`Freesound - 350264__randomx45__gunshot.ogg`).
