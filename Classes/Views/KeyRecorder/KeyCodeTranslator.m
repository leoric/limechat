// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "KeyCodeTranslator.h"
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>


@implementation KeyCodeTranslator
+ (id)sharedInstance
{
    static KeyCodeTranslator* instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [KeyCodeTranslator new];
    });
    return instance;
}

- (NSString *)translateKeyCode:(short)keyCode
{
    CGEventRef keyboardEvent = CGEventCreateKeyboardEvent(NULL, (CGKeyCode)keyCode, true);
    if (!keyboardEvent) return nil;

    CGEventSetFlags(keyboardEvent, 0);
    NSEvent* event = [NSEvent eventWithCGEvent:keyboardEvent];
    CFRelease(keyboardEvent);

    NSString* characters = event.charactersIgnoringModifiers;
    if (!characters.length) return nil;

    NSRange firstCharacter = [characters rangeOfComposedCharacterSequenceAtIndex:0];
    return [characters substringWithRange:firstCharacter];
}

@end
