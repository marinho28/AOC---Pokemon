# Pokémon Fire Red - Sistema de Combate 2D em C

Recriação jogável da batalha de **Pokémon Fire Red / Leaf Green (GBA / Gen 3)** desenvolvida em **Linguagem C**, com janela gráfica nativa, sprites oficiais e suporte completo a mouse e teclado!

---

## 🎮 Recursos Gráficos Implementados

1. **Janela Gráfica Nativa (Win32 + GDI + stb_image)**:
   - **60 FPS** com Double Buffering (sem oscilações na tela).
   - Não depende de nenhuma DLL externa (apenas bibliotecas nativas do Windows).
   - Renderização dos **sprites oficiais de Pokémon Fire Red** (frente e costas em PNG com canal Alpha / transparência).
2. **6 Cenários Oficiais de Batalha em Pixel Art (Proporção 16:9 Panorâmica)**:
   - 🏟️ **Ginásio Pokémon Oficial (`BG_GYM`)**: Arena coberta de estádio, arquibancadas com torcida, refletores e ringue de batalha.
   - 🌊 **Lago Sereno (`BG_LAKE`)**: Águas cristalinas com reflexos, vitórias-régias e margens com vegetação.
   - 🌲 **Floresta Mística (`BG_FOREST`)**: Árvores ancestrais, musgo brilhante, raios de sol e platôs naturais.
   - ⛰️ **Cume da Montanha (`BG_MOUNTAIN`)**: Penhasco rochoso acima do mar de nuvens com horizonte panorâmico.
   - 💎 **Caverna de Cristais (`BG_CAVE`)**: Salão subterrâneo com cristais luminescentes azuis/roxos e solo de pedra.
   - ☀️ **Campo Aberto / Rota de Kanto (`BG_FIELD`)**: Trilha com gramado verde, cerca de madeira e céu azul.

3. **Harmonia Visual e Posicionamento dos Pokémon**:
   - **Alinhamento Preciso nas Plataformas**: Os Pokémon ficam perfeitamente assentados sobre as plataformas desenhadas em cada terreno.
   - **Sombra de Contato Translúcida**: Sombra dinâmica suavizada renderizada sob os pés dos Pokémon, ancorando-os naturalmente ao solo (seja água, rocha, terra ou grama).
   - **Zero Sobreposição**: Os HUDs de vida e caixas de status ficam dispostos estrategicamente nos cantos livres da tela para não ocultar a arte do cenário nem os Pokémon.
3. **Placas de Status (HUDs) Féis à Imagem Oficial**:
   - **Placas Pixel-Art em Bege e Grafite**: Fundo creme/bege perolado (`#e8e8dc`) com contorno escuro (`#2a2d34`), idêntico à arte enviada.
   - **Tipografia Retro Pixel Oficial**: Fonte pixelada autêntica de Game Boy Advance nos nomes, níveis, contadores de dano e diálogos.
   - **Nome do Pokémon e Gênero Oficial**: Nomes em caixa alta com o símbolo de gênero (**♂** em azul ou **♀** em rosa).
   - **Nível Estilizado (`Lv. 5`)**: Composição idêntica à do Game Boy Advance.
   - **Badge Oficial `HP`**: Caixinha chanfrada em laranja com as letras "HP" em amarelo dourado.
   - **Barra de Vida com Efeito 3D Bevel (Duas Camadas)**:
     - Trilho interno escuro texturizado.
     - Barra preenchida em duas faixas horizontais com interpolação suave:
       - 🟩 **Verde brilhante** (> 50%)
       - 🟨 **Amarelo alaranjado** (20% a 50%)
       - 🟥 **Vermelho perigo** (< 20%)
   - **Barra de Experiência (`EXP Bar`) e Números de HP**: Números de HP (`27 / 29`) e barra ciano de EXP renderizados no estilo oficial.

4. **Painel de Controle e Diálogos de Batalha (HUD do Usuário)**:
   - **Barra Inferior Oficial**: Integrada diretamente do PNG fornecido, com a clássica caixa de diálogo bege à esquerda e o painel azul marinho com os 4 botões à direita (LUTAR, MOCHILA, POKÉMON, FUGIR).
   - **Cursor Dinâmico `▶` e Realce no Hover**: Ao passar o mouse sobre os botões, exibe o cursor clássico e ilumina a borda.
   - **Diálogo Formatado em 2 Linhas**: Quebra de linha inteligente para mensagens de combate com o triângulo piscante `▼` para avançar.
   - **Menu de Golpes (LUTAR)**: Grade 2x2 com os 4 ataques, PP, detalhes do golpe com badge do tipo (ex: [AGUA], [FOGO]), poder, precisão e botão [VOLTAR].

5. **Combate em Turnos Estritamente Sequencial (Animação de HP Passo a Passo)**:
   - **Decréscimo de Vida Individual**: A vida dos Pokémon não diminui mais junta! O primeiro atacante ataca, exibe o impacto/tremor e a barra de vida do defensor drena suavemente.
   - **Segundo Atacante Apenas Se Sobreviver**: Somente após o defensor receber o dano do primeiro ataque é que a sua ação ocorre. Se ele for derrotado, desmaia imediatamente e o combate é encerrado sem contra-ataque.

---

## ⚔️ Mecânica Oficial do Grupo (AOC - Tradução para Assembly)

O sistema de batalha foi totalmente reformulado para usar operações inteiras simples, deslocamentos de bits (*shifts* `<<` e `>>`) e regras modulares ideais para implementação em **Assembly (MIPS / RISC-V / x86)**:

1. **6 Tipos Oficiais (`tabela_tipos.csv` + Elétrico)**:
   - **Normal, Planta, Fogo, Água, Terra e Elétrico**.
   - Tipos iguais resistem entre si (Planta, Fogo, Água e Elétrico contra o próprio tipo = ×½).
   - Normal não tem vantagem nem fraqueza (relação neutra = 0).
   - **Elétrico**: Vantagem (+1) contra Água e Fogo; fraqueza (+1) recebendo super efetivo de Terra e Planta; dano padrão (0) contra Normal.
   - **Tipo Duplo**: Soma as duas relações do alvo (cada uma vale `-1`, `0` ou `+1`) e aplica deslocamento (*shift* aritmético) pelo total (`-2` a `+2`).

2. **Fórmula de Dano com Shifts Inteiros**:
   - `dano = poder + ATQ - DEF` (mínimo 1).
   - Se total > 0: `dano = dano << total` (×2 ou ×4).
   - Se total < 0: `dano = dano >> (-total)` (×½ ou ×¼).
   - **Acerto Crítico de 1 em 16**: Dobra o dano por shift (`dano << 1`).
   - Sem erro de golpe (100% determinístico).

3. **Ordem de Turno por Agilidade**:
   - A criatura com maior agilidade age primeiro (em caso de empate, o jogador tem prioridade).
   - Golpes como **Maratona** (+3 AGI própria) e **Espreguiçar** (-3 AGI inimiga) alteram a agilidade em combate.

4. **11 Criaturas Oficiais do Jogo (Status Base no Nível 5)**:
   | ID | Nome | Tipo 1 | Tipo 2 | HP | ATQ | DEF | AGI | Golpe 1 | Golpe 2 | Golpe 3 | 4° Golpe (PP ∞) | Local |
   |:--:|:-----|:-------|:-------|:--:|:---:|:---:|:---:|:--------|:--------|:--------|:----------------|:------|
   | 1 | **Bearso** | Planta | — | 40 | 8 | 9 | 6 | Arranhar | Chicotada | Folha Cortante | Esforço | Lab (inicial) |
   | 2 | **Lavitite** | Fogo | — | 35 | 11 | 8 | 7 | Investida | Brasa | Churrascada | Esforço | Lab (inicial) |
   | 3 | **Tubarina** | Água | — | 37 | 10 | 8 | 7 | Investida | Jato-Aquático | Nado Letal | Esforço | Lab (inicial) |
   | 4 | **Rabito** | Normal | Terra | 30 | 7 | 6 | 9 | Arranhar | Espreguiçar | Escavação Sísmica | Esforço | Bosque (Mato Alto - Comum ~35%) |
   | 5 | **Trincaço** | Normal | — | 38 | 6 | 8 | 4 | Arranhar | Maratona | Investida | Esforço | Bosque (Mato Alto - Comum ~35%) |
   | 6 | **Giralolo** | Normal | — | 34 | 8 | 7 | 6 | Gira-Gira | Maratona | Arranhar | Esforço | Raro (Futuro - Fora dos matos) |
   | 7 | **Rosaldo** | Normal | Planta | 40 | 7 | 8 | 5 | Chicotada | Espreguiçar | Investida | Esforço | Bosque (Mato Alto 10% & Fixo) |
   | 8 | **Nimbus** | Normal | Água | 36 | 8 | 7 | 7 | Jato-Aquático | Maratona | Investida | Esforço | Bosque (Mato Alto 10% & Fixo) |
   | 9 | **Rocky** | Terra | — | 40 | 9 | 9 | 4 | Arranhar | Espreguiçar | Escavação Sísmica | Esforço | Ginásio |
   | 10 | **Richterino** | Terra | — | 46 | 10 | 10 | 5 | Investida | Escavação Sísmica | Treme Terra | Esforço | Ginásio |
   | 11 | **Sparkie** | Elétrico | — | 36 | 10 | 7 | 9 | Investida | Choque do Trovão | Raio Elétrico | Esforço | Bosque (Mato Alto - 10%) |

   - **Progressão de Status por Nível (Acima do Nível 5)**: `+4 HP` e `+1` nos demais status (`ATQ`, `DEF`, `AGI`) por nível ganho, igual para todas.
   - **XP**: `5 × nível_inimigo` ao derrotar.

5. **Itens e Mochila (`itens.csv`)**:
   - **Pokébola**: Captura selvagem garantida se `HP_atual * 4 < HP_max` (sem sorteio!).
   - **Poção**: Cura 40% do HP máximo calculada por inteiro: `(HP_max * 51) >> 7`.
   - **Revive**: Revive com metade do HP: `HP_max >> 1`.

6. **14 Golpes Oficiais e `Esforço` como 4° Golpe Padrão (PP Infinito)**:
   - Todas as 10 criaturas possuem **4 espaços de ataque (`MAX_MOVES = 4`)**, onde o **4° golpe fixo é sempre `Esforço`** (Tipo Normal, Poder 3, `infinite_pp = 1`).
   - Quando os PPs dos 3 primeiros golpes se esgotam (ou a qualquer momento em que o jogador desejar), **Esforço** continua disponível com **PP infinito** (`PP: INF`), garantindo que nenhuma batalha fique travada.
   - Golpes de poder 7 (*Folha Cortante*, *Churrascada*, *Nado Letal*, *Treme Terra*) são aprendidos no nível 7; antes disso o espaço fica bloqueado.

---

## 📁 Estrutura do Código

- [`gui_battle.h`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/gui_battle.h) / [`gui_battle.c`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/gui_battle.c): Janela Win32 GDI 60 FPS, gerenciamento de menus (Lutar, Mochila, Equipe, Fugir), animações de golpes e captura.
- [`types.h`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/types.h) / [`types.c`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/types.c): Matriz oficial 5x5 de relações e cálculo de shifts para tipo duplo.
- [`pokemon.h`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/pokemon.h) / [`pokemon.c`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/pokemon.c): As 10 criaturas, os 13 golpes, fórmulas de dano por shift, progressão de status e inventário.
- [`battle.h`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/battle.h) / [`battle.c`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/battle.c): Modo texto no terminal para validação das instruções de baixo nível.
- [`main.c`](file:///c:/Users/mathe/OneDrive/Pokemon%20Fire%20Red%20-%20AOC/main.c): Seletor dos encontros oficiais (Encontro fixo no bosque, Bosque selvagem, Ginásio de Terra, Duelo de Iniciais e Modo Livre).
- `assets/sprites/`: Sprites de frente e costas em PNG com canal Alfa.
- `assets/backgrounds/`: Os 6 cenários oficiais.

---

## 🚀 Como Jogar

O executável já está compilado no diretório. Basta rodar:

```powershell
.\pokemon_battle.exe
```

Caso queira recompilar o projeto após qualquer alteração:
```powershell
gcc -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
```
