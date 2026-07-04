// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "LogScriptEventSink.h"
#import "GTMNSString+HTML.h"
#import "LogController.h"
#import "LogPolicy.h"


@implementation LogScriptEventSink

- (void)onDblClick:(id)e
{
    [_owner logViewOnDoubleClick:e];
}

- (void)setUrl:(NSString*)s
{
    [_policy setUrl:[s gtm_stringByUnescapingFromHTML]];
}

- (void)setAddr:(NSString*)s
{
    [_policy setAddr:[s gtm_stringByUnescapingFromHTML]];
}

- (void)setNick:(NSString*)s
{
    [_policy setNick:[s gtm_stringByUnescapingFromHTML]];
}

- (void)setChan:(NSString*)s
{
    [_policy setChan:[s gtm_stringByUnescapingFromHTML]];
}

- (void)print:(NSString*)s
{
    NSLog(@"%@", s);
}

- (void)userContentController:(WKUserContentController*)userContentController didReceiveScriptMessage:(WKScriptMessage*)message
{
    NSDictionary* body = [message.body isKindOfClass:[NSDictionary class]] ? message.body : nil;
    NSString* action = [body objectForKey:@"action"];
    id value = [body objectForKey:@"value"];
    NSString* string = [value isKindOfClass:[NSString class]] ? value : @"";

    if ([action isEqualToString:@"doubleClick"]) {
        [self onDblClick:string];
    }
    else if ([action isEqualToString:@"url"]) {
        [self setUrl:string];
    }
    else if ([action isEqualToString:@"address"]) {
        [self setAddr:string];
    }
    else if ([action isEqualToString:@"nick"]) {
        [self setNick:string];
    }
    else if ([action isEqualToString:@"channel"]) {
        [self setChan:string];
    }
    else if ([action isEqualToString:@"print"]) {
        [self print:string];
    }
    else {
        [_owner logViewScriptMessage:body];
    }
}

@end
