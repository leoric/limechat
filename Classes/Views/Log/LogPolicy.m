// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "LogPolicy.h"
#import "MenuController.h"


@implementation LogPolicy

- (id)init
{
    self = [super init];
    if (self) {
    }
    return self;
}

- (NSMenu*)logView:(LogView*)view menuForContext:(NSDictionary*)context
{
    NSString* type = [context objectForKey:@"type"];
    NSString* value = [context objectForKey:@"value"];

    if ([type isEqualToString:@"url"]) {
        _url = value;
        _menuController.pointedUrl = _url;
        _url = nil;

        NSMenu* menu = [NSMenu new];
        for (NSMenuItem* item in [_urlMenu itemArray]) {
            [menu addItem:[item copy]];
        }
        return menu;
    }
    else if ([type isEqualToString:@"address"]) {
        _addr = value;
        _menuController.pointedAddress = _addr;
        _addr = nil;

        NSMenu* menu = [NSMenu new];
        for (NSMenuItem* item in [_addrMenu itemArray]) {
            [menu addItem:[item copy]];
        }
        return menu;
    }
    else if ([type isEqualToString:@"nick"]) {
        _nick = value;
        NSMenu* menu = [NSMenu new];
        NSMenuItem* nickItem = [[NSMenuItem alloc] initWithTitle:_nick action:nil keyEquivalent:@""];
        [menu addItem:nickItem];
        [menu addItem:[NSMenuItem separatorItem]];

        _menuController.pointedNick = _nick;
        _nick = nil;

        for (NSMenuItem* originalItem in [_memberMenu itemArray]) {
            NSMenuItem* item = [originalItem copy];
            [self modifyMemberMenuItem:item];
            [menu addItem:item];
        }
        return menu;
    }
    else if ([type isEqualToString:@"channel"]) {
        _chan = value;
        _menuController.pointedChannelName = _chan;
        _chan = nil;

        NSMenu* menu = [NSMenu new];
        for (NSMenuItem* item in [_chanMenu itemArray]) {
            [menu addItem:[item copy]];
        }
        return menu;
    }
    else if (_menu){
        NSMenu* menu = [NSMenu new];
        for (NSMenuItem* item in [_menu itemArray]) {
            [menu addItem:[item copy]];
        }
        return menu;
    }
    else {
        return nil;
    }
}

- (void)modifyMemberMenu:(NSMenu*)submenu
{
    for (NSMenuItem* item in [submenu itemArray]) {
        [self modifyMemberMenuItem:item];
    }
}

- (void)modifyMemberMenuItem:(NSMenuItem*)item
{
    item.tag += 500;
    if ([item hasSubmenu]) [self modifyMemberMenu:item.submenu];
}

@end
