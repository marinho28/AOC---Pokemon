# Módulos em ARM Assembly (AOC Pokémon)

Esta pasta contém a base de código modular do projeto traduzida para **ARMv7 Assembly (32-bit)** voltada para execução no simulador **CPUlator (Altera DE1-SoC / ARM Cortex-A9)**.

## Estrutura de Diretórios

- `core/`: Lógica central do jogo (fórmulas de dano, status, cálculo de relações de tipos, progressão de XP e itens).
- `battle/`: Máquina de estados da batalha, sequenciamento de turnos, menus de combate (Lutar, Mochila, Time, Fugir) e HUD de vida.
- `overworld/`: Sistema de exploração, mapas em tilemaps (20x15), movimentação do jogador, colisão e transições de cenários.
- `graphics/`: Primitivas gráficas para o VGA Pixel Buffer (320x240 RGB565), desenho de retângulos, sprites com canal de transparência e renderização de fontes.
- `hardware/`: Drivers de baixo nível mapeados em memória (VGA `0xC8000000`, teclado PS/2 `0xFF200100`, timer de intervalo `0xFF202000`, botões `0xFF200050`).
- `data/`: Tabelas de dados constantes (criaturas, golpes, matriz de tipos, itens e matrizes de tiles dos mapas).
- `assets/`: Dados binários de assets convertidos para RGB565 e diretivas `.incbin`.
