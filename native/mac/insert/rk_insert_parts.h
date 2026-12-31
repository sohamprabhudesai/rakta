#pragma once
#import <AppKit/AppKit.h>

#include "rk_insert.h"

bool rk_field_is_secure(AXUIElementRef field);

RkInsertStep rk_field_write(AXUIElementRef field, NSString *text);

NSArray<NSPasteboardItem *> *rk_clipboard_save(NSPasteboard *board, bool *complete);

bool rk_clipboard_lend(NSPasteboard *board, NSString *text);

bool rk_clipboard_restore(NSPasteboard *board, NSArray<NSPasteboardItem *> *saved, NSInteger lent);
