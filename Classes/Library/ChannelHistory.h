// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Cocoa/Cocoa.h>


@class IRCClient;
@class IRCChannel;
@class LogLine;


@interface ChannelHistory : NSObject

+ (BOOL)clearAllHistory:(NSError**)error;

- (id)initWithClient:(IRCClient*)client channel:(IRCChannel*)channel;
- (NSArray*)loadLinesWithLimit:(NSUInteger)limit;
- (void)appendLine:(LogLine*)line limit:(NSUInteger)limit;
- (void)flush;

@end
