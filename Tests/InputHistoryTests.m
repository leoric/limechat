// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>
#import "InputHistory.h"


static void Assert(BOOL condition, NSString* message)
{
    if (!condition) {
        NSLog(@"FAIL: %@", message);
        exit(1);
    }
}

int main(void)
{
    @autoreleasepool {
        InputHistory* history = [InputHistory new];
        [history add:@"first"];
        [history add:@"second"];
        [history add:@"second"];

        Assert([[history up:@""] isEqualToString:@"second"], @"most recent entry");
        Assert([[history up:@"second"] isEqualToString:@"first"], @"previous entry");
        Assert([history up:@"first"] == nil, @"stop at oldest entry");
        Assert([[history down:@"first"] isEqualToString:@"second"], @"next entry");
        Assert([[history down:@"second"] isEqualToString:@""], @"empty draft after newest entry");

        InputHistory* bounded = [InputHistory new];
        for (NSUInteger i = 0; i < 55; ++i) {
            [bounded add:[NSString stringWithFormat:@"line-%lu", (unsigned long)i]];
        }
        NSString* value = [bounded up:@""];
        for (NSUInteger i = 0; i < 49; ++i) {
            value = [bounded up:value];
        }
        Assert([value isEqualToString:@"line-5"], @"history keeps the newest 50 entries");
        Assert([bounded up:value] == nil, @"discarded entries cannot be reached");

        NSLog(@"InputHistory tests passed");
    }
    return 0;
}
