#pragma once
#import <AppKit/AppKit.h>

#include "rk_insert.h"

NSString *rk_string_of(const uint8_t *text, size_t len);

RkLoan *rk_clipboard_lend(NSPasteboard *board, NSString *text, bool *lent);

AXUIElementRef rk_focused_when(pid_t front);
