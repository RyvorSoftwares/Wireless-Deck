#import <Foundation/Foundation.h>
@interface WDPage : NSObject
@property(nonatomic,copy) NSString *identifier;
@property(nonatomic,copy) NSString *name;
@property(nonatomic) NSInteger rows, columns;
@property(nonatomic,strong) NSMutableDictionary *slots;
+ (instancetype)pageWithName:(NSString *)name;
+ (instancetype)fromDictionary:(NSDictionary *)value;
- (NSDictionary *)dictionary;
- (NSString *)keyForRow:(NSInteger)row column:(NSInteger)column;
- (void)swapKey:(NSString *)first withKey:(NSString *)second;
@end
BOOL WDValidHex(NSString *value);
BOOL WDPrivateIPv4(NSString *host);
NSURL *WDNetworkURL(NSString *value, BOOL hasSecret, BOOL *insecure);
NSMutableURLRequest *WDRequest(NSDictionary *button, NSString *token, BOOL *insecure);
