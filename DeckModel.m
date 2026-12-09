#import "DeckModel.h"
#import <arpa/inet.h>
@implementation WDPage
+ (instancetype)pageWithName:(NSString *)name {
    WDPage *p=[WDPage new]; p.identifier=[[NSUUID UUID] UUIDString]; p.name=name;
    p.rows=3; p.columns=5; p.slots=[NSMutableDictionary new]; return p;
}
+ (instancetype)fromDictionary:(NSDictionary *)d {
    if (![d isKindOfClass:[NSDictionary class]]) return nil;
    if (![d[@"id"] isKindOfClass:[NSString class]] || ![d[@"name"] isKindOfClass:[NSString class]] ||
        ![d[@"slots"] isKindOfClass:[NSDictionary class]] || ![d[@"rows"] isKindOfClass:[NSNumber class]] ||
        ![d[@"columns"] isKindOfClass:[NSNumber class]]) return nil;
    WDPage *p=[self pageWithName:d[@"name"]]; p.identifier=d[@"id"];
    p.rows=MAX(1,MIN(8,[d[@"rows"] integerValue])); p.columns=MAX(1,MIN(8,[d[@"columns"] integerValue]));
    for (NSInteger r=0;r<8;r++) for (NSInteger c=0;c<8;c++) {
        NSString *key=[p keyForRow:r column:c]; id v=d[@"slots"][key];
        if (![v isKindOfClass:[NSDictionary class]]) continue;
        BOOL valid=YES;
        for (NSString *field in @[@"id",@"title",@"icon",@"background",@"foreground",@"kind",@"endpoint",@"payload"]) {
            if (![v[field] isKindOfClass:[NSString class]]) { valid=NO; break; }
        }
        if (valid && [v[@"id"] length] && WDValidHex(v[@"background"]) && WDValidHex(v[@"foreground"])) p.slots[key]=v;
    }
    return p;
}
- (NSDictionary *)dictionary { return @{@"id":self.identifier,@"name":self.name,@"rows":@(self.rows),@"columns":@(self.columns),@"slots":[self.slots copy]}; }
- (NSString *)keyForRow:(NSInteger)r column:(NSInteger)c { return [NSString stringWithFormat:@"%ld:%ld",(long)r,(long)c]; }
- (void)swapKey:(NSString *)a withKey:(NSString *)b {
    if ([a isEqual:b]) return;
    id x=self.slots[a], y=self.slots[b];
    if (y) self.slots[a]=y; else [self.slots removeObjectForKey:a];
    if (x) self.slots[b]=x; else [self.slots removeObjectForKey:b];
}
@end
BOOL WDValidHex(NSString *s) {
    if (s.length!=6) return NO;
    return [s rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet]].location==NSNotFound;
}
BOOL WDPrivateIPv4(NSString *host) {
    struct in_addr addr;
    if (inet_pton(AF_INET,host.UTF8String,&addr)!=1) return NO;
    uint32_t n=ntohl(addr.s_addr);
    return (n>>24)==10 || (n>>20)==0xAC1 || (n>>16)==0xC0A8;
}
NSURL *WDNetworkURL(NSString *value, BOOL secret, BOOL *insecure) {
    if (insecure) *insecure=NO;
    NSURLComponents *c=[NSURLComponents componentsWithString:value];
    if (!c.host.length || c.user || c.password || c.fragment || !c.URL) return nil;
    NSString *scheme=c.scheme.lowercaseString;
    if ([scheme isEqual:@"https"]) return c.URL;
    if ([scheme isEqual:@"http"] && !secret && !c.query && WDPrivateIPv4(c.host)) {
        if (insecure) *insecure=YES; return c.URL;
    }
    return nil;
}
NSMutableURLRequest *WDRequest(NSDictionary *b, NSString *token, BOOL *insecure) {
    NSString *kind=b[@"kind"]; BOOL ha=[kind isEqual:@"ha"], companion=[kind isEqual:@"companion"];
    BOOL get=[kind isEqual:@"get"], post=[kind isEqual:@"post"];
    if (!ha && !companion && !get && !post) return nil;
    if (ha && !token.length) return nil;
    if ([token rangeOfCharacterFromSet:[NSCharacterSet newlineCharacterSet]].location!=NSNotFound && token.length) return nil;
    NSURL *url=WDNetworkURL(b[@"endpoint"],token.length>0,insecure);
    if (!url) return nil;
    if (ha && ![url.path hasPrefix:@"/api/services/"]) return nil;
    if (companion && (![url.path hasPrefix:@"/api/location/"] || ![url.path hasSuffix:@"/press"])) return nil;
    NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:url];
    r.HTTPMethod=get?@"GET":@"POST";
    if (token.length) [r setValue:[@"Bearer " stringByAppendingString:token] forHTTPHeaderField:@"Authorization"];
    if (!get && !companion) {
        NSData *data=[(b[@"payload"] ?: @"{}") dataUsingEncoding:NSUTF8StringEncoding];
        if (!data.length) data=[@"{}" dataUsingEncoding:NSUTF8StringEncoding];
        if (data.length>65536 || ![[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] isKindOfClass:[NSDictionary class]]) return nil;
        r.HTTPBody=data; [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }
    return r;
}
