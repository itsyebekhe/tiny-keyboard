#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface TinyASRBridge : NSObject
+ (nullable NSString *)transcribePCM:(NSData *)pcm language:(NSString *)language;
@end
NS_ASSUME_NONNULL_END
