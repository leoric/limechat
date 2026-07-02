// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "InputTextField.h"


@implementation InputTextField

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
    [[self backgroundColor] set];
    NSFrameRectWithWidth([self bounds], 3);
}

- (void)awakeFromNib
{
    [super awakeFromNib];
    [self registerForDraggedTypes:@[
        NSPasteboardTypeString,
        NSPasteboardTypePNG,
        NSPasteboardTypeTIFF,
        NSPasteboardTypeFileURL
    ]];

    if (@available(macOS 15.2, *)) {
        self.allowsWritingTools = NO;
    }
}

- (NSString*)draggedString:(id <NSDraggingInfo>)sender
{
    return [[sender draggingPasteboard] stringForType:NSPasteboardTypeString];
}

- (BOOL)hasUploadableImage:(id <NSDraggingInfo>)sender
{
    if ([_dropDelegate respondsToSelector:@selector(inputTextField:canUploadImageFromPasteboard:)]) {
        return [_dropDelegate inputTextField:self
                canUploadImageFromPasteboard:[sender draggingPasteboard]];
    }
    return NO;
}

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender
{
    return [self draggingUpdated:sender];
}

- (NSDragOperation)draggingUpdated:(id <NSDraggingInfo>)sender
{
    if ([self hasUploadableImage:sender] || [self draggedString:sender].length) {
        return NSDragOperationCopy;
    }
    return NSDragOperationNone;
}

- (void)draggingEnded:(id <NSDraggingInfo>)sender
{
}

- (void)draggingExited:(id <NSDraggingInfo>)sender
{
}

- (BOOL)prepareForDragOperation:(id <NSDraggingInfo>)sender
{
    return [self hasUploadableImage:sender] || [self draggedString:sender].length > 0;
}

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender
{
    if ([self hasUploadableImage:sender] &&
        [_dropDelegate respondsToSelector:@selector(inputTextField:uploadImageFromPasteboard:)]) {
        return [_dropDelegate inputTextField:self
                  uploadImageFromPasteboard:[sender draggingPasteboard]];
    }

    NSString* s = [self draggedString:sender];
    if (s.length) {
        [self setStringValue:[[self stringValue] stringByAppendingString:s]];
        return YES;
    }
    return NO;
}

- (void)concludeDragOperation:(id <NSDraggingInfo>)sender
{
}

@end
