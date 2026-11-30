#include <stdlib.h>
#include <time.h>
#include "gui_battle.h"

int main(void) {
    srand((unsigned int)time(NULL));
    run_gui_game();
    return 0;
}
