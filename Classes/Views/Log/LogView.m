// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "LogView.h"


@implementation LogView
{
    NSString* _selection;
    NSString* _contentString;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
    WKWebViewConfiguration* configuration = [WKWebViewConfiguration new];
    self = [super initWithFrame:frameRect configuration:configuration];
    if (self) {
        _textSizeMultiplier = 1.0;
        self.allowsMagnification = NO;
    }
    return self;
}

- (void)keyDown:(NSEvent *)e
{
    if (_keyDelegate) {
        NSUInteger m = [e modifierFlags];
        BOOL ctrl = (m & NSEventModifierFlagControl) != 0;
        BOOL alt = (m & NSEventModifierFlagOption) != 0;
        BOOL cmd = (m & NSEventModifierFlagCommand) != 0;

        if (!(ctrl || alt || cmd)) {
            if ([_keyDelegate respondsToSelector:@selector(logViewKeyDown:)]) {
                [_keyDelegate logViewKeyDown:e];
            }
            return;
        }
    }

    [super keyDown:e];
}

- (void)setFrame:(NSRect)rect
{
    if (_resizeDelegate && [_resizeDelegate respondsToSelector:@selector(logViewWillResize)]) {
        [_resizeDelegate logViewWillResize];
    }

    [super setFrame:rect];

    if (_resizeDelegate && [_resizeDelegate respondsToSelector:@selector(logViewDidResize)]) {
        [_resizeDelegate logViewDidResize];
    }
}

- (BOOL)maintainsInactiveSelection
{
    return YES;
}

- (NSString*)contentString
{
    return _contentString ?: @"";
}

- (void)contentStringWithCompletion:(void (^)(NSString* content))completion
{
    [self evaluateJavaScript:@"document.documentElement.outerHTML"
           completionHandler:^(id result, NSError* error) {
        NSString* content = [result isKindOfClass:[NSString class]] ? result : @"";
        self->_contentString = content;
        if (completion) completion(content);
    }];
}

- (void)clearSelection
{
    _selection = nil;
    [self evaluateJavaScript:@"window.getSelection().removeAllRanges()" completionHandler:nil];
}

- (BOOL)hasSelection
{
    return [self selection].length > 0;
}

- (NSString*)selection
{
    return _selection;
}

- (void)updateSelection:(NSString*)selection
{
    _selection = selection.length ? [selection copy] : nil;
}

- (void)setHostWindow:(NSWindow*)window
{
    // WebView needed this hint. WKWebView obtains its window from the view hierarchy.
}

- (void)setTextSizeMultiplier:(CGFloat)value
{
    _textSizeMultiplier = MIN(MAX(value, 0.5), 3.0);
    self.pageZoom = _textSizeMultiplier;
}

- (BOOL)canMakeTextLarger
{
    return _textSizeMultiplier < 3.0;
}

- (BOOL)canMakeTextSmaller
{
    return _textSizeMultiplier > 0.5;
}

- (void)makeTextLarger:(id)sender
{
    self.textSizeMultiplier += 0.1;
}

- (void)makeTextSmaller:(id)sender
{
    self.textSizeMultiplier -= 0.1;
}

- (void)scrollPageUp:(id)sender
{
    [self evaluateJavaScript:@"window.scrollBy(0, -window.innerHeight)" completionHandler:nil];
}

- (void)scrollPageDown:(id)sender
{
    [self evaluateJavaScript:@"window.scrollBy(0, window.innerHeight)" completionHandler:nil];
}

@end
