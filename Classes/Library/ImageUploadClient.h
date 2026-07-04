// LimeChat is copyrighted free software by Satoshi Nakagawa <psychs AT limechat DOT net>.
// You can redistribute it and/or modify it under the terms of the GPL version 2 (see the file GPL.txt).

#import <Foundation/Foundation.h>


typedef void (^ImageUploadCompletion)(NSURL* url, NSError* error);


@interface ImageUploadClient : NSObject

+ (NSURLSessionUploadTask*)uploadImgBBImageData:(NSData*)data
                                      fileName:(NSString*)fileName
                                      mimeType:(NSString*)mimeType
                                        apiKey:(NSString*)apiKey
                                    completion:(ImageUploadCompletion)completion;

@end
