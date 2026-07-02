// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>
#import "TCPClient.h"
#import "TCPServer.h"


static void Assert(BOOL condition, NSString* message)
{
    if (!condition) {
        NSLog(@"FAIL: %@", message);
        exit(1);
    }
}


@interface TCPTransportTestDelegate : NSObject
@property (nonatomic) BOOL outgoingConnected;
@property (nonatomic) BOOL acceptedConnected;
@property (nonatomic) BOOL received;
@property (nonatomic) TCPClient* acceptedClient;
@property (nonatomic) NSData* receivedData;
@end


@implementation TCPTransportTestDelegate

- (void)tcpClientDidConnect:(TCPClient*)sender
{
    self.outgoingConnected = YES;
}

- (void)tcpClient:(TCPClient*)sender error:(NSString*)error
{
    NSLog(@"FAIL: outgoing connection error: %@", error);
    exit(1);
}

- (void)tcpServer:(TCPServer*)sender didAccept:(TCPClient*)client
{
    self.acceptedClient = client;
}

- (void)tcpServer:(TCPServer*)sender didConnect:(TCPClient*)client
{
    self.acceptedConnected = YES;
}

- (void)tcpServer:(TCPServer*)sender client:(TCPClient*)client error:(NSString*)error
{
    NSLog(@"FAIL: accepted connection error: %@", error);
    exit(1);
}

- (void)tcpServer:(TCPServer*)sender didReceiveData:(TCPClient*)client
{
    self.receivedData = [client read];
    self.received = YES;
}

@end


static BOOL RunUntil(BOOL (^condition)(void), NSTimeInterval timeout)
{
    NSDate* deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while (!condition() && [deadline timeIntervalSinceNow] > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
    return condition();
}


int main(void)
{
    @autoreleasepool {
        TCPTransportTestDelegate* delegate = [TCPTransportTestDelegate new];
        TCPServer* server = [TCPServer new];
        server.delegate = delegate;
        server.port = 0;

        Assert([server open], @"NWListener opens");
        Assert(server.isActive, @"listener is active");
        Assert(server.port > 0, @"listener publishes its assigned port");

        TCPClient* client = [TCPClient new];
        client.delegate = delegate;
        client.host = @"127.0.0.1";
        client.port = server.port;
        [client open];

        Assert(RunUntil(^BOOL{
            return delegate.outgoingConnected && delegate.acceptedConnected;
        }, 3), @"loopback connection becomes ready");

        NSData* payload = [@"limechat-dcc-test" dataUsingEncoding:NSUTF8StringEncoding];
        [client write:payload];
        Assert(RunUntil(^BOOL{
            return delegate.received;
        }, 3), @"accepted connection receives data");
        Assert([delegate.receivedData isEqualToData:payload], @"received payload matches");

        [client close];
        [server closeAllClients];
        [server close];
        NSLog(@"TCP transport tests passed");
    }
    return 0;
}
