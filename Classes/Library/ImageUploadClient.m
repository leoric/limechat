// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import "ImageUploadClient.h"


static NSString* const ImageUploadErrorDomain = @"net.limechat.ImageUpload";
static NSUInteger const ImgBBMaximumImageSize = 32 * 1024 * 1024;


@implementation ImageUploadClient

+ (NSURLSessionUploadTask*)uploadImgBBImageData:(NSData*)data
                                      fileName:(NSString*)fileName
                                      mimeType:(NSString*)mimeType
                                        apiKey:(NSString*)apiKey
                                    completion:(ImageUploadCompletion)completion
{
    void (^finishWithMessage)(NSString*) = ^(NSString* message) {
        if (completion) {
            NSError* error = [NSError errorWithDomain:ImageUploadErrorDomain
                                                 code:1
                                             userInfo:@{NSLocalizedDescriptionKey: message}];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, error);
            });
        }
    };

    if (!data.length) {
        finishWithMessage(@"The clipboard does not contain image data.");
        return nil;
    }
    if (data.length > ImgBBMaximumImageSize) {
        finishWithMessage(@"ImgBB accepts images up to 32 MB.");
        return nil;
    }
    if (!apiKey.length) {
        finishWithMessage(@"Configure an ImgBB API key in Preferences.");
        return nil;
    }

    NSString* boundary = [NSString stringWithFormat:@"LimeChat-%@", [NSUUID UUID].UUIDString];
    NSMutableData* body = [NSMutableData data];
    void (^appendString)(NSString*) = ^(NSString* string) {
        [body appendData:[string dataUsingEncoding:NSUTF8StringEncoding]];
    };

    NSString* safeName = fileName.lastPathComponent;
    safeName = [safeName stringByReplacingOccurrencesOfString:@"\"" withString:@""];
    safeName = [safeName stringByReplacingOccurrencesOfString:@"\r" withString:@""];
    safeName = [safeName stringByReplacingOccurrencesOfString:@"\n" withString:@""];
    if (!safeName.length) safeName = @"limechat-upload.png";
    if (!mimeType.length) mimeType = @"image/png";

    appendString([NSString stringWithFormat:@"--%@\r\n", boundary]);
    appendString(@"Content-Disposition: form-data; name=\"key\"\r\n\r\n");
    appendString(apiKey);
    appendString(@"\r\n");
    appendString([NSString stringWithFormat:@"--%@\r\n", boundary]);
    appendString([NSString stringWithFormat:
        @"Content-Disposition: form-data; name=\"image\"; filename=\"%@\"\r\n", safeName]);
    appendString([NSString stringWithFormat:@"Content-Type: %@\r\n\r\n", mimeType]);
    [body appendData:data];
    appendString([NSString stringWithFormat:@"\r\n--%@--\r\n", boundary]);

    NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:
        [NSURL URLWithString:@"https://api.imgbb.com/1/upload"]];
    request.HTTPMethod = @"POST";
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary]
   forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    request.timeoutInterval = 60;

    NSURLSessionConfiguration* configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    NSURLSession* session = [NSURLSession sessionWithConfiguration:configuration];
    NSURLSessionUploadTask* task = [session uploadTaskWithRequest:request
                                                         fromData:body
                                                completionHandler:^(NSData* responseData, NSURLResponse* response, NSError* networkError) {
        [session finishTasksAndInvalidate];

        NSError* resultError = networkError;
        NSURL* resultURL = nil;
        NSInteger statusCode = [(NSHTTPURLResponse*)response statusCode];

        NSDictionary* json = nil;
        if (!resultError) {
            id object = [NSJSONSerialization JSONObjectWithData:responseData options:0 error:&resultError];
            if ([object isKindOfClass:[NSDictionary class]]) {
                json = object;
            }
            else if (!resultError) {
                resultError = [NSError errorWithDomain:ImageUploadErrorDomain
                                                   code:2
                                               userInfo:@{NSLocalizedDescriptionKey:
                                                   @"ImgBB returned an invalid response."}];
            }
        }

        if (!resultError && (statusCode < 200 || statusCode >= 300)) {
            NSString* message = [[[json objectForKey:@"error"] objectForKey:@"message"] description];
            if (!message.length) message = [NSHTTPURLResponse localizedStringForStatusCode:statusCode];
            resultError = [NSError errorWithDomain:ImageUploadErrorDomain
                                               code:statusCode
                                           userInfo:@{NSLocalizedDescriptionKey:
                                               [NSString stringWithFormat:@"ImgBB upload failed: %@", message]}];
        }

        if (!resultError) {
            NSString* urlString = [[json objectForKey:@"data"] objectForKey:@"url"];
            if ([[json objectForKey:@"success"] boolValue] && urlString.length) {
                resultURL = [NSURL URLWithString:urlString];
            }
            else if (!resultError) {
                NSString* message = [[[json objectForKey:@"error"] objectForKey:@"message"] description];
                if (!message.length) message = @"ImgBB returned an invalid response.";
                resultError = [NSError errorWithDomain:ImageUploadErrorDomain
                                                   code:2
                                               userInfo:@{NSLocalizedDescriptionKey: message}];
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(resultURL, resultError);
        });
    }];
    [task resume];
    return task;
}

@end
