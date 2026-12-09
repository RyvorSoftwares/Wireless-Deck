#import <Foundation/Foundation.h>
#import "DeckModel.h"
#define CHECK(x) do { if (!(x)) { NSLog(@"FAIL line %d",__LINE__); return 1; } } while(0)
int main(void) { @autoreleasepool {
    WDPage *p=[WDPage pageWithName:@"Home"];
    NSDictionary *b=@{@"id":@"id",@"title":@"Lights",@"icon":@"*", @"background":@"123ABC",@"foreground":@"FFFFFF",@"kind":@"ha",@"endpoint":@"https://ha.local/api/services/light/toggle",@"payload":@"{\"entity_id\":\"light.kitchen\"}"};
    p.slots[@"2:4"]=b; p.rows=1; p.columns=1;
    WDPage *q=[WDPage fromDictionary:[p dictionary]];
    CHECK([q.slots[@"2:4"] isEqual:b]); CHECK(q.rows==1&&q.columns==1);
    [q swapKey:@"2:4" withKey:@"0:0"]; CHECK([q.slots[@"0:0"] isEqual:b]&&!q.slots[@"2:4"]);
    CHECK(WDValidHex(@"FF0011")&&!WDValidHex(@"FF000Z"));
    CHECK(WDPrivateIPv4(@"172.16.0.1")&&!WDPrivateIPv4(@"172.32.0.1"));
    BOOL insecure=NO;
    CHECK(WDNetworkURL(@"http://192.168.1.2:8000",NO,&insecure)&&insecure);
    CHECK(!WDNetworkURL(@"http://192.168.1.2",YES,&insecure));
    CHECK(!WDNetworkURL(@"http://example.com",NO,&insecure));
    CHECK(!WDNetworkURL(@"https://user:pass@ha.local",NO,&insecure));
    CHECK(!WDNetworkURL(@"http://10.0.0.1/?token=abc",NO,&insecure));
    CHECK(!WDRequest(b,@"",&insecure));
    NSURLRequest *r=WDRequest(b,@"test",&insecure);
    CHECK(r&&!insecure&&[r.HTTPMethod isEqual:@"POST"]&&[[r valueForHTTPHeaderField:@"Authorization"] isEqual:@"Bearer test"]);
    NSMutableDictionary *bad=[b mutableCopy];bad[@"payload"]=@"not json";CHECK(!WDRequest(bad,@"test",&insecure));
    NSDictionary *comp=@{@"kind":@"companion",@"endpoint":@"http://192.168.1.4:8000/api/location/1/0/2/press"};
    CHECK(WDRequest(comp,@"",&insecure)&&insecure);
    NSLog(@"Wireless Deck model tests passed");return 0;
} }
