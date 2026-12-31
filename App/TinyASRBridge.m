#import "TinyASRBridge.h"
#import "tinyasr.h"
@implementation TinyASRBridge
+ (NSString *)transcribePCM:(NSData *)pcm language:(NSString *)language {
    NSString *dir = [[NSBundle mainBundle] resourcePath];
    if (![[NSFileManager defaultManager] fileExistsAtPath:[dir stringByAppendingPathComponent:@"en-fa.tzf"]]) {
        dir = [[[NSBundle mainBundle] builtInPlugInsPath] stringByAppendingPathComponent:@"Keyboard.appex"];
    }
    NSString *asr = [dir stringByAppendingPathComponent:@"en-fa.tzf"];
    NSString *vad = [dir stringByAppendingPathComponent:@"silero_vad.onnx"];
    char err[512] = {0};
    tinyasr_models *m = tinyasr_load_file(asr.UTF8String, vad.UTF8String, err, sizeof(err));
    if (!m) return nil;
    tinyasr_set_threads(m, 2);
    tinyasr_file *f = tinyasr_file_new(m, language.UTF8String, 4, err, sizeof(err));
    if (!f) { tinyasr_free(m); return nil; }
    tinyasr_file_push(f, (const float *)pcm.bytes, pcm.length / sizeof(float));
    tinyasr_file_finish(f);
    NSMutableString *out = [NSMutableString string];
    const char *piece;
    while ((piece = tinyasr_file_next(f)) != NULL) {
        NSData *d = [NSData dataWithBytes:piece length:strlen(piece)];
        NSArray *words = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        for (NSDictionary *w in words) {
            if (out.length) [out appendString:@" "];
            [out appendString:w[@"text"] ?: @""];
        }
    }
    tinyasr_file_free(f);
    tinyasr_free(m);
    return out;
}
@end
