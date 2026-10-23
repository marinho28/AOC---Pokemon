# Design do sistema de batalha

Resumo das decisões do grupo (rascunho vivo). Itens marcados com (?) ainda precisam ser confirmados.

## Tipos (6)
Planta, Fogo, Água, Normal, Terra e Elétrico. Tabela no esquema do Pokémon (ver `tabela_tipos.csv`).
- Elétrico: ×2 contra Água; ×½ contra Terra e contra Elétrico (a imunidade de Terra foi simplificada para ×½).
- Tipos iguais resistem entre si (Planta, Fogo e Água contra o próprio tipo = ×½).
- Normal não tem vantagem nem fraqueza.
- Tipo duplo: soma as duas relações do alvo (cada uma vale -1, 0 ou +1) e aplica shift pelo total.

## Criaturas (11)
- 3 iniciais: 1 Planta, 1 Fogo, 1 Água (panda bebê, vulcão humanoide, tubarão humanoide).
- 4 selvagens nos gramados do bosque: Trincaço (Normal), Giralolo (Normal), Rabito (Normal/Terra) e Spyke (Elétrico).
- 2 de Terra puro, só no ginásio (não capturáveis): Rocky e Richterino.
- 2 mistas, no encontro fixo do bosque: Rosaldo (Normal/Planta) e Nimbus (Elétrico/Água).
- Terra deixou de ser exclusivo do ginásio: o Rabito é Normal/Terra e aparece no bosque.
- Sem evolução. Sprites feitos pelo grupo.

## Encontro fixo no bosque
- Uma das 2 mistas, sorteada, em batalha.
- Se o jogador derrotar a criatura, não há segundo encontro.
- Motivo: todo jogador ter um tipo forte contra Terra (Água ou Planta) no ginásio.

## Batalha
- Menu: Lutar, Time, Mochila, Capturar, Fugir (a Mochila pode ficar em Time ou em Capturar).
- Time máximo: 4.
- Máximo de 3 golpes por criatura: 1 Normal + 2 do tipo dela. Golpes de agilidade permitidos. 15 golpes no total (ver `golpes.csv`), incluindo o Gira-Gira, golpe especial do Giralolo (valores provisórios).
- Ordem do turno pela agilidade (empate: o jogador). Golpes sobem ou derrubam a agilidade só durante a batalha.
- Dano: `poder + ATQ - DEF` (mínimo 1), com ×2 / ×½ por shift conforme o tipo.
- Variação pequena de dano e crítico de 1 em 16 (?). Sem erro de golpe. Sem bônus de mesmo tipo na v1.
- Fuga: sempre possível contra selvagem, impossível contra treinador.
- Efeitos de status (veneno etc.): só se sobrar tempo.

## PP e aprendizado de golpes
- Cada golpe tem PP (usos limitados). Regra: quanto mais forte, menos PP. Poder 7 = 8 PP, 6 = 15, 5 = 20, 4 = 25, status = 10 (ver `golpes.csv`).
- Golpes de poder 7 só são aprendidos no nível 7; os demais podem ser usados desde o nível 1 (coluna `nivel_aprende`), para que selvagens de nível 3–4 também tenham golpes. Antes disso o espaço do golpe fica bloqueado.
- PP atual é de cada criatura (não da espécie) e é restaurado no Pokécenter e na casa da mãe. Poção não restaura PP.
- Se todos os PP acabarem, a criatura usa Esforço (poder 3, sem limite de uso).

## Níveis e XP
- Iniciais começam no nível 5. Nível máximo 12.
- Por nível: +4 HP e +1 nos demais status, igual para todas.
- XP só ao derrotar: 5 × nível do inimigo.

## Captura
- Só contra selvagem, usando uma Pokébola.
- Funciona quando `HP_atual * 4 < HP_max`. Sem sorteio.

## Itens, loja e cura
- Itens: Pokébola, Poção, Revive (ver `itens.csv`).
- Poção cura 40% do HP máximo, calculado como `(HP_max * 51) >> 7`.
- Revive devolve metade do HP.
- Estoque inicial: Pokébolas dadas pelo professor (5?), 2 Poções no máximo, sem Revive (?).
- 500 créditos no início, sem outra fonte de dinheiro. Preços sugeridos: Pokébola 30, Poção 50, Revive 150 (?).
- Pokécenter com loja na cidade. A casa da mãe também cura de graça.
- Se o time inteiro desmaiar: volta para a casa da mãe com HP cheio.

## Em aberto
- Nomes e conceito visual das 10 criaturas.
- Times dos treinadores do bosque e do líder do ginásio (e níveis).
- Onde cada selvagem aparece.
- Ligação do modo pet com a batalha.
