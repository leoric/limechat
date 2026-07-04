// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>


@interface LogView : WKWebView

@property (nonatomic, weak) id keyDelegate;
@property (nonatomic, weak) id resizeDelegate;
@property (nonatomic) CGFloat textSizeMultiplier;

- (NSString*)contentString;
- (void)contentStringWithCompletion:(void (^)(NSString* content))completion;

- (void)clearSelection;
- (BOOL)hasSelection;
- (NSString*)selection;
- (void)updateSelection:(NSString*)selection;

- (void)setHostWindow:(NSWindow*)window;
- (BOOL)canMakeTextLarger;
- (BOOL)canMakeTextSmaller;
- (void)makeTextLarger:(id)sender;
- (void)makeTextSmaller:(id)sender;
- (void)scrollPageUp:(id)sender;
- (void)scrollPageDown:(id)sender;

@end


@interface NSObject (LogViewDelegate)
- (void)logViewKeyDown:(NSEvent*)e;
- (void)logViewWillResize;
- (void)logViewDidResize;
@end
