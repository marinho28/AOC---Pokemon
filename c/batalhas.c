#include<stdio.h>

enum TIPO {NORMAL,PLANTA,FOGO,AGUA,TERRA,SEM_TIPO};

enum EFEITO {NENHUM, AGI_SOBE, AGI_DESCE};


struct Golpe{
    char nome[30];
    int tipo;                //Tipo do ataque              
    int poder;               //Valor base do golpe(se for de efeito colocar 0)
    int pp_max ;             //Numero max de ataques
    int nivel_aprende ;      //Nivel minimo para usar o golpe
    int efeito;              //Valor de enum EFEITO
};


struct Golpe golpes[13] = {
    {"Investida",           NORMAL, 6, 15, 5, NENHUM},
    {"Arranhar",            NORMAL, 4, 25, 5, NENHUM},
    {"Folha Cortante",      PLANTA, 7, 8, 7,  NENHUM},
    {"Chicotada",           PLANTA, 5, 20, 5, NENHUM},
    {"Churrascada",         FOGO,   7, 8, 7,  NENHUM},
    {"Brasa",               FOGO,   5, 20, 5, NENHUM},
    {"Nado Letal",          AGUA,   7, 8, 7,  NENHUM},
    {"Jato Aquático",       AGUA,   5, 20, 5, NENHUM},
    {"Tremeterra",          TERRA,  7, 8, 7,  NENHUM},
    {"Escavação Sísmica",   TERRA,  5, 20, 5, NENHUM},
    {"Maratona",            NORMAL, 0, 10, 5, AGI_SOBE},
    {"Espreguiçar",         NORMAL, 0, 10, 5, AGI_DESCE},
    {"Esforço",             NORMAL, 3, 99, 1, NENHUM},
};


int main (){
    struct Golpe g = golpes[2]; 

    printf("Nome:    %s\n", g.nome);
    printf("Poder:   %d\n", g.poder);
    printf("PP:      %d\n", g.pp_max);
    printf("Nivel:   %d\n", g.nivel_aprende);
    return 0;
}




