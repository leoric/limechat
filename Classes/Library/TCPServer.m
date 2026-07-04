// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "TCPServer.h"
#import <Network/Network.h>


@interface TCPClient (AcceptedNetworkConnection)
- (id)initWithAcceptedConnection:(nw_connection_t)connection;
@end


@implementation TCPServer
{
    nw_listener_t _listener;
    NSMutableArray *_clients;
    NSUInteger _listenerGeneration;
}

- (id)init
{
    self = [super init];
    if (self) {
        _clients = [NSMutableArray new];
    }
    return self;
}

- (void)dealloc
{
    [self close];
    [self closeAllClients];
}

- (BOOL)open
{
    if (_listener) {
        [self close];
    }

    nw_parameters_t parameters =
        nw_parameters_create_secure_tcp(NW_PARAMETERS_DISABLE_PROTOCOL,
                                         NW_PARAMETERS_DEFAULT_CONFIGURATION);
    NSString* service = [NSString stringWithFormat:@"%d", _port];
    nw_listener_t listener = nw_listener_create_with_port(service.UTF8String, parameters);
    if (!listener) return NO;

    _listener = listener;
    dispatch_queue_t queue =
        dispatch_queue_create("net.limechat.dcc-listener", DISPATCH_QUEUE_SERIAL);
    dispatch_semaphore_t started = dispatch_semaphore_create(0);
    __block BOOL finishedStarting = NO;
    __block BOOL opened = NO;
    __weak typeof(self) weakSelf = self;
    NSUInteger generation = ++_listenerGeneration;

    nw_listener_set_state_changed_handler(listener,
        ^(nw_listener_state_t state, nw_error_t error) {
            typeof(self) self = weakSelf;
            if (!self || generation != self->_listenerGeneration) return;

            if (state == nw_listener_state_ready) {
                self->_port = (int)nw_listener_get_port(self->_listener);
                self->_isActive = YES;
                if (!finishedStarting) {
                    opened = YES;
                    finishedStarting = YES;
                    dispatch_semaphore_signal(started);
                }
            }
            else if (state == nw_listener_state_failed ||
                     state == nw_listener_state_cancelled) {
                self->_isActive = NO;
                if (!finishedStarting) {
                    finishedStarting = YES;
                    dispatch_semaphore_signal(started);
                }
            }
        });

    nw_listener_set_new_connection_handler(listener, ^(nw_connection_t connection) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self = weakSelf;
            if (!self || generation != self->_listenerGeneration || !self->_isActive) {
                nw_connection_cancel(connection);
                return;
            }

            TCPClient* client = [[TCPClient alloc] initWithAcceptedConnection:connection];
            client.delegate = self;
            [self->_clients addObject:client];

            if ([self.delegate respondsToSelector:@selector(tcpServer:didAccept:)]) {
                [self.delegate tcpServer:self didAccept:client];
            }
        });
    });

    nw_listener_set_queue(listener, queue);
    nw_listener_start(listener);

    dispatch_time_t timeout = dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC);
    if (dispatch_semaphore_wait(started, timeout) != 0 || !opened) {
        [self close];
        return NO;
    }
    return YES;
}

- (void)close
{
    ++_listenerGeneration;
    if (_listener) {
        nw_listener_cancel(_listener);
        _listener = nil;
    }
    _isActive = NO;
}

- (void)closeClient:(TCPClient*)client
{
    [client close];
    [_clients removeObjectIdenticalTo:client];
}

- (void)closeAllClients
{
    for (TCPClient* c in _clients) {
        [c close];
    }
    [_clients removeAllObjects];
}

- (void)tcpClientDidConnect:(TCPClient*)sender
{
    if ([_delegate respondsToSelector:@selector(tcpServer:didConnect:)]) {
        [_delegate tcpServer:self didConnect:sender];
    }
}

- (void)tcpClientDidDisconnect:(TCPClient*)sender
{
    if ([_delegate respondsToSelector:@selector(tcpServer:didDisconnect:)]) {
        [_delegate tcpServer:self didDisconnect:sender];
    }
    [self closeClient:sender];
}

- (void)tcpClient:(TCPClient*)sender error:(NSString*)error
{
    if ([_delegate respondsToSelector:@selector(tcpServer:client:error:)]) {
        [_delegate tcpServer:self client:sender error:error];
    }
}

- (void)tcpClientDidReceiveData:(TCPClient*)sender
{
    if ([_delegate respondsToSelector:@selector(tcpServer:didReceiveData:)]) {
        [_delegate tcpServer:self didReceiveData:sender];
    }
}

- (void)tcpClientDidSendData:(TCPClient*)sender
{
    if ([_delegate respondsToSelector:@selector(tcpServer:didSendData:)]) {
        [_delegate tcpServer:self didSendData:sender];
    }
}

@end
