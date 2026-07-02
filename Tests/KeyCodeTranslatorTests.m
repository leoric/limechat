// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Cocoa/Cocoa.h>
#import "KeyCodeTranslator.h"


int main(void)
{
    @autoreleasepool {
        NSString* character = [[KeyCodeTranslator sharedInstance] translateKeyCode:0];
        if (!character.length) {
            NSLog(@"FAIL: key code translation returned no character");
            return 1;
        }
        NSLog(@"Key code translator tests passed (%@)", character);
    }
    return 0;
}
