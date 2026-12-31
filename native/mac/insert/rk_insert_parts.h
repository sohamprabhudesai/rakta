// The parts of rk_insert.m that need no permission, shared with the test fixture.
#pragma once
#import <AppKit/AppKit.h>

#include "rk_insert.h"

// Whether a focused field must be left alone. Reads only its role.
bool rk_field_is_secure(AXUIElementRef field);

RkInsertStep rk_field_write(AXUIElementRef field, NSString *text);

// Everything on a clipboard. complete is false if some of it could not be read.
NSArray<NSPasteboardItem *> *rk_clipboard_save(NSPasteboard *board, bool *complete);

// Puts text on the clipboard, marked so that clipboard managers skip it.
bool rk_clipboard_lend(NSPasteboard *board, NSString *text);

// Puts the saved items back, unless something newer than `lent` was copied.
bool rk_clipboard_restore(NSPasteboard *board, NSArray<NSPasteboardItem *> *saved, NSInteger lent);
