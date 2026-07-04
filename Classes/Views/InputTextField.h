// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Cocoa/Cocoa.h>
#import "TextField.h"


@interface InputTextField : TextField

@property (nonatomic, weak) id dropDelegate;

@end


@interface NSObject (InputTextFieldDropDelegate)
- (BOOL)inputTextField:(InputTextField*)sender canUploadImageFromPasteboard:(NSPasteboard*)pasteboard;
- (BOOL)inputTextField:(InputTextField*)sender uploadImageFromPasteboard:(NSPasteboard*)pasteboard;
@end
