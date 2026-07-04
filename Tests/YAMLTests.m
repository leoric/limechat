#import <Foundation/Foundation.h>
#import "YAML.h"

static void Assert(BOOL condition, NSString *message)
{
    if (!condition) {
        NSLog(@"YAML test failed: %@", message);
        exit(1);
    }
}

int main(void)
{
    @autoreleasepool {
        NSString *source =
            @"name: LimeChat\n"
             "ports:\n"
             "  - 6667\n"
             "  - 6697\n"
             "settings:\n"
             "  tls: true\n";
        NSData *data = [source dataUsingEncoding:NSUTF8StringEncoding];

        for (NSUInteger iteration = 0; iteration < 200; iteration++) {
            NSDictionary *document = yaml_parse_raw_utf8(data.bytes, (long)data.length);
            Assert([document isKindOfClass:[NSDictionary class]], @"root dictionary");
            Assert([document[@"name"] isEqual:@"LimeChat"], @"string value");
            Assert([document[@"ports"] isEqual:@[@6667, @6697]], @"nested array");
            Assert([document[@"settings"][@"tls"] boolValue], @"nested boolean");
        }
    }

    NSLog(@"YAML tests passed");
    return 0;
}
