#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

enum { RK_MENU_NO_PANE = 0, RK_MENU_MICROPHONE = 1, RK_MENU_ACCESSIBILITY = 2, RK_MENU_GROUPS = 2 };

bool rk_menu_open(const uint8_t *icon, size_t icon_len, bool can_open_at_login);

void rk_menu_show(const uint8_t *text, size_t len, bool problem, uint32_t pane);

void rk_menu_offer(uint32_t group, const uint8_t *title, size_t len);

void rk_menu_choice(uint32_t group, const uint8_t *name, size_t len);

void rk_menu_rename(uint32_t group, uint32_t choice, const uint8_t *name, size_t len);
void rk_menu_tick(uint32_t group, uint32_t choice, bool on);

bool rk_menu_opened(void);

void rk_menu_step_back(void);

int32_t rk_menu_chosen(uint32_t group);

void rk_menu_action(const uint8_t *name, size_t len);

int32_t rk_menu_acted(void);

void rk_menu_alert(const uint8_t *title, size_t title_len, const uint8_t *text, size_t text_len, bool wait);

void rk_menu_dismiss(void);

void rk_menu_close(void);
