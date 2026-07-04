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

        IRCMessage* cap = [[IRCMessage alloc] initWithLine:
            @":irc.example CAP * LS * :server-time sasl=PLAIN,EXTERNAL"];
        Assert([cap.command isEqualToString:@"CAP"], @"CAP command");
        Assert([[cap paramAt:1] isEqualToString:@"LS"], @"CAP subcommand");
        Assert([[cap paramAt:2] isEqualToString:@"*"], @"CAP continuation");
        Assert([[cap paramAt:3] isEqualToString:@"server-time sasl=PLAIN,EXTERNAL"],
               @"CAP capability list");

        IRCMessage* numeric = [[IRCMessage alloc] initWithLine:
            @":irc.example 001 tester :Welcome to IRC"];
        Assert(numeric.numericReply == 1, @"numeric reply");
        Assert(numeric.sender.isServer, @"server prefix");
        Assert([[numeric sequence:1] isEqualToString:@"Welcome to IRC"], @"trailing parameter");

        IRCMessage* unixTime = [[IRCMessage alloc] initWithLine:
            @"@t=1723660043 :nick!user@example.test NOTICE tester :hello"];
        Assert(unixTime.timestamp == 1723660043, @"legacy Unix server time");

        IRCMessage* malformedTags = [[IRCMessage alloc] initWithLine:
            @"@=ignored;;valid=value PRIVMSG #limechat :body"];
        Assert(malformedTags.tags.count == 1, @"empty tag names ignored");
        Assert([[malformedTags.tags objectForKey:@"valid"] isEqualToString:@"value"],
               @"valid tag after malformed tags");

        NSLog(@"IRCMessage tests passed");
    }
    return 0;
}
