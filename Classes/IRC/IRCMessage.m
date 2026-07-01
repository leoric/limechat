// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "IRCMessage.h"
#import "NSDateHelper.h"
#import "NSStringHelper.h"


static NSString* IRCv3UnescapeTagValue(NSString* value)
{
    NSMutableString* result = [NSMutableString string];
    NSUInteger length = value.length;

    for (NSUInteger i = 0; i < length; ++i) {
        unichar c = [value characterAtIndex:i];
        if (c != '\\') {
            [result appendFormat:@"%C", c];
            continue;
        }
        if (i + 1 >= length) continue;

        unichar escaped = [value characterAtIndex:++i];
        switch (escaped) {
            case ':': [result appendString:@";"]; break;
            case 's': [result appendString:@" "]; break;
            case '\\': [result appendString:@"\\"]; break;
            case 'r': [result appendString:@"\r"]; break;
            case 'n': [result appendString:@"\n"]; break;
            default: [result appendFormat:@"%C", escaped]; break;
        }
    }

    return result;
}


@implementation IRCMessage

- (id)init
{
    self = [super init];
    if (self) {
        [self parseLine:@""];
    }
    return self;
}

- (id)initWithLine:(NSString*)line
{
    self = [super init];
    if (self) {
        [self parseLine:line];
    }
    return self;
}

- (void)parseLine:(NSString*)line
{
    _sender = [IRCPrefix new];
    _command = @"";
    _timestamp = 0;
    _tags = [NSMutableDictionary new];
    _params = [NSMutableArray new];

    NSMutableString* s = [line mutableCopy];

    if ([s hasPrefix:@"@"]) {
        NSString* tagSection = [[s getToken] substringFromIndex:1];
        for (NSString* tag in [tagSection componentsSeparatedByString:@";"]) {
            NSRange separator = [tag rangeOfString:@"="];
            NSString* key = nil;
            NSString* value = @"";
            if (separator.location == NSNotFound) {
                key = tag;
            }
            else {
                key = [tag substringToIndex:separator.location];
                value = IRCv3UnescapeTagValue([tag substringFromIndex:NSMaxRange(separator)]);
            }

            if (key.length) {
                [_tags setObject:value forKey:key];
            }
        }
    }

    // ZNC historically used both t and time, with Unix and ISO-8601 values.
    NSString* serverTime = [_tags objectForKey:@"time"] ?: [_tags objectForKey:@"t"];
    if (serverTime.length) {
        if ([serverTime contains:@"-"]) {
            _timestamp = [NSDate timeIntervalFromISO8601String:serverTime];
        }
        else {
            _timestamp = [serverTime longLongValue];
        }
    }

    if (_timestamp == 0) {
        time(&_timestamp);
    }

    if ([s hasPrefix:@":"]) {
        NSString* t = [s getToken];
        t = [t substringFromIndex:1];
        _sender.raw = t;

        int i = [t findCharacter:'!'];
        if (i < 0) {
            _sender.nick = t;
            _sender.isServer = YES;
        }
        else {
            _sender.nick = [t substringToIndex:i];
            t = [t substringFromIndex:i+1];

            i = [t findCharacter:'@'];
            if (i >= 0) {
                _sender.user = [t substringToIndex:i];
                _sender.address = [t substringFromIndex:i+1];
            }
        }
    }

    _command = [[s getToken] uppercaseString];
    _numericReply = [_command intValue];

    while (s.length) {
        if ([s hasPrefix:@":"]) {
            [_params addObject:[s substringFromIndex:1]];
            break;
        }
        else {
            [_params addObject:[s getToken]];
        }
    }
}

- (NSString*)paramAt:(int)index
{
    if (index < _params.count) {
        return [_params objectAtIndex:index];
    }
    else {
        return @"";
    }
}

- (NSString*)sequence
{
    return [self sequence:0];
}

- (NSString*)sequence:(int)index
{
    NSMutableString* s = [NSMutableString string];

    int count = _params.count;
    for (int i=index; i<count; i++) {
        NSString* e = [_params objectAtIndex:i];
        if (i != index) [s appendString:@" "];
        [s appendString:e];
    }

    return s;
}

- (NSString*)description
{
    NSMutableString* ms = [NSMutableString string];
    [ms appendString:@"<IRCMessage "];
    [ms appendString:_command];
    for (NSString* s in _params) {
        [ms appendString:@" "];
        [ms appendString:s];
    }
    [ms appendString:@">"];
    return ms;
}

@end
