// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>

@class NSEvent;


@interface HotKeyManager : NSObject

- (BOOL)enabled;
- (BOOL)matchesSystemEvent:(NSEvent*)event;
- (BOOL)registerHotKeyCode:(int)keyCode withModifier:(NSUInteger)modifier;
- (void)unregisterHotKey;

@end
