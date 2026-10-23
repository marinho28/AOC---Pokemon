/* =====================================================================
 * PROTÓTIPO DO SISTEMA DE BATALHA (em C) — JOGO AOC
 *
 * Objetivo: validar as regras do jogo antes de traduzir para assembly ARM.
 * Por isso o código segue regras propositais:
 *   - só int (sem float), sem malloc, sem divisão: usamos multiplicação e shift;
 *   - tabelas fixas em arrays (viram tabelas de dados no assembly);
 *   - funções de LÓGICA (seção 4) não imprimem nada e só mexem em números:
 *     são elas que serão traduzidas uma a uma e testadas na seção 5;
 *   - funções de TELA (seções 6 e 7) só existem no protótipo de terminal.
 *
 * Organização:
 *   1. Constantes e enums
 *   2. Tabelas de dados (tipos, golpes, espécies)   -> pasta docs/
 *   3. Estruturas do jogo (Criatura, Jogador, Lado)
 *   4. Lógica pura (dano, ordem, captura, itens, XP...)
 *   5. Testes automáticos
 *   6. Entrada e saída no terminal
 *   7. Loop de batalha
 *   8. main (menu de demonstração)
 *
 * Compilar e rodar:   clang -Wall -Wextra -o batalhas batalhas.c && ./batalhas
 * Valores marcados com (PROVISÓRIO) ainda dependem de decisão do grupo.
 * ===================================================================== */

#include <stdio.h>
#include <stdlib.h>   /* exit */

/* =====================================================================
 * 1. CONSTANTES E ENUMS
 * ===================================================================== */

enum TIPO   { NORMAL, PLANTA, FOGO, AGUA, TERRA, ELETRICO, SEM_TIPO };
enum EFEITO { NENHUM, AGI_SOBE, AGI_DESCE };
enum ITEM   { POKEBOLA, POCAO, REVIVE, N_ITENS };

/* Resultado de uma batalha */
enum RESULTADO { VITORIA, DERROTA, FUGA, CAPTURA };

#define NIVEL_BASE     5   /* nível em que os stats da tabela de espécies valem */
#define NIVEL_MAX     12
#define GANHO_HP       4   /* por nível acima do base */
#define GANHO_OUTROS   1   /* ATQ, DEF e AGI por nível acima do base */

#define MAX_GOLPES     3   /* golpes por criatura */
#define MAX_TIME       4   /* criaturas no time do jogador */
#define GOLPE_ESFORCO 13   /* id do golpe de emergência (quando nada mais pode ser usado) */

#define MUDANCA_AGI    2   /* quanto Maratona/Espreguiçar mudam a AGI (PROVISÓRIO) */
#define XP_POR_NIVEL  10   /* XP para subir = XP_POR_NIVEL * nível atual (PROVISÓRIO) */
#define XP_POR_VITORIA 5   /* XP ganho = XP_POR_VITORIA * nível do inimigo */

/* =====================================================================
 * 2. TABELAS DE DADOS
 * Regra da casa: a POSIÇÃO no array é o ID do csv. A posição 0 é
 * reservada ("vazio"), assim id == índice e 0 significa "nada".
 * ===================================================================== */

/* nomes, na MESMA ordem dos enums (o valor do enum é o índice) */
const char *nome_tipo[] = {"Normal", "Planta", "Fogo", "Agua", "Terra", "Eletrico", "-"};
const char *nome_item[] = {"Pokebola", "Pocao", "Revive"};

/* tabela_tipos[tipo do golpe][tipo do alvo] = expoente do multiplicador
 *   +1 -> dano x2      0 -> normal      -1 -> dano x1/2
 * Mesmos valores de docs/tabela_tipos.csv. */
const int tabela_tipos[6][6] = {
    /*  alvo:    NOR  PLA  FOG  AGU  TER  ELE */
    /* NORMAL   */ { 0,   0,   0,   0,   0,   0 },
    /* PLANTA   */ { 0,  -1,  -1,   1,   1,   0 },
    /* FOGO     */ { 0,   1,  -1,  -1,   0,   0 },
    /* AGUA     */ { 0,  -1,   1,  -1,   1,   0 },
    /* TERRA    */ { 0,  -1,   1,   0,   0,   0 },
    /* ELETRICO */ { 0,   0,   0,   1,  -1,  -1 },
};

struct Golpe {
    char nome[30];
    int tipo;            /* enum TIPO */
    int poder;           /* 0 = golpe de status (não causa dano) */
    int pp_max;          /* usos máximos (99 = sem limite) */
    int nivel_aprende;   /* nível mínimo para poder usar (1 = desde o início) */
    int efeito;          /* enum EFEITO */
};

struct Golpe golpes[16] = {
    {"---",               SEM_TIPO, 0,  0,  0, NENHUM},
    {"Investida",         NORMAL,   6, 15,  1, NENHUM},    /*  1 */
    {"Arranhar",          NORMAL,   4, 25,  1, NENHUM},    /*  2 */
    {"Folha Cortante",    PLANTA,   7,  8,  7, NENHUM},    /*  3 */
    {"Chicotada",         PLANTA,   5, 20,  1, NENHUM},    /*  4 */
    {"Churrascada",       FOGO,     7,  8,  7, NENHUM},    /*  5 */
    {"Brasa",             FOGO,     5, 20,  1, NENHUM},    /*  6 */
    {"Nado Letal",        AGUA,     7,  8,  7, NENHUM},    /*  7 */
    {"Jato Aquatico",     AGUA,     5, 20,  1, NENHUM},    /*  8 */
    {"Tremeterra",        TERRA,    7,  8,  7, NENHUM},    /*  9 */
    {"Escavacao Sismica", TERRA,    5, 20,  1, NENHUM},    /* 10 */
    {"Maratona",          NORMAL,   0, 10,  1, AGI_SOBE},  /* 11 */
    {"Espreguicar",       NORMAL,   0, 10,  1, AGI_DESCE}, /* 12 */
    {"Esforco",           NORMAL,   3, 99,  1, NENHUM},    /* 13 */
    {"Gira-Gira",         NORMAL,   5, 15,  1, NENHUM},    /* 14 (PROVISÓRIO) */
    {"Giga-Volt",         ELETRICO, 7,  8,  7, NENHUM},    /* 15 */
};

struct Especie {
    char nome[20];
    int tipo1;
    int tipo2;           /* SEM_TIPO se não houver */
    int hp, atq, def, agi;          /* stats no NIVEL_BASE */
    int golpes[MAX_GOLPES];         /* ids dos golpes (0 = sem golpe) */
};

struct Especie especies[12] = {
    {"---",        SEM_TIPO, SEM_TIPO,  0,  0,  0, 0, {0, 0, 0}},
    {"Bearso",     PLANTA,   SEM_TIPO, 40,  8,  9, 6, {2,  4,  3}},   /*  1 */
    {"Lavitite",   FOGO,     SEM_TIPO, 35, 11,  8, 7, {1,  6,  5}},   /*  2 */
    {"Tubarina",   AGUA,     SEM_TIPO, 37, 10,  8, 7, {1,  8,  7}},   /*  3 */
    {"Rabito",     NORMAL,   TERRA,    30,  7,  6, 9, {2, 12, 10}},   /*  4 */
    {"Trincaco",   NORMAL,   SEM_TIPO, 38,  6,  8, 4, {2, 11,  1}},   /*  5 */
    {"Giralolo",   NORMAL,   SEM_TIPO, 34,  8,  7, 6, {14, 11, 2}},   /*  6 */
    {"Rosaldo",    NORMAL,   PLANTA,   40,  7,  8, 5, {4, 12,  1}},   /*  7 */
    {"Nimbus",     ELETRICO, AGUA,     36,  8,  7, 7, {8, 11,  1}},   /*  8 */
    {"Rocky",      TERRA,    SEM_TIPO, 40,  9,  9, 4, {2, 12, 10}},   /*  9 */
    {"Richterino", TERRA,    SEM_TIPO, 46, 10, 10, 5, {1, 10,  9}},   /* 10 */
    {"Spyke",      ELETRICO, SEM_TIPO, 36,  9,  7, 10, {2, 15, 11}},   /* 11 */
};

/* =====================================================================
 * 3. ESTRUTURAS DO JOGO
 * ===================================================================== */

/* Criatura: a instância (o SEU Bearso). Guarda o que muda na partida.
 * A Especie é o molde fixo; a Criatura aponta para ela pelo id. */
struct Criatura {
    int especie;               /* id em especies[] */
    int nivel;
    int xp;                    /* XP acumulado rumo ao próximo nível */
    int hp_max, hp_atual;      /* hp_atual == 0 -> desmaiada */
    int atq, def, agi;         /* já calculados para o nível */
    int pp[MAX_GOLPES];        /* PP restantes de cada golpe */
};

/* Jogador: time e mochila */
struct Jogador {
    struct Criatura time[MAX_TIME];
    int n_time;                /* quantas criaturas o time tem */
    int itens[N_ITENS];        /* quantidade de cada item (enum ITEM) */
};

/* Lado de uma batalha: quem está em campo + mudanças temporárias.
 * mod_agi só vale durante a batalha e zera ao trocar de criatura. */
struct Lado {
    struct Criatura *ativa;    /* ponteiro: aponta para a criatura no time */
    int mod_agi;
};

/* =====================================================================
 * 4. LÓGICA PURA (sem printf) — é isto que vira assembly
 * ===================================================================== */

/* Cria uma criatura da espécie `id` no nível `nivel`.
 * stat = base + (nivel - NIVEL_BASE) * ganho */
struct Criatura criar_criatura(int id, int nivel) {
    struct Especie e = especies[id];
    int d = nivel - NIVEL_BASE;
    struct Criatura c;
    c.especie  = id;
    c.nivel    = nivel;
    c.xp       = 0;
    c.hp_max   = e.hp  + d * GANHO_HP;
    c.hp_atual = c.hp_max;
    c.atq      = e.atq + d * GANHO_OUTROS;
    c.def      = e.def + d * GANHO_OUTROS;
    c.agi      = e.agi + d * GANHO_OUTROS;
    for (int k = 0; k < MAX_GOLPES; k++)
        c.pp[k] = golpes[e.golpes[k]].pp_max;
    return c;
}

/* Expoente do multiplicador de tipo: soma a relação com cada tipo do alvo.
 * Resultado entre -2 e +2 (x1/4 ... x4). */
int multiplicador(int tipo_golpe, int tipo1_alvo, int tipo2_alvo) {
    int e = tabela_tipos[tipo_golpe][tipo1_alvo];
    if (tipo2_alvo != SEM_TIPO)
        e += tabela_tipos[tipo_golpe][tipo2_alvo];
    return e;
}

/* Dano = poder + ATQ - DEF (mínimo 1), depois shift pelo tipo (mínimo 1).
 * Golpe de status (poder 0) causa 0. Recebe só ints: fácil de testar. */
int calcula_dano(int poder, int atq, int def, int tipo_golpe, int tipo1_alvo, int tipo2_alvo) {
    if (poder == 0) return 0;
    int dano = poder + atq - def;
    if (dano < 1) dano = 1;
    int e = multiplicador(tipo_golpe, tipo1_alvo, tipo2_alvo);
    if (e > 0) dano = dano << e;        /* x2 ou x4 */
    if (e < 0) dano = dano >> (-e);     /* /2 ou /4 */
    if (dano < 1) dano = 1;
    return dano;
}

/* Dano que a criatura `a` causaria em `b` usando o slot de golpe `k`. */
int dano_do_golpe(const struct Criatura *a, int k, const struct Criatura *b) {
    int id = especies[a->especie].golpes[k];
    if (k < 0) id = GOLPE_ESFORCO;
    struct Golpe g = golpes[id];
    struct Especie eb = especies[b->especie];
    return calcula_dano(g.poder, a->atq, b->def, g.tipo, eb.tipo1, eb.tipo2);
}

/* 1 se o slot `k` pode ser usado: existe, tem PP e o nível permite. */
int golpe_disponivel(const struct Criatura *c, int k) {
    int id = especies[c->especie].golpes[k];
    if (id == 0) return 0;
    if (c->pp[k] <= 0) return 0;
    if (c->nivel < golpes[id].nivel_aprende) return 0;
    return 1;
}

/* 1 se a criatura não tem NENHUM golpe disponível (vai usar Esforço). */
int sem_golpes(const struct Criatura *c) {
    for (int k = 0; k < MAX_GOLPES; k++)
        if (golpe_disponivel(c, k)) return 0;
    return 1;
}

/* IA do inimigo (determinística): o golpe disponível de maior dano.
 * Empate: o primeiro da lista. Sem golpe de dano: usa um de status.
 * Devolve o slot (0..2) ou -1 para Esforço. */
int escolhe_golpe_ia(const struct Criatura *ia, const struct Criatura *alvo) {
    int melhor = -1, melhor_dano = 0, status = -1;
    for (int k = 0; k < MAX_GOLPES; k++) {
        if (!golpe_disponivel(ia, k)) continue;
        int d = dano_do_golpe(ia, k, alvo);
        if (d == 0) { if (status < 0) status = k; continue; }
        if (d > melhor_dano) { melhor = k; melhor_dano = d; }
    }
    if (melhor >= 0) return melhor;
    return status;           /* -1 se nem status houver -> Esforço */
}

/* AGI efetiva na batalha (nunca menor que 1). */
int agi_efetiva(int agi, int mod) {
    int a = agi + mod;
    return a < 1 ? 1 : a;
}

/* 1 se o jogador age primeiro. Empate favorece o jogador. */
int jogador_primeiro(int agi_jogador, int agi_inimigo) {
    return agi_jogador >= agi_inimigo;
}

/* Captura determinística: funciona se HP_atual * 4 < HP_max (menos de 25%). */
int pode_capturar(int hp_atual, int hp_max) {
    return hp_atual * 4 < hp_max;
}

/* Poção: cura 40% do HP máximo, sem passar do máximo. 40% ~ 51/128.
 * Devolve o novo HP. Não funciona em criatura desmaiada (devolve 0). */
int cura_pocao(int hp_atual, int hp_max) {
    if (hp_atual == 0) return 0;
    int novo = hp_atual + ((hp_max * 51) >> 7);
    return novo > hp_max ? hp_max : novo;
}

/* Revive: só em desmaiada; volta com metade do HP. Devolve o novo HP. */
int usa_revive(int hp_atual, int hp_max) {
    if (hp_atual != 0) return hp_atual;
    return hp_max >> 1;
}

int xp_da_vitoria(int nivel_inimigo) {
    return XP_POR_VITORIA * nivel_inimigo;
}

/* Soma XP e sobe de nível quantas vezes der. Cada nível: +4 HP (máx e
 * atual) e +1 nos outros. Devolve quantos níveis subiu. */
int ganha_xp(struct Criatura *c, int xp) {
    int subiu = 0;
    c->xp += xp;
    while (c->nivel < NIVEL_MAX && c->xp >= XP_POR_NIVEL * c->nivel) {
        c->xp -= XP_POR_NIVEL * c->nivel;
        c->nivel++;
        c->hp_max   += GANHO_HP;
        c->hp_atual += GANHO_HP;
        c->atq += GANHO_OUTROS;
        c->def += GANHO_OUTROS;
        c->agi += GANHO_OUTROS;
        subiu++;
    }
    if (c->nivel == NIVEL_MAX) c->xp = 0;
    return subiu;
}

/* Cura total (Pokécenter / casa da mãe): HP e PP cheios. */
void cura_total(struct Criatura *c) {
    c->hp_atual = c->hp_max;
    for (int k = 0; k < MAX_GOLPES; k++)
        c->pp[k] = golpes[especies[c->especie].golpes[k]].pp_max;
}

/* Índice da primeira criatura de pé no time a partir de `inicio`, ou -1. */
int proxima_de_pe(const struct Criatura *time, int n, int inicio) {
    for (int i = inicio; i < n; i++)
        if (time[i].hp_atual > 0) return i;
    return -1;
}

/* =====================================================================
 * 5. TESTES AUTOMÁTICOS
 * Cada caso tem resposta conhecida (calculada à mão). Quando o assembly
 * existir, os mesmos casos servem para conferir a tradução.
 * ===================================================================== */

int testes_ok = 0, testes_falha = 0;

void confere(int obtido, int esperado, const char *descricao) {
    if (obtido == esperado) testes_ok++;
    else {
        testes_falha++;
        printf("  FALHOU: %s (esperado %d, obtido %d)\n", descricao, esperado, obtido);
    }
}

void rodar_testes(void) {
    testes_ok = testes_falha = 0;

    /* multiplicador */
    confere(multiplicador(FOGO,   PLANTA, SEM_TIPO),  1, "Fogo -> Planta e forte");
    confere(multiplicador(PLANTA, FOGO,   SEM_TIPO), -1, "Planta -> Fogo e fraco");
    confere(multiplicador(AGUA,   FOGO,   SEM_TIPO),  1, "Agua -> Fogo e forte");
    confere(multiplicador(NORMAL, TERRA,  SEM_TIPO),  0, "Normal -> Terra e neutro");
    confere(multiplicador(PLANTA, NORMAL, TERRA),     1, "Planta -> Rabito (Normal/Terra)");
    confere(multiplicador(ELETRICO, AGUA,   SEM_TIPO),  1, "Eletrico -> Agua e forte");
    confere(multiplicador(ELETRICO, TERRA,  SEM_TIPO), -1, "Eletrico -> Terra e fraco (imunidade simplificada)");
    confere(multiplicador(AGUA,   ELETRICO, AGUA),     -1, "Agua -> Nimbus (Eletrico/Agua): so o Agua resiste");
    confere(multiplicador(ELETRICO, ELETRICO, AGUA),   0, "Eletrico -> Nimbus (Eletrico/Agua): -1 + 1 = 0");

    /* calcula_dano */
    confere(calcula_dano(5, 11, 9, FOGO, PLANTA, SEM_TIPO), 14, "Brasa de Lavitite em Bearso: 7 x2");
    confere(calcula_dano(5,  8, 8, PLANTA, FOGO, SEM_TIPO),  2, "Chicotada de Bearso em Lavitite: 5 /2");
    confere(calcula_dano(6,  6, 20, NORMAL, NORMAL, SEM_TIPO), 1, "dano minimo e 1");
    confere(calcula_dano(0, 10, 5, NORMAL, NORMAL, SEM_TIPO),  0, "golpe de status nao causa dano");
    confere(calcula_dano(7, 10, 8, AGUA, TERRA, SEM_TIPO),    18, "Nado Letal em Terra: 9 x2");

    /* criar_criatura */
    struct Criatura g = criar_criatura(6, 8);
    confere(g.hp_max, 46, "Giralolo Lv8 HP");
    confere(g.atq,    11, "Giralolo Lv8 ATQ");
    confere(g.def,    10, "Giralolo Lv8 DEF");
    confere(g.agi,     9, "Giralolo Lv8 AGI");
    confere(g.pp[0],  15, "Giralolo PP do Gira-Gira");

    /* Spyke (Eletrico) */
    struct Criatura sp = criar_criatura(11, 5);
    confere(sp.hp_max, 36, "Spyke Lv5 HP");
    confere(sp.agi,    10, "Spyke Lv5 AGI");
    confere(golpe_disponivel(&sp, 1), 0, "Spyke Lv5 nao usa Giga-Volt");

    /* golpe bloqueado por nível */
    struct Criatura b5 = criar_criatura(1, 5), b7 = criar_criatura(1, 7);
    confere(golpe_disponivel(&b5, 2), 0, "Bearso Lv5 nao usa Folha Cortante");
    confere(golpe_disponivel(&b7, 2), 1, "Bearso Lv7 usa Folha Cortante");

    /* IA */
    struct Criatura lav = criar_criatura(2, 5);
    confere(escolhe_golpe_ia(&lav, &b5), 1, "Lavitite escolhe Brasa contra Bearso");
    lav.pp[0] = lav.pp[1] = 0;
    confere(escolhe_golpe_ia(&lav, &b5), -1, "sem PP e com golpe bloqueado: Esforco");

    /* ordem do turno */
    confere(jogador_primeiro(7, 7), 1, "empate de AGI: jogador primeiro");
    confere(jogador_primeiro(6, 7), 0, "inimigo mais rapido age primeiro");
    confere(agi_efetiva(2, -2), 1, "AGI efetiva nunca abaixo de 1");

    /* captura e itens */
    confere(pode_capturar(8, 34), 1, "captura com 8/34");
    confere(pode_capturar(9, 34), 0, "nao captura com 9/34");
    confere(cura_pocao(10, 40), 25, "pocao cura 15 de 40");
    confere(cura_pocao(35, 40), 40, "pocao nao passa do maximo");
    confere(cura_pocao(0, 40),   0, "pocao nao funciona em desmaiada");
    confere(usa_revive(0, 41),  20, "revive volta com metade");

    /* XP e nível */
    struct Criatura x = criar_criatura(6, 5);
    confere(ganha_xp(&x, 49), 0, "49 XP ainda nao sobe do 5");
    confere(ganha_xp(&x, 1),  1, "50 XP sobe para o 6");
    confere(x.hp_max, 38, "HP maximo apos subir");
    struct Criatura y = criar_criatura(6, 5);
    confere(ganha_xp(&y, 115), 2, "115 XP: sobe dois niveis");
    confere(y.xp, 5, "sobra de XP");
    confere(xp_da_vitoria(4), 20, "XP por vencer nivel 4");

    printf("Testes: %d ok, %d falharam\n", testes_ok, testes_falha);
}

/* =====================================================================
 * 6. ENTRADA E SAÍDA NO TERMINAL (só no protótipo)
 * ===================================================================== */

/* Lê um número inteiro do teclado. Devolve -1 se não for número.
 * Se a entrada acabar (Ctrl+D), encerra o programa. */
int ler_numero(void) {
    char linha[32];
    int n;
    if (!fgets(linha, sizeof linha, stdin)) exit(0);
    if (sscanf(linha, "%d", &n) != 1) return -1;
    return n;
}

const char *nome_de(const struct Criatura *c) {
    return especies[c->especie].nome;
}

void barra_hp(const struct Criatura *c) {
    int cheio = (c->hp_atual * 20) / (c->hp_max ? c->hp_max : 1);  /* só tela */
    printf("[");
    for (int i = 0; i < 20; i++) printf(i < cheio ? "=" : " ");
    printf("] %d/%d", c->hp_atual, c->hp_max);
}

void mostra_campo(const struct Lado *j, const struct Lado *i) {
    printf("\n-----------------------------------------------\n");
    printf(" Inimigo: %-10s Lv.%-2d ", nome_de(i->ativa), i->ativa->nivel);
    barra_hp(i->ativa);
    printf("\n Voce:    %-10s Lv.%-2d ", nome_de(j->ativa), j->ativa->nivel);
    barra_hp(j->ativa);
    printf("\n-----------------------------------------------\n");
}

void mostra_time(const struct Jogador *p) {
    for (int i = 0; i < p->n_time; i++) {
        const struct Criatura *c = &p->time[i];
        printf("  [%d] %-10s Lv.%-2d HP %d/%d%s\n", i + 1, nome_de(c), c->nivel,
               c->hp_atual, c->hp_max, c->hp_atual == 0 ? " (desmaiada)" : "");
    }
}

/* =====================================================================
 * 7. LOOP DE BATALHA
 * ===================================================================== */

/* Executa o golpe do slot k (-1 = Esforço) de `atk` contra `def`. */
void executa_golpe(struct Lado *atk, struct Lado *def, int k) {
    struct Criatura *a = atk->ativa, *b = def->ativa;
    int id = (k < 0) ? GOLPE_ESFORCO : especies[a->especie].golpes[k];
    struct Golpe g = golpes[id];
    if (k >= 0) a->pp[k]--;

    printf(" > %s usou %s!\n", nome_de(a), g.nome);

    if (g.efeito == AGI_SOBE) {
        atk->mod_agi += MUDANCA_AGI;
        printf("   A agilidade de %s subiu!\n", nome_de(a));
    } else if (g.efeito == AGI_DESCE) {
        def->mod_agi -= MUDANCA_AGI;
        printf("   A agilidade de %s caiu!\n", nome_de(b));
    }
    if (g.poder == 0) return;

    struct Especie eb = especies[b->especie];
    int e = multiplicador(g.tipo, eb.tipo1, eb.tipo2);
    int dano = calcula_dano(g.poder, a->atq, b->def, g.tipo, eb.tipo1, eb.tipo2);
    b->hp_atual -= dano;
    if (b->hp_atual < 0) b->hp_atual = 0;

    if (e > 0) printf("   Foi super efetivo!\n");
    if (e < 0) printf("   Nao foi muito efetivo...\n");
    printf("   %s perdeu %d de HP.\n", nome_de(b), dano);
}

/* Menu de golpes do jogador. Devolve o slot, -1 para Esforço ou -2 para voltar. */
int escolhe_golpe_jogador(const struct Criatura *c) {
    if (sem_golpes(c)) {
        printf(" %s nao tem golpes disponiveis e vai usar Esforco!\n", nome_de(c));
        return -1;
    }
    while (1) {
        printf(" Golpes:\n");
        for (int k = 0; k < MAX_GOLPES; k++) {
            int id = especies[c->especie].golpes[k];
            if (id == 0) continue;
            struct Golpe g = golpes[id];
            printf("  [%d] %-18s %-6s poder %d  PP %d/%d", k + 1, g.nome,
                   nome_tipo[g.tipo], g.poder, c->pp[k], g.pp_max);
            if (c->nivel < g.nivel_aprende) printf("  (aprende no Lv.%d)", g.nivel_aprende);
            printf("\n");
        }
        printf("  [0] Voltar\n > ");
        int op = ler_numero();
        if (op == 0) return -2;
        if (op >= 1 && op <= MAX_GOLPES && golpe_disponivel(c, op - 1)) return op - 1;
        printf(" Esse golpe nao pode ser usado.\n");
    }
}

/* Troca a criatura do jogador. `obrigatoria` = a atual desmaiou (não dá para voltar).
 * Devolve 1 se trocou. */
int troca_criatura(struct Jogador *p, struct Lado *j, int obrigatoria) {
    while (1) {
        printf(" Escolha a criatura:\n");
        mostra_time(p);
        if (!obrigatoria) printf("  [0] Voltar\n");
        printf(" > ");
        int op = ler_numero();
        if (op == 0 && !obrigatoria) return 0;
        if (op >= 1 && op <= p->n_time) {
            struct Criatura *c = &p->time[op - 1];
            if (c == j->ativa)          { printf(" Ja esta em campo.\n"); continue; }
            if (c->hp_atual == 0)       { printf(" Esta desmaiada.\n");    continue; }
            j->ativa = c;
            j->mod_agi = 0;
            printf(" Vai, %s!\n", nome_de(c));
            return 1;
        }
    }
}

/* Mochila: Poção ou Revive. Devolve 1 se usou um item (gasta o turno). */
int usa_mochila(struct Jogador *p) {
    printf(" Mochila: [1] Pocao x%d  [2] Revive x%d  [0] Voltar\n > ",
           p->itens[POCAO], p->itens[REVIVE]);
    int op = ler_numero();
    int item = (op == 1) ? POCAO : (op == 2) ? REVIVE : -1;
    if (item < 0) return 0;
    if (p->itens[item] == 0) { printf(" Voce nao tem %s.\n", nome_item[item]); return 0; }

    printf(" Usar em quem?\n");
    mostra_time(p);
    printf(" > ");
    int alvo = ler_numero() - 1;
    if (alvo < 0 || alvo >= p->n_time) return 0;
    struct Criatura *c = &p->time[alvo];

    int antes = c->hp_atual;
    c->hp_atual = (item == POCAO) ? cura_pocao(antes, c->hp_max) : usa_revive(antes, c->hp_max);
    if (c->hp_atual == antes) { printf(" Nao teve efeito.\n"); return 0; }
    p->itens[item]--;
    printf(" %s recuperou %d de HP.\n", nome_de(c), c->hp_atual - antes);
    return 1;
}

/* Dá XP à criatura e avisa sobre nível e golpes novos. */
void recompensa(struct Criatura *c, int nivel_inimigo) {
    int xp = xp_da_vitoria(nivel_inimigo);
    printf(" %s ganhou %d de XP.\n", nome_de(c), xp);
    int nivel_antes = c->nivel;
    if (ganha_xp(c, xp) == 0) return;
    printf(" %s subiu para o nivel %d!\n", nome_de(c), c->nivel);
    for (int k = 0; k < MAX_GOLPES; k++) {
        struct Golpe g = golpes[especies[c->especie].golpes[k]];
        if (g.nivel_aprende > nivel_antes && g.nivel_aprende <= c->nivel)
            printf(" %s agora pode usar %s!\n", nome_de(c), g.nome);
    }
}

/* Batalha completa. `inimigos` é o time adversário (1 criatura se selvagem).
 * Devolve enum RESULTADO. */
int batalha(struct Jogador *p, struct Criatura *inimigos, int n_inimigos, int selvagem) {
    int idx_ini = 0;
    int idx_jog = proxima_de_pe(p->time, p->n_time, 0);
    if (idx_jog < 0) return DERROTA;

    struct Lado jog = { &p->time[idx_jog], 0 };
    struct Lado ini = { &inimigos[0], 0 };

    if (selvagem) printf("\n Um %s selvagem apareceu!\n", nome_de(ini.ativa));
    else          printf("\n O treinador enviou %s!\n", nome_de(ini.ativa));
    printf(" Vai, %s!\n", nome_de(jog.ativa));

    while (1) {
        mostra_campo(&jog, &ini);
        printf(" [1] Lutar  [2] Time  [3] Mochila  [4] Capturar  [5] Fugir\n > ");
        int op = ler_numero();
        int golpe_jog = -2;     /* -2 = jogador não ataca neste turno */

        if (op == 1) {
            golpe_jog = escolhe_golpe_jogador(jog.ativa);
            if (golpe_jog == -2) continue;               /* voltou */
        } else if (op == 2) {
            if (!troca_criatura(p, &jog, 0)) continue;
        } else if (op == 3) {
            if (!usa_mochila(p)) continue;
        } else if (op == 4) {
            if (!selvagem)               { printf(" Nao da para capturar criatura de treinador!\n"); continue; }
            if (p->itens[POKEBOLA] == 0) { printf(" Voce nao tem Pokebolas.\n"); continue; }
            if (p->n_time == MAX_TIME)   { printf(" Seu time esta cheio.\n"); continue; }
            p->itens[POKEBOLA]--;
            printf(" Voce jogou uma Pokebola...\n");
            if (pode_capturar(ini.ativa->hp_atual, ini.ativa->hp_max)) {
                p->time[p->n_time++] = *ini.ativa;     /* copia a criatura para o time */
                printf(" %s foi capturado!\n", nome_de(ini.ativa));
                return CAPTURA;
            }
            printf(" Ele escapou! (precisa estar com menos de 25%% do HP)\n");
        } else if (op == 5) {
            if (selvagem) { printf(" Voce fugiu!\n"); return FUGA; }
            printf(" Nao da para fugir de batalha de treinador!\n");
            continue;
        } else {
            continue;
        }

        /* ----- execução do turno ----- */
        int golpe_ini = escolhe_golpe_ia(ini.ativa, jog.ativa);
        int jog_primeiro = (golpe_jog == -2) ? 1 :      /* trocar/item/captura vêm antes */
            jogador_primeiro(agi_efetiva(jog.ativa->agi, jog.mod_agi),
                             agi_efetiva(ini.ativa->agi, ini.mod_agi));

        if (jog_primeiro) {
            if (golpe_jog != -2) executa_golpe(&jog, &ini, golpe_jog);
            if (ini.ativa->hp_atual > 0) executa_golpe(&ini, &jog, golpe_ini);
        } else {
            executa_golpe(&ini, &jog, golpe_ini);
            if (jog.ativa->hp_atual > 0) executa_golpe(&jog, &ini, golpe_jog);
        }

        /* ----- inimigo desmaiou? ----- */
        if (ini.ativa->hp_atual == 0) {
            printf(" %s desmaiou!\n", nome_de(ini.ativa));
            recompensa(jog.ativa, ini.ativa->nivel);
            idx_ini = proxima_de_pe(inimigos, n_inimigos, idx_ini + 1);
            if (idx_ini < 0) { printf("\n Voce venceu!\n"); return VITORIA; }
            ini.ativa = &inimigos[idx_ini];
            ini.mod_agi = 0;
            printf(" O treinador enviou %s!\n", nome_de(ini.ativa));
        }

        /* ----- criatura do jogador desmaiou? ----- */
        if (jog.ativa->hp_atual == 0) {
            printf(" %s desmaiou!\n", nome_de(jog.ativa));
            if (proxima_de_pe(p->time, p->n_time, 0) < 0) {
                printf("\n Todo o seu time desmaiou...\n");
                return DERROTA;
            }
            troca_criatura(p, &jog, 1);
        }
    }
}

/* =====================================================================
 * 8. MAIN — menu de demonstração
 * ===================================================================== */

int main(void) {
    rodar_testes();

    struct Jogador p = { .n_time = 0 };
    p.itens[POKEBOLA] = 5;      /* estoque inicial (PROVISÓRIO, ver design-batalha.md) */
    p.itens[POCAO]    = 2;
    p.itens[REVIVE]   = 0;

    printf("\nEscolha seu inicial: [1] Bearso (Planta)  [2] Lavitite (Fogo)  [3] Tubarina (Agua)\n > ");
    int ini = ler_numero();
    if (ini < 1 || ini > 3) ini = 1;
    p.time[p.n_time++] = criar_criatura(ini, 5);

    while (1) {
        printf("\n===== MENU =====\n");
        printf(" [1] Andar no gramado (selvagem)\n");
        printf(" [2] Desafiar o ginasio (Rocky Lv8 + Richterino Lv9)\n");
        printf(" [3] Ver time e mochila\n");
        printf(" [4] Descansar na casa da mae (cura tudo)\n");
        printf(" [0] Sair\n > ");
        int op = ler_numero();

        if (op == 0) break;
        if (op == 1) {
            /* encontro fixo para a demo: Giralolo nível 4 (sorteio entra depois) */
            struct Criatura selv = criar_criatura(6, 4);
            int r = batalha(&p, &selv, 1, 1);
            if (r == DERROTA) {
                printf(" Voce voltou para a casa da mae.\n");
                for (int i = 0; i < p.n_time; i++) cura_total(&p.time[i]);
            }
        } else if (op == 2) {
            struct Criatura gin[2] = { criar_criatura(9, 8), criar_criatura(10, 9) };
            int r = batalha(&p, gin, 2, 0);
            if (r == DERROTA) {
                printf(" Voce voltou para a casa da mae.\n");
                for (int i = 0; i < p.n_time; i++) cura_total(&p.time[i]);
            }
        } else if (op == 3) {
            mostra_time(&p);
            printf("  Mochila: Pokebola x%d, Pocao x%d, Revive x%d\n",
                   p.itens[POKEBOLA], p.itens[POCAO], p.itens[REVIVE]);
        } else if (op == 4) {
            for (int i = 0; i < p.n_time; i++) cura_total(&p.time[i]);
            printf(" Todo o time foi curado.\n");
        }
    }
    return 0;
}
