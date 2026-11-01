# Original User Request

## Approved Task Prompt — 2026-11-01T03:26:36Z

Refazer os sprites de movimento dos personagens Bruno e Bianca usando subagentes, onde cada subagente ficará responsável por um sprite individual (como Bruno no sentido N com um subagente, e assim por diante), totalizando 8 subagentes por personagem e direção (N, S, O, L) para poses de andar e correr, com inspeção rigorosa contra bizarrices e movimentação usando ambas as pernas de forma realista. Gerar prévias visuais organizadas para análise do usuário antes de colocar os sprites em ação no jogo, preparando a integração e compilação do código do jogo.

Integrity mode: development

## Requirements

### R1. Geração de Sprites de Movimento com Subagentes Individuais
- Refazer os sprites de movimento para os protagonistas Bruno (`m`) e Bianca (`f`) mantendo o design visual UNIFESP (moletom verde escuro com logo UNIFESP, bolsa tiracolo, calça jeans escura, tênis).
- Gerar poses para as ações de andar (walk) e correr (run) utilizando exclusivamente os eixos N, S, O e L.
- Dividir a criação entre 8 subagentes dedicados, cada um responsável por um sprite individual de personagem e direção:
  1. Bruno sentido N (walk e run)
  2. Bruno sentido S (walk e run)
  3. Bruno sentido O (walk e run)
  4. Bruno sentido L (walk e run)
  5. Bianca sentido N (walk e run)
  6. Bianca sentido S (walk e run)
  7. Bianca sentido O (walk e run)
  8. Bianca sentido L (walk e run)
- Os movimentos de andar e correr devem ser realizados utilizando ambas as pernas dos personagens de modo que ao colocá-los em ação no jogo fique visualmente realista e condizente com a caminhada/corrida humana, sem bizarrices ou deformações.
- Salvar como PNGs individuais no tamanho 184x316 em `assets/sprites/`:
  - Caminhada (8 poses por direção e protagonista): `assets/sprites/player_{m,f}_walk_{up,down,left,right}_{0..7}.png`
  - Corrida (8 poses por direção e protagonista): `assets/sprites/player_{m,f}_run_{up,down,left,right}_{0..7}.png`
  - Compatibilidade legada: `assets/sprites/player_{m,f}_{up,down,left,right}_{0..2}.png` e `assets/sprites/player_{m,f}_run_{up,down,left,right}_{1..2}.png`

### R2. Inspeção Independente e Prévias para Análise do Usuário
- Realizar uma auditoria visual independente sobre cada resultado produzido pelos subagentes para checar bizarrices, alucinações visuais, descontinuidades ou erros anatômicos que afetem os sprites.
- Avaliar explicitamente a alternância coordenada de ambas as pernas em cada ciclo de animação.
- Gerar folhas de contato (contact sheets) ou prévias visuais animadas/organizadas para que o usuário possa analisar os sprites por conta própria antes de colocá-los em ação definitiva no jogo.

### R3. Integração ao Código e Compilação
- Atualizar `gui_battle.c` para dar suporte às novas 8 poses de caminhada e corrida para ambos os protagonistas.
- Assegurar que o jogo compile com `C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe` sem erros.

## Acceptance Criteria

### Sprites e Animação
- [ ] 128 arquivos PNG individuais nas dimensões 184x316 gerados em `assets/sprites/` cobrindo 8 poses de walk e 8 poses de run para N, S, O, L de Bruno (`m`) e Bianca (`f`).
- [ ] Arquivos de compatibilidade legada mantidos e consistentes em `assets/sprites/`.
- [ ] Todos os sprites utilizam exclusivamente os eixos N, S, O e L e respeitam a identidade visual UNIFESP.
- [ ] Animações de andar e correr utilizam ambas as pernas com alternância coordenada e sem bizarrices anatômicas.

### Inspeção e Prévias
- [ ] Relatório de inspeção independente preenchido para todos os 8 conjuntos de sprites, atestando conformidade anatômica e ausência de deformações.
- [ ] Folhas de contato e/ou prévias visuais organizadas geradas e disponibilizadas para análise direta do usuário.

### Código e Compilação
- [ ] `gui_battle.c` atualizado com o carregamento e mapeamento dos novos frames.
- [ ] `pokemon_battle.exe` compila com sucesso usando MinGW gcc sem erros.
