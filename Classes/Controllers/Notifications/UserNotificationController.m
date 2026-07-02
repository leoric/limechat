// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "UserNotificationController.h"


#define USER_NOTIFICATION_CONTEXT_KEY   @"context"
#define USER_NOTIFICATION_CATEGORY      @"limechat.message"
#define USER_NOTIFICATION_INVITE_CATEGORY @"limechat.invite"
#define USER_NOTIFICATION_JOIN_ACTION   @"limechat.join"


@implementation UserNotificationController

- (id)init
{
    self = [super init];
    if (self) {
        UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
        center.delegate = self;

        UNNotificationAction* joinAction =
            [UNNotificationAction actionWithIdentifier:USER_NOTIFICATION_JOIN_ACTION
                                                 title:@"Join"
                                               options:UNNotificationActionOptionForeground];
        UNNotificationCategory* messageCategory =
            [UNNotificationCategory categoryWithIdentifier:USER_NOTIFICATION_CATEGORY
                                                   actions:@[]
                                         intentIdentifiers:@[]
                                                   options:UNNotificationCategoryOptionNone];
        UNNotificationCategory* inviteCategory =
            [UNNotificationCategory categoryWithIdentifier:USER_NOTIFICATION_INVITE_CATEGORY
                                                   actions:@[joinAction]
                                         intentIdentifiers:@[]
                                                   options:UNNotificationCategoryOptionNone];
        [center setNotificationCategories:[NSSet setWithObjects:messageCategory, inviteCategory, nil]];

        [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings* settings) {
            if (settings.authorizationStatus != UNAuthorizationStatusNotDetermined) return;
            [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert
                                  completionHandler:^(BOOL granted, NSError* error) {
                if (error) {
                    LOG(@"Notification authorization failed: %@", error);
                }
            }];
        }];
    }
    return self;
}

- (void)notify:(UserNotificationType)type title:(NSString*)title desc:(NSString*)desc context:(id)context
{
    BOOL isInvitation = type == USER_NOTIFICATION_INVITED;

    switch (type) {
        case USER_NOTIFICATION_HIGHLIGHT:
            title = [NSString stringWithFormat:@"Highlight: %@", title];
            break;
        case USER_NOTIFICATION_NEW_TALK:
            title = @"New Private Message";
            break;
        case USER_NOTIFICATION_CHANNEL_MSG:
            break;
        case USER_NOTIFICATION_CHANNEL_NOTICE:
            title = [NSString stringWithFormat:@"Notice: %@", title];
            break;
        case USER_NOTIFICATION_TALK_MSG:
            title = @"Private Message";
            break;
        case USER_NOTIFICATION_TALK_NOTICE:
            title = @"Private Notice";
            break;
        case USER_NOTIFICATION_KICKED:
            title = [NSString stringWithFormat:@"Kicked: %@", title];
            break;
        case USER_NOTIFICATION_INVITED:
            title = [NSString stringWithFormat:@"Invited: %@", title];
            break;
        case USER_NOTIFICATION_LOGIN:
            title = [NSString stringWithFormat:@"Logged in: %@", title];
            break;
        case USER_NOTIFICATION_DISCONNECT:
            title = [NSString stringWithFormat:@"Disconnected: %@", title];
            break;
        case USER_NOTIFICATION_FILE_RECEIVE_REQUEST:
            desc = [NSString stringWithFormat:@"From %@\n%@", title, desc];
            title = @"File receive request";
            context = @{USER_NOTIFICATION_DCC_KEY: @YES};
            break;
        case USER_NOTIFICATION_FILE_RECEIVE_SUCCESS:
            desc = [NSString stringWithFormat:@"From %@\n%@", title, desc];
            title = @"File receive succeeded";
            context = @{USER_NOTIFICATION_DCC_KEY: @YES};
            break;
        case USER_NOTIFICATION_FILE_RECEIVE_ERROR:
            desc = [NSString stringWithFormat:@"From %@\n%@", title, desc];
            title = @"File receive failed";
            context = @{USER_NOTIFICATION_DCC_KEY: @YES};
            break;
        case USER_NOTIFICATION_FILE_SEND_SUCCESS:
            desc = [NSString stringWithFormat:@"To %@\n%@", title, desc];
            title = @"File send succeeded";
            context = @{USER_NOTIFICATION_DCC_KEY: @YES};
            break;
        case USER_NOTIFICATION_FILE_SEND_ERROR:
            desc = [NSString stringWithFormat:@"To %@\n%@", title, desc];
            title = @"File send failed";
            context = @{USER_NOTIFICATION_DCC_KEY: @YES};
            break;
        default:
            break;
    }

    UNMutableNotificationContent* content = [UNMutableNotificationContent new];
    content.title = title ?: @"";
    content.body = desc ?: @"";
    content.categoryIdentifier =
        isInvitation ? USER_NOTIFICATION_INVITE_CATEGORY : USER_NOTIFICATION_CATEGORY;
    // IRC event sounds are configured and played separately by LimeChat.
    if (context) {
        content.userInfo = @{USER_NOTIFICATION_CONTEXT_KEY: context};
    }

    UNNotificationRequest* request =
        [UNNotificationRequest requestWithIdentifier:[NSUUID UUID].UUIDString
                                             content:content
                                             trigger:nil];
    [[UNUserNotificationCenter currentNotificationCenter]
        addNotificationRequest:request
         withCompletionHandler:^(NSError* error) {
        if (error) {
            LOG(@"Could not deliver notification: %@", error);
        }
    }];
}

- (void)userNotificationCenter:(UNUserNotificationCenter*)center
       didReceiveNotificationResponse:(UNNotificationResponse*)response
                withCompletionHandler:(void (^)(void))completionHandler
{
    if ([response.actionIdentifier isEqualToString:UNNotificationDismissActionIdentifier]) {
        completionHandler();
        return;
    }

    id context = [response.notification.request.content.userInfo objectForKey:USER_NOTIFICATION_CONTEXT_KEY];
    BOOL actionButtonClicked =
        [response.actionIdentifier isEqualToString:USER_NOTIFICATION_JOIN_ACTION];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate notificationControllerDidActivateNotification:context
                                                 actionButtonClicked:actionButtonClicked];
        completionHandler();
    });
}

- (void)userNotificationCenter:(UNUserNotificationCenter*)center
       willPresentNotification:(UNNotification*)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler
{
    completionHandler(UNNotificationPresentationOptionBanner);
}

@end
