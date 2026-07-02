// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>
#import "TCPClient.h"
#import "TCPServer.h"
#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>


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
@property (nonatomic) BOOL allowError;
@property (nonatomic) BOOL disconnected;
@property (nonatomic) TCPClient* acceptedClient;
@property (nonatomic) NSData* receivedData;
@property (nonatomic) NSString* error;
@end


@implementation TCPTransportTestDelegate

- (void)tcpClientDidConnect:(TCPClient*)sender
{
    self.outgoingConnected = YES;
}

- (void)tcpClient:(TCPClient*)sender error:(NSString*)error
{
    if (self.allowError) {
        self.error = error;
        return;
    }
    NSLog(@"FAIL: outgoing connection error: %@", error);
    exit(1);
}

- (void)tcpClientDidDisconnect:(TCPClient*)sender
{
    self.disconnected = YES;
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

static BOOL ReadBytes(int socket, void* buffer, size_t length)
{
    uint8_t* bytes = buffer;
    size_t offset = 0;
    while (offset < length) {
        ssize_t count = recv(socket, bytes + offset, length - offset, 0);
        if (count <= 0) return NO;
        offset += (size_t)count;
    }
    return YES;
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

        delegate.allowError = YES;
        delegate.disconnected = NO;
        TCPClient* socks4Client = [TCPClient new];
        socks4Client.delegate = delegate;
        socks4Client.host = @"irc.example.test";
        socks4Client.port = 6667;
        socks4Client.useSocks = YES;
        socks4Client.socksVersion = 4;
        [socks4Client open];
        Assert([delegate.error containsString:@"SOCKS4"], @"SOCKS4 reports a clear error");
        Assert(delegate.disconnected, @"unsupported proxy reports disconnection");
        Assert(!socks4Client.active, @"unsupported proxy leaves client inactive");
        delegate.allowError = NO;
        delegate.error = nil;

        if (@available(macOS 14.0, *)) {
            int proxySocket = socket(AF_INET, SOCK_STREAM, 0);
            Assert(proxySocket >= 0, @"create SOCKS5 test socket");

            struct sockaddr_in address = {
                .sin_len = sizeof(address),
                .sin_family = AF_INET,
                .sin_port = 0,
                .sin_addr.s_addr = htonl(INADDR_LOOPBACK),
            };
            Assert(bind(proxySocket, (struct sockaddr*)&address, sizeof(address)) == 0,
                   @"bind SOCKS5 test socket");
            Assert(listen(proxySocket, 1) == 0, @"listen for SOCKS5 client");

            socklen_t addressLength = sizeof(address);
            Assert(getsockname(proxySocket, (struct sockaddr*)&address, &addressLength) == 0,
                   @"read SOCKS5 test port");
            int proxyPort = ntohs(address.sin_port);

            NSData* proxyPayload =
                [@"limechat-socks5-test" dataUsingEncoding:NSUTF8StringEncoding];
            dispatch_semaphore_t proxyFinished = dispatch_semaphore_create(0);
            __block BOOL proxyHandshakeValid = NO;
            __block BOOL proxyCredentialsValid = NO;
            __block NSData* tunneledData = nil;

            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                int connection = accept(proxySocket, NULL, NULL);
                if (connection < 0) {
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }

                uint8_t greeting[2];
                if (!ReadBytes(connection, greeting, sizeof(greeting)) || greeting[0] != 5) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                uint8_t methods[UINT8_MAX];
                if (!ReadBytes(connection, methods, greeting[1])) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                uint8_t greetingReply[] = {5, 2};
                send(connection, greetingReply, sizeof(greetingReply), 0);

                uint8_t authHeader[2];
                if (!ReadBytes(connection, authHeader, sizeof(authHeader)) ||
                    authHeader[0] != 1) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                NSMutableData* username = [NSMutableData dataWithLength:authHeader[1]];
                if (!ReadBytes(connection, username.mutableBytes, username.length)) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                uint8_t passwordLength = 0;
                if (!ReadBytes(connection, &passwordLength, 1)) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                NSMutableData* password = [NSMutableData dataWithLength:passwordLength];
                if (!ReadBytes(connection, password.mutableBytes, password.length)) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }
                NSString* usernameString =
                    [[NSString alloc] initWithData:username encoding:NSUTF8StringEncoding];
                NSString* passwordString =
                    [[NSString alloc] initWithData:password encoding:NSUTF8StringEncoding];
                proxyCredentialsValid =
                    [usernameString isEqualToString:@"limechat"] &&
                    [passwordString isEqualToString:@"secret"];
                uint8_t authReply[] = {1, proxyCredentialsValid ? 0 : 1};
                send(connection, authReply, sizeof(authReply), 0);
                if (!proxyCredentialsValid) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }

                uint8_t request[4];
                if (!ReadBytes(connection, request, sizeof(request)) ||
                    request[0] != 5 || request[1] != 1) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }

                size_t addressBytes = 0;
                if (request[3] == 1) addressBytes = 4;
                else if (request[3] == 4) addressBytes = 16;
                else if (request[3] == 3) {
                    uint8_t hostLength = 0;
                    if (!ReadBytes(connection, &hostLength, 1)) {
                        close(connection);
                        dispatch_semaphore_signal(proxyFinished);
                        return;
                    }
                    addressBytes = hostLength;
                }
                else {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }

                uint8_t destination[UINT8_MAX + 2];
                if (!ReadBytes(connection, destination, addressBytes + 2)) {
                    close(connection);
                    dispatch_semaphore_signal(proxyFinished);
                    return;
                }

                uint8_t connectReply[] = {5, 0, 0, 1, 127, 0, 0, 1, 0, 0};
                send(connection, connectReply, sizeof(connectReply), 0);
                proxyHandshakeValid = YES;

                NSMutableData* data = [NSMutableData dataWithLength:proxyPayload.length];
                if (ReadBytes(connection, data.mutableBytes, data.length)) {
                    tunneledData = data;
                }
                close(connection);
                dispatch_semaphore_signal(proxyFinished);
            });

            delegate.outgoingConnected = NO;
            TCPClient* proxiedClient = [TCPClient new];
            proxiedClient.delegate = delegate;
            proxiedClient.host = @"irc.example.test";
            proxiedClient.port = 6667;
            proxiedClient.useSocks = YES;
            proxiedClient.socksVersion = 5;
            proxiedClient.proxyHost = @"127.0.0.1";
            proxiedClient.proxyPort = proxyPort;
            proxiedClient.proxyUser = @"limechat";
            proxiedClient.proxyPassword = @"secret";
            [proxiedClient open];

            Assert(RunUntil(^BOOL{
                return delegate.outgoingConnected;
            }, 3), @"SOCKS5 tunnel becomes ready");
            [proxiedClient write:proxyPayload];

            dispatch_time_t proxyTimeout =
                dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC);
            Assert(dispatch_semaphore_wait(proxyFinished, proxyTimeout) == 0,
                   @"SOCKS5 proxy receives tunneled data");
            Assert(proxyCredentialsValid, @"SOCKS5 username and password match");
            Assert(proxyHandshakeValid, @"SOCKS5 CONNECT handshake is valid");
            Assert([tunneledData isEqualToData:proxyPayload], @"SOCKS5 payload matches");

            [proxiedClient close];
            close(proxySocket);
        }

        NSLog(@"TCP transport tests passed");
    }
    return 0;
}
