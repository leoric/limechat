// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "LogController.h"
#import "Preferences.h"
#import "LogRenderer.h"
#import "IRCWorld.h"
#import "IRCClient.h"
#import "IRCChannel.h"
#import "NSStringHelper.h"
#import "NSLocaleHelper.h"
#import "ImageURLParser.h"
#import "ImageDownloadManager.h"
#import "LCFSystemInfo.h"
#import "URLOpener.h"


#define BOTTOM_EPSILON          20
#define INLINE_IMAGE_MAX_SIZE   (5 * 1024 * 1024)


@interface LogController () <WKNavigationDelegate>
@end

@implementation LogController
{
    LogPolicy* _policy;
    LogScriptEventSink* _sink;
    MarkedScroller* _scroller;

    BOOL _becameVisible;
    BOOL _bottom;
    BOOL _movingToBottom;
    NSMutableArray* _lines;
    int _lineNumber;
    int _count;
    BOOL _needsLimitNumberOfLines;
    BOOL _loaded;
    NSMutableArray* _highlightedLineNumbers;
    int _loadingImages;
    NSString* _prevNickInfo;
    NSString* _html;
    BOOL _scrollBottom;
    int _scrollTop;
    BOOL _viewingBottom;
    NSArray* _markedScrollerPositions;
}

- (id)init
{
    self = [super init];
    if (self) {
        _bottom = YES;
        _maxLines = 300;
        _lines = [NSMutableArray new];
        _highlightedLineNumbers = [NSMutableArray new];
        _markedScrollerPositions = @[];
        _viewingBottom = YES;
    }
    return self;
}

- (void)dealloc
{
    if (_view) {
        _view.navigationDelegate = nil;
        [_view.configuration.userContentController removeScriptMessageHandlerForName:@"limechat"];
        [_view.configuration.userContentController removeScriptMessageHandlerForName:@"limechatState"];
        _view.keyDelegate = nil;
        _view.resizeDelegate = nil;
    }
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - Properties

- (void)setMaxLines:(int)value
{
    if (_maxLines == value) return;
    _maxLines = value;

    if (!_loaded) return;

    if (_maxLines > 0 && _count > _maxLines) {
        [self savePosition];
        [self setNeedsLimitNumberOfLines];
        [self restorePosition];
    }
}

#pragma mark - Utilities

- (void)setUp
{
    _loaded = NO;

    _policy = [LogPolicy new];
    _policy.menuController = [_world menuController];
    _policy.menu = _menu;
    _policy.urlMenu = _urlMenu;
    _policy.addrMenu = _addrMenu;
    _policy.chanMenu = _chanMenu;
    _policy.memberMenu = _memberMenu;

    _sink = [LogScriptEventSink new];
    _sink.owner = self;
    _sink.policy = _policy;

    [_view removeFromSuperview];
    _view = [[LogView alloc] initWithFrame:NSZeroRect];
    if (@available(macOS 12.0, *)) {
        _view.underPageBackgroundColor = _initialBackgroundColor;
    }
    WKUserContentController* scripts = _view.configuration.userContentController;
    [scripts addScriptMessageHandler:_sink name:@"limechat"];
    [scripts addScriptMessageHandler:_sink name:@"limechatState"];
    _view.navigationDelegate = self;
    _view.keyDelegate = self;
    _view.resizeDelegate = self;
    _view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [_view loadHTMLString:[self initialDocument] baseURL:_theme.log.baseUrl];
}

- (void)notifyDidBecomeVisible
{
    if (!_becameVisible) {
        _becameVisible = YES;
        [self moveToBottom];
    }
}

- (void)moveToTop
{
    if (!_loaded) return;
    [_view evaluateJavaScript:@"document.documentElement.scrollTop=0" completionHandler:nil];
}

- (void)moveToBottom
{
    _movingToBottom = NO;

    if (!_loaded) return;
    [_view evaluateJavaScript:@"window.scrollTo(0,document.documentElement.scrollHeight)" completionHandler:nil];
    _viewingBottom = YES;
}

- (BOOL)viewingBottom
{
    if (!_loaded) {
        return YES;
    }
    if (_movingToBottom) {
        return YES;
    }

    return _viewingBottom;
}

- (void)savePosition
{
    if (_loadingImages == 0) {
        _bottom = [self viewingBottom];
    }
}

- (void)restorePosition
{
    /*
     if (bottom) {
     [self moveToBottom];
     }
     */
}

- (void)restorePositionWithDelay
{
    /*
     if (bottom) {
     if (!movingToBottom) {
     movingToBottom = YES;
     [self performSelector:@selector(moveToBottom) withObject:nil afterDelay:0];
     }
     }
     */
}

- (void)mark
{
    if (!_loaded) return;

    [self savePosition];
    [self unmark];

    [_view evaluateJavaScript:
        @"(function(){var e=document.createElement('hr');e.id='mark';document.body.appendChild(e);})()"
           completionHandler:nil];
    ++_count;

    [self restorePosition];
}

- (void)unmark
{
    if (!_loaded) return;

    [_view evaluateJavaScript:
        @"(function(){var e=document.getElementById('mark');if(!e)return false;e.remove();return true;})()"
           completionHandler:^(id result, NSError* error) {
        if ([result boolValue] && self->_count > 0) --self->_count;
    }];
}

- (void)goToMark
{
    if (!_loaded) return;

    [_view evaluateJavaScript:
        @"(function(){var e=document.getElementById('mark');if(e)window.scrollTo(0,e.offsetTop-20);})()"
           completionHandler:nil];
}

- (void)reloadTheme
{
    if (!_loaded) return;

    _loaded = NO;
    [_view evaluateJavaScript:
        @"({html:document.body.innerHTML,top:document.documentElement.scrollTop,"
         "bottom:(window.innerHeight+window.scrollY>=document.documentElement.scrollHeight-20)})"
           completionHandler:^(id result, NSError* error) {
        NSDictionary* state = [result isKindOfClass:[NSDictionary class]] ? result : nil;
        self->_html = [[state objectForKey:@"html"] copy];
        self->_scrollBottom = [[state objectForKey:@"bottom"] boolValue];
        self->_scrollTop = [[state objectForKey:@"top"] intValue];
        [self->_view loadHTMLString:[self initialDocument] baseURL:self->_theme.log.baseUrl];
        self->_scroller.needsDisplay = YES;
    }];
}

- (void)clear
{
    if (!_loaded) return;

    _html = nil;
    _loaded = NO;

    [_view loadHTMLString:[self initialDocument] baseURL:_theme.log.baseUrl];
    _scroller.needsDisplay = YES;
}

- (void)changeTextSize:(BOOL)bigger
{
    [self savePosition];

    if (bigger) {
        [_view makeTextLarger:nil];
    }
    else {
        [_view makeTextSmaller:nil];
    }

    [self restorePosition];
}

- (NSString*)javaScriptLiteral:(id)value
{
    id object = value ?: [NSNull null];
    NSData* data = [NSJSONSerialization dataWithJSONObject:@[object] options:0 error:NULL];
    NSString* array = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (array.length < 2) return @"null";
    return [array substringWithRange:NSMakeRange(1, array.length - 2)];
}

- (void)expandImage:(NSString*)url lineNumber:(int)aLineNumber imageIndex:(int)imageIndex contentLength:(long long)contentLength contentType:(NSString*)contentType
{
    if (!_loaded) return;
    
    if (![ImageURLParser isImageContent:contentType]) {
        LOG(@"Ignore non-image image URL: %@ (%@)", url, contentType);
        return;
    }

    if (contentLength > INLINE_IMAGE_MAX_SIZE) {
        LOG(@"Ignore too big image: %@ (%qi bytes)", url, contentLength);
        return;
    }

    NSString* lineIdStr = [NSString stringWithFormat:@"line%d", aLineNumber];
    NSString* script = [NSString stringWithFormat:
        @"(function(){"
         "var line=document.getElementById(%@);if(!line)return;"
         "var message=line.querySelector('.message');if(!message)return;"
         "var nodes=Array.from(message.children);"
         "var before=null;"
         "nodes.forEach(function(n){"
         " if(n.tagName==='BR')before=n;"
         " else if(n.tagName==='A'&&n.hasAttribute('imageindex')&&parseInt(n.getAttribute('imageindex'))<%d)before=n;"
         "});"
         "if(!before){before=document.createElement('br');message.appendChild(before);}"
         "var a=document.createElement('a');a.href=%@;a.setAttribute('imageindex','%d');"
         "var img=document.createElement('img');img.src=%@;img.className='inlineimage';a.appendChild(img);"
         "before.insertAdjacentElement('afterend',a);"
         "})()",
         [self javaScriptLiteral:lineIdStr], imageIndex,
         [self javaScriptLiteral:url], imageIndex, [self javaScriptLiteral:url]];
    [_view evaluateJavaScript:script completionHandler:nil];
}

- (void)limitNumberOfLines
{
    _needsLimitNumberOfLines = NO;

    int n = _count - _maxLines;
    if (!_loaded || n <= 0 || _count <= 0) return;

    NSString* script = [NSString stringWithFormat:
        @"(function(n){"
         "var body=document.body,nodes=Array.from(body.children),atBottom=window.limechatAtBottom;"
         "var top=document.documentElement.scrollTop,delta=0;"
         "if(!atBottom&&nodes.length>n&&nodes[0]&&nodes[n])delta=nodes[n].offsetTop-nodes[0].offsetTop;"
         "for(var i=Math.min(n,nodes.length)-1;i>=0;i--)nodes[i].remove();"
         "if(!atBottom&&delta>0)document.documentElement.scrollTop=top-delta;"
         "})(%d)", n];
    [_view evaluateJavaScript:script completionHandler:nil];

    int firstRemainingLine = _lineNumber - (_count - n);
    while (_highlightedLineNumbers.count &&
           [[_highlightedLineNumbers objectAtIndex:0] intValue] < firstRemainingLine) {
        [_highlightedLineNumbers removeObjectAtIndex:0];
    }

    _count -= n;
    if (_count < 0) _count = 0;

    _scroller.needsDisplay = YES;
    [self updateMarkedScrollerPositions];
}

- (void)setNeedsLimitNumberOfLines
{
    if (_needsLimitNumberOfLines) return;

    _needsLimitNumberOfLines = YES;
    [self performSelector:@selector(limitNumberOfLines) withObject:nil afterDelay:0];
}

- (BOOL)print:(LogLine*)line
{
    BOOL key = NO;
    NSArray* urlRanges = nil;

    if (![LCFSystemInfo isMarvericksOrLater]) {
        line.body = [line.body lcf_stringByRemovingCrashingSequences];
    }

    NSString* body = [LogRenderer renderBody:line.body
                                    keywords:line.keywords
                                excludeWords:line.excludeWords
                          highlightWholeLine:[Preferences keywordWholeLine]
                              exactWordMatch:[Preferences keywordMatchingMethod] == KEYWORD_MATCH_EXACT
                                 highlighted:&key
                                   URLRanges:&urlRanges];

    if (!_loaded) {
        [_lines addObject:line];
        return key;
    }

    NSMutableString* s = [NSMutableString string];
    if (line.time) [s appendFormat:@"<span class=\"time\">%@</span>", logEscape(line.time)];
    if (line.place) [s appendFormat:@"<span class=\"place\">%@</span>", logEscape(line.place)];
    if (line.nick) {
        [s appendFormat:@"<span class=\"sender\" _type=\"%@\"", [LogLine memberTypeString:line.memberType]];
        if (!_console) [s appendString:@" oncontextmenu=\"on_nick()\""];
        [s appendFormat:@" identified=\"%@\"", line.identified ? @"true" : @"false"];
        if (line.memberType == MEMBER_TYPE_NORMAL) [s appendFormat:@" colornumber=\"%d\"", line.nickColorNumber];
        if (line.nickInfo) [s appendFormat:@" first=\"%@\"", [line.nickInfo isEqualToString:_prevNickInfo] ? @"false" : @"true"];
        [s appendFormat:@">%@</span>", logEscape(line.nick)];
    }

    LogLineType type = line.lineType;
    NSString* lineTypeString = [LogLine lineTypeString:type];
    BOOL isText = type == LINE_TYPE_PRIVMSG || type == LINE_TYPE_NOTICE || type == LINE_TYPE_ACTION;

    [s appendFormat:@"<span class=\"message\" _type=\"%@\">%@", lineTypeString, body];
    if (isText && !_console && urlRanges.count && [Preferences showInlineImages]) {
        //
        // expand image URLs
        //
        BOOL showInlineImage = NO;
        int imageIndex = 0;

        for (NSValue* rangeValue in urlRanges) {
            NSString* url = [line.body substringWithRange:[rangeValue rangeValue]];

            BOOL isFileURL = NO;
            BOOL checkingSize = NO;

            if ([ImageURLParser isImageFileURL:url]) {
                isFileURL = YES;
                if (![url hasPrefix:@"http://gyazo.com/"]) {
                    checkingSize = YES;
                    [[ImageDownloadManager instance] checkImageSize:url client:_client channel:_channel lineNumber:_lineNumber imageIndex:imageIndex];
                }
            }

            if (!checkingSize) {
                NSString* imageUrl = nil;
                if (isFileURL) {
                    imageUrl = url;
                }
                else {
                    imageUrl = [ImageURLParser serviceImageURLForURL:url];
                }

                if (imageUrl) {
                    if (!showInlineImage) {
                        [s appendString:@"<br/>"];
                    }
                    showInlineImage = YES;
                    [s appendFormat:@"<a href=\"%@\" imageindex=\"%d\"><img src=\"%@\" class=\"inlineimage\"/></a>", url, imageIndex, imageUrl];
                }
            }
            ++imageIndex;
        }
    }
    [s appendString:@"</span>"];

    NSString* klass = isText ? @"line text" : @"line event";

    NSMutableDictionary* attrs = [NSMutableDictionary dictionary];
    [attrs setObject:(_lineNumber % 2 == 0 ? @"even" : @"odd") forKey:@"alternate"];
    [attrs setObject:klass forKey:@"class"];
    [attrs setObject:[LogLine lineTypeString:type] forKey:@"_type"];
    [attrs setObject:(key ? @"true" : @"false") forKey:@"highlight"];
    if (line.nickInfo) {
        [attrs setObject:line.nickInfo forKey:@"nick"];
    }
    if (_console && line.clickInfo) {
        [attrs setObject:line.clickInfo forKey:@"clickinfo"];
        [attrs setObject:@"on_dblclick()" forKey:@"ondblclick"];
    }

    [self writeLine:s attributes:attrs];

    //
    // remember nick info
    //
    _prevNickInfo = line.nickInfo;

    return key;
}

- (void)writeLine:(NSString*)aHtml attributes:(NSDictionary*)attrs
{
    [self savePosition];

    int currentLineNumber = _lineNumber;
    ++_lineNumber;
    ++_count;

    NSMutableDictionary* attributes = [attrs mutableCopy];
    [attributes setObject:[NSString stringWithFormat:@"line%d", currentLineNumber] forKey:@"id"];
    NSString* script = [NSString stringWithFormat:
        @"(function(html,attrs){"
         "var atBottom=window.limechatAtBottom;"
         "var div=document.createElement('div');div.innerHTML=html;"
         "Object.keys(attrs).forEach(function(k){div.setAttribute(k,attrs[k]);});"
         "document.body.appendChild(div);"
         "if(atBottom)window.scrollTo(0,document.documentElement.scrollHeight);"
         "})(%@,%@)",
         [self javaScriptLiteral:aHtml], [self javaScriptLiteral:attributes]];
    [_view evaluateJavaScript:script completionHandler:nil];

    if (_maxLines > 0 && _count > _maxLines) {
        [self setNeedsLimitNumberOfLines];
    }

    if ([[attrs objectForKey:@"highlight"] isEqualToString:@"true"]) {
        [_highlightedLineNumbers addObject:@(currentLineNumber)];
    }

    if (_scroller) {
        [_scroller updateScroller];
        _scroller.needsDisplay = YES;
    }
    [self updateMarkedScrollerPositions];

    [self restorePositionWithDelay];
}

- (NSString*)initialDocument
{
    NSString* bodyClass = _console ? @"console" : @"normal";
    NSMutableString* bodyAttrs = [NSMutableString string];
    if (_channel) {
        [bodyAttrs appendFormat:@"_type=\"%@\"", [_channel channelTypeString]];
        if ([_channel isChannel]) {
            [bodyAttrs appendFormat:@" channelname=\"%@\"", tagEscape([_channel name])];
        }
    }
    else if (_console) {
        [bodyAttrs appendString:@"_type=\"console\""];
    }
    else {
        [bodyAttrs appendString:@"_type=\"server\""];
    }

    NSString* style = [[_theme log] content];

    NSString* overrideStyle = nil;

    if ([Preferences themeOverrideLogFont]) {
        NSString* name = [Preferences themeLogFontName];
        double size = [Preferences themeLogFontSize] * (72.0 / 96.0);

        NSMutableString* s = [NSMutableString string];
        [s appendString:@"html, body, body[type], body.normal, body.console {"];
        [s appendFormat:@"font-family:'%@';", name];
        [s appendFormat:@"font-size:%fpt;", size];
        [s appendString:@"}"];

        overrideStyle = s;
    }

    NSMutableString* s = [NSMutableString string];

    [s appendString:@"<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Strict//EN\" \"http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd\">"];
    [s appendFormat:@"<html class=\"%@\" %@>", bodyClass, bodyAttrs];
    [s appendString:
     @"<head>"
     @"<meta http-equiv=\"Content-Type\" content=\"text/html; charset=utf-8\">"
     @"<meta http-equiv=\"Content-Script-Type\" content=\"text/javascript\">"
     @"<meta http-equiv=\"Content-Style-Type\" content=\"text/css\">"
     ];
    [s appendFormat:@"<style>%@</style>", [self _stringByReplacingTypeAttributeSelectorsInCSSString:[self defaultCSS]]];
    if (style) [s appendFormat:@"<style><!-- %@ --></style>", [self _stringByReplacingTypeAttributeSelectorsInCSSString:style]];
    if (overrideStyle) [s appendFormat:@"<style><!-- %@ --></style>", overrideStyle];
    [s appendString:@"</head>"];
    [s appendFormat:@"<body class=\"%@\" %@></body>", bodyClass, bodyAttrs];
    [s appendString:@"</html>"];

    return s;
}

- (NSString*)defaultCSS
{
    NSString* fontFamily = @"Courier";
    int fontSize = 9;

    if ([NSLocale prefersJapaneseLanguage]) {
        fontFamily = @"Osaka-Mono";
        fontSize = 10;
    }

    NSMutableString* s = [NSMutableString string];

    [s appendString:@"html {"];
    [s appendFormat:@"font-family:'%@';", fontFamily];
    [s appendFormat:@"font-size:%dpt;", fontSize];

    [s appendString:
     @"background-color:white;"
     @"color:black;"
     @"word-wrap:break-word;"
     @"margin:0;"
     @"padding:3px 4px 10px 4px;"
     @"}"

     @"body {margin:0;padding:0}"
     @"img {border:1px solid #aaa;vertical-align:top;}"
     @"object {vertical-align:top;}"
     @"hr {margin:0.5em 2em;}"
     @".line {margin:0 -4px; padding:0 4px 1px 4px; clear:both;}"
     @".line[alternate=even] {}"
     @".line[alternate=odd] {}"
     @".line[type=action] .sender:before {"
     @"content: '• ';"
     @"white-space: nowrap;"
     @"}"

     @".inlineimage {"
     @"margin: 10px 0 15px 40px;"
     @"max-width: 200px;"
     @"max-height: 150px;"
     @"-webkit-box-shadow: 2px 2px 2px #888;"
     @"}"

     @".avatar {"
     @"display: inline;"
     @"max-width: 24px;"
     @"max-height: 24px;"
     @"margin-right: 3px;"
     @"vertical-align: middle;"
     @"}"

     @".url { word-break: break-all; }"
     @".address { text-decoration: underline; word-break: break-all; }"
     @".highlight { color: #f0f; font-weight: bold; }"
     @".time { color: #048; }"
     @".place { color: #008; }"

     @".sender { white-space: pre; }"
     @".sender[type=myself] { color: #66a; }"
     @".sender[type=normal] { color: #008; }"

     @".message[type=system] { color: #080; }"
     @".message[type=error] { color: #f00; font-weight: bold; }"
     @".message[type=reply] { color: #088; }"
     @".message[type=error_reply] { color: #f00; }"
     @".message[type=dcc_send_send] { color: #088; }"
     @".message[type=dcc_send_receive] { color: #00c; }"
     @".message[type=privmsg] {}"
     @".message[type=notice] { color: #888; }"
     @".message[type=action] {}"
     @".message[type=join] { color: #080; }"
     @".message[type=part] { color: #080; }"
     @".message[type=kick] { color: #080; }"
     @".message[type=quit] { color: #080; }"
     @".message[type=kill] { color: #080; }"
     @".message[type=nick] { color: #080; }"
     @".message[type=mode] { color: #080; }"
     @".message[type=topic] { color: #080; }"
     @".message[type=invite] { color: #080; }"
     @".message[type=wallops] { color: #080; }"
     @".message[type=debug_send] { color: #aaa; }"
     @".message[type=debug_receive] { color: #444; }"

     @".effect[color-number='0'] { color: #fff; }"
     @".effect[color-number='1'] { color: #000; }"
     @".effect[color-number='2'] { color: #008; }"
     @".effect[color-number='3'] { color: #080; }"
     @".effect[color-number='4'] { color: #f00; }"
     @".effect[color-number='5'] { color: #800; }"
     @".effect[color-number='6'] { color: #808; }"
     @".effect[color-number='7'] { color: #f80; }"
     @".effect[color-number='8'] { color: #ff0; }"
     @".effect[color-number='9'] { color: #0f0; }"
     @".effect[color-number='10'] { color: #088; }"
     @".effect[color-number='11'] { color: #0ff; }"
     @".effect[color-number='12'] { color: #00f; }"
     @".effect[color-number='13'] { color: #f0f; }"
     @".effect[color-number='14'] { color: #888; }"
     @".effect[color-number='15'] { color: #ccc; }"
     @".effect[bgcolor-number='0'] { background-color: #fff; }"
     @".effect[bgcolor-number='1'] { background-color: #000; }"
     @".effect[bgcolor-number='2'] { background-color: #008; }"
     @".effect[bgcolor-number='3'] { background-color: #080; }"
     @".effect[bgcolor-number='4'] { background-color: #f00; }"
     @".effect[bgcolor-number='5'] { background-color: #800; }"
     @".effect[bgcolor-number='6'] { background-color: #808; }"
     @".effect[bgcolor-number='7'] { background-color: #f80; }"
     @".effect[bgcolor-number='8'] { background-color: #ff0; }"
     @".effect[bgcolor-number='9'] { background-color: #0f0; }"
     @".effect[bgcolor-number='10'] { background-color: #088; }"
     @".effect[bgcolor-number='11'] { background-color: #0ff; }"
     @".effect[bgcolor-number='12'] { background-color: #00f; }"
     @".effect[bgcolor-number='13'] { background-color: #f0f; }"
     @".effect[bgcolor-number='14'] { background-color: #888; }"
     @".effect[bgcolor-number='15'] { background-color: #ccc; }"
     ];

    return s;
}

- (NSString*)_stringByReplacingTypeAttributeSelectorsInCSSString:(NSString*)inputString
{
    // On Mavericks, type selector doesn't work sometimes.
    static NSRegularExpression* re = nil;
    if (!re) {
        re = [NSRegularExpression regularExpressionWithPattern:@"\\[\\s*type\\s*([=~|\\]])" options:0 error:NULL];
    }
    return [re stringByReplacingMatchesInString:inputString options:0 range:NSMakeRange(0, [inputString length]) withTemplate:@"[_type$1"];
}

- (void)setUpScroller
{
    NSScrollView* scrollView = [self scrollViewInView:_view];
    if (!scrollView) return;

    [scrollView setHasHorizontalScroller:NO];
    scrollView.horizontalScrollElasticity = NSScrollElasticityNone;

    NSScroller* old = [scrollView verticalScroller];
    if (old && ![old isKindOfClass:[MarkedScroller class]]) {
        [_scroller removeFromSuperview];
        _scroller = [[MarkedScroller alloc] initWithFrame:NSMakeRect(-16, -64, 16, 64)];
        _scroller.dataSource = self;
        [_scroller setFloatValue:[old floatValue]];
        [_scroller setKnobProportion:[old knobProportion]];
        [scrollView setVerticalScroller:_scroller];
    }
}

- (NSScrollView*)scrollViewInView:(NSView*)view
{
    for (NSView* child in view.subviews) {
        if ([child isKindOfClass:[NSScrollView class]]) {
            return (NSScrollView*)child;
        }
        NSScrollView* result = [self scrollViewInView:child];
        if (result) return result;
    }
    return nil;
}

#pragma mark - WKWebView Delegate

- (NSString*)logJavaScriptBridge
{
    NSMutableString* s = [NSMutableString string];
    [s appendString:
     @"window.limechatPost=function(action,value){"
      " window.webkit.messageHandlers.limechat.postMessage({action:action,value:value==null?'':value});"
      "};"
      "window.app={"
      " onDblClick:function(v){limechatPost('doubleClick',v);},"
      " shouldStopDoubleClick:function(e){return e&&e.detail>1;},"
      " setUrl:function(v){limechatPost('url',v);},"
      " setAddr:function(v){limechatPost('address',v);},"
      " setNick:function(v){limechatPost('nick',v);},"
      " setChan:function(v){limechatPost('channel',v);},"
      " print:function(v){limechatPost('print',String(v));}"
      "};"
      "window.limechatAtBottom=true;"
      "window.limechatReportScroll=function(){"
      " window.limechatAtBottom=window.innerHeight+window.scrollY>=document.documentElement.scrollHeight-20;"
      " window.webkit.messageHandlers.limechatState.postMessage({action:'scroll',bottom:window.limechatAtBottom,top:document.documentElement.scrollTop});"
      "};"
      "document.addEventListener('scroll',window.limechatReportScroll,{passive:true});"
      "document.addEventListener('selectionchange',function(){"
      " window.webkit.messageHandlers.limechatState.postMessage({action:'selection',value:String(window.getSelection())});"
      "});"
      "document.addEventListener('contextmenu',function(e){"
      " e.preventDefault();e.stopImmediatePropagation();"
      " var t=e.target,type='normal',value='';"
      " var m=t.closest('a.url');"
      " if(m){type='url';value=m.href;}"
      " else if((m=t.closest('.address'))){type='address';value=m.textContent;}"
      " else if((m=t.closest('.sender'))){var l=m.closest('.line');type='nick';value=l?l.getAttribute('nick'):m.textContent;}"
      " else if((m=t.closest('.channel'))){type='channel';value=m.textContent;}"
      " window.webkit.messageHandlers.limechatState.postMessage({action:'context',type:type,value:value,x:e.clientX,y:e.clientY});"
      "},true);"
      "document.addEventListener('load',function(e){"
      " if(e.target&&e.target.tagName==='IMG'&&window.limechatAtBottom)window.scrollTo(0,document.documentElement.scrollHeight);"
      "},true);"
      "document.body.style.overflowX='hidden';"
     ];

    if (_console) {
        [s appendString:
         @"function on_dblclick(e) {"
         @"  e=e||window.event;var t=e.target;"
         @"  while (t && !(t.tagName == 'DIV' && t.className.match(/^line /))) {"
         @"    t = t.parentNode;"
         @"  }"
         @"  if (t) {"
         @"    app.onDblClick(t.getAttribute('clickinfo'));"
         @"  }"
         @"  e.stopPropagation();"
         @"}"
         @"function on_mousedown(e) {"
         @"  e=e||window.event;"
         @"  if (app.shouldStopDoubleClick(e)) {"
         @"    e.preventDefault();"
         @"  }"
         @"  e.stopPropagation();"
         @"}"
         @"function on_url(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setUrl(t.innerHTML);"
         @"}"
         @"function on_addr(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setAddr(t.innerHTML);"
         @"}"
         @"document.addEventListener('mousedown', on_mousedown, false);"
         ];
    }
    else {
        [s appendString:
         @"function on_url(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setUrl(t.innerHTML);"
         @"}"
         @"function on_addr(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setAddr(t.innerHTML);"
         @"}"
         @"function on_nick(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setNick(t.parentNode.getAttribute('nick'));"
         @"}"
         @"function on_chname(e) {"
         @"  var t=(e||window.event).target;"
         @"  app.setChan(t.innerHTML);"
         @"}"
         ];
    }
    return s;
}

- (void)finishLoadingDocument
{
    void (^flushLines)(void) = ^{
        for (LogLine* line in self->_lines) {
            [self print:line];
        }
        [self->_lines removeAllObjects];
        [self updateMarkedScrollerPositions];
    };

    if (_html) {
        NSString* html = _html;
        _html = nil;
        NSString* script = [NSString stringWithFormat:
            @"document.body.innerHTML=%@;"
             "if(%@)window.scrollTo(0,document.documentElement.scrollHeight);"
             "else document.documentElement.scrollTop=%d;",
             [self javaScriptLiteral:html], _scrollBottom ? @"true" : @"false", _scrollTop];
        [_view evaluateJavaScript:script completionHandler:^(id result, NSError* error) {
            flushLines();
        }];
    }
    else {
        [self moveToBottom];
        _bottom = YES;
        flushLines();
    }
}

- (void)webView:(WKWebView*)webView didFinishNavigation:(WKNavigation*)navigation
{
    _loaded = YES;
    _loadingImages = 0;
    _viewingBottom = YES;
    [self setUpScroller];

    NSString* bridge = [self logJavaScriptBridge];
    [_view evaluateJavaScript:bridge completionHandler:^(id result, NSError* error) {
        if (self->_theme.js.content.length) {
            [self->_view evaluateJavaScript:self->_theme.js.content completionHandler:^(id themeResult, NSError* themeError) {
                [self finishLoadingDocument];
            }];
        }
        else {
            [self finishLoadingDocument];
        }
    }];
}

- (void)webView:(WKWebView*)webView decidePolicyForNavigationAction:(WKNavigationAction*)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
    if (navigationAction.navigationType == WKNavigationTypeLinkActivated) {
        [URLOpener open:navigationAction.request.URL];
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

- (void)logViewScriptMessage:(NSDictionary*)body
{
    NSString* action = [body objectForKey:@"action"];
    if ([action isEqualToString:@"selection"]) {
        NSString* selection = [body objectForKey:@"value"];
        [_view updateSelection:[selection isKindOfClass:[NSString class]] ? selection : nil];
    }
    else if ([action isEqualToString:@"scroll"]) {
        _viewingBottom = [[body objectForKey:@"bottom"] boolValue];
        _scrollTop = [[body objectForKey:@"top"] intValue];
        [_scroller updateScroller];
    }
    else if ([action isEqualToString:@"context"]) {
        NSDictionary* context = @{
            @"type": [body objectForKey:@"type"] ?: @"normal",
            @"value": [body objectForKey:@"value"] ?: @""
        };
        NSMenu* menu = [_policy logView:_view menuForContext:context];
        if (menu.numberOfItems) {
            CGFloat x = [[body objectForKey:@"x"] doubleValue];
            CGFloat y = NSHeight(_view.bounds) - [[body objectForKey:@"y"] doubleValue];
            [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(x, y) inView:_view];
        }
    }
}

#pragma mark - LogView Delegate

- (void)logViewKeyDown:(NSEvent *)e
{
    [_world logKeyDown:e];
}

- (void)logViewOnDoubleClick:(NSString*)e
{
    [_world logDoubleClick:e];
}

- (void)logViewWillResize
{
    [self savePosition];
}

- (void)logViewDidResize
{
    [self restorePosition];
}

#pragma mark - MarkedScroller Delegate

- (void)updateMarkedScrollerPositions
{
    if (!_loaded || !_highlightedLineNumbers.count) {
        _markedScrollerPositions = @[];
        _scroller.needsDisplay = YES;
        return;
    }

    NSMutableArray* ids = [NSMutableArray array];
    for (NSNumber* number in _highlightedLineNumbers) {
        [ids addObject:[NSString stringWithFormat:@"line%d", number.intValue]];
    }
    NSString* script = [NSString stringWithFormat:
        @"(%@).map(function(id){var e=document.getElementById(id);return e?e.offsetTop+e.offsetHeight/2:null;})"
         ".filter(function(v){return v!==null;})",
         [self javaScriptLiteral:ids]];
    [_view evaluateJavaScript:script completionHandler:^(id result, NSError* error) {
        self->_markedScrollerPositions = [result isKindOfClass:[NSArray class]] ? result : @[];
        self->_scroller.needsDisplay = YES;
    }];
}

- (NSArray*)markedScrollerPositions:(MarkedScroller*)sender
{
    return _markedScrollerPositions;
}

- (NSColor*)markedScrollerColor:(MarkedScroller*)sender
{
    return [[_theme other] logScrollerMarkColor];
}

@end
