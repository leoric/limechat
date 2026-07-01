// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>
#import "IRCMessage.h"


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
        NSString* raw = @"@time=2024-08-14T18:27:23.123Z;account=test\\sacct;flag;escaped=a\\:b\\\\c\\r\\n\\q;trail=x\\ :nick!user@example.test PRIVMSG #limechat :hello";
        IRCMessage* message = [[IRCMessage alloc] initWithLine:raw];

        Assert([message.command isEqualToString:@"PRIVMSG"], @"command");
        Assert([[message paramAt:0] isEqualToString:@"#limechat"], @"target");
        Assert([[message paramAt:1] isEqualToString:@"hello"], @"body");
        Assert([[message.tags objectForKey:@"account"] isEqualToString:@"test acct"], @"space escape");
        Assert([[message.tags objectForKey:@"flag"] isEqualToString:@""], @"valueless tag");
        Assert([[message.tags objectForKey:@"escaped"] isEqualToString:@"a;b\\c\r\nq"], @"tag escapes");
        Assert([[message.tags objectForKey:@"trail"] isEqualToString:@"x"], @"trailing backslash");
        Assert(message.timestamp == 1723660043, @"server time");

        NSLog(@"IRCMessage tests passed");
    }
    return 0;
}
