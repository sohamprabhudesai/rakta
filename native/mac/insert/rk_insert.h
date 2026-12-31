#pragma once
#include <ApplicationServices/ApplicationServices.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct RkLoan RkLoan;

AXUIElementRef rk_insert_focused(void);

void rk_insert_front(uint8_t *id, size_t id_len, uint8_t *name, size_t name_len);

bool rk_insert_is_secure(AXUIElementRef field);

bool rk_insert_writable(AXUIElementRef field);

bool rk_insert_read(AXUIElementRef field, int64_t *count, int64_t *start, int64_t *selected);

bool rk_insert_has_text(AXUIElementRef field, int64_t start, const uint8_t *text, size_t len);

bool rk_insert_text(AXUIElementRef field, int64_t start, int64_t length, uint8_t *text, size_t len);

bool rk_insert_starts_line(AXUIElementRef field);

bool rk_insert_editable(AXUIElementRef field);

void rk_insert_select(AXUIElementRef field, int64_t start, int64_t length);

bool rk_insert_replace(AXUIElementRef field, const uint8_t *text, size_t len);

void rk_insert_release(AXUIElementRef field);

RkLoan *rk_insert_lend(const uint8_t *text, size_t len, bool *lent);

bool rk_insert_give_back(RkLoan *loan);

bool rk_insert_caret(AXUIElementRef field, double *x, double *y);
