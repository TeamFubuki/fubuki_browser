#import <FlutterMacOS/FlutterMacOS.h>

@interface CefFlutterPlugin : NSObject <FlutterPlugin>
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar;
@end
