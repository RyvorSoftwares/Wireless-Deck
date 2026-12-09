#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "DeckModel.h"
#import "LIKCore.h"
#import "LIKNetwork.h"
#import "LIKSecrets.h"

static UIColor *color(NSString *hex) {
    unsigned int n=0; [[NSScanner scannerWithString:hex ?: @""] scanHexInt:&n];
    return [UIColor colorWithRed:((n>>16)&255)/255.0 green:((n>>8)&255)/255.0 blue:(n&255)/255.0 alpha:1];
}
static UIButton *button(NSString *title, id target, SEL action) {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal]; b.backgroundColor=color(@"292F39");
    b.layer.cornerRadius=8; b.titleLabel.font=[UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    [b addTarget:target action:action forControlEvents:UIControlEventTouchUpInside]; return b;
}
@interface WDController : UIViewController
@property(nonatomic,strong) NSMutableArray *pages;
@property(nonatomic) NSInteger current;
@property(nonatomic) BOOL editing,busy;
@property(nonatomic,strong) LIKPreferences *prefs;
@property(nonatomic,strong) LIKKeychain *secrets;
@property(nonatomic,strong) UILabel *heading,*status;
@property(nonatomic,strong) NSMutableArray *keys,*tools;
@property(nonatomic,copy) NSString *moving;
@end
@implementation WDController
- (WDPage *)page { return self.pages[self.current]; }
- (void)viewDidLoad {
    [super viewDidLoad]; self.view.backgroundColor=color(@"10141B");
    self.prefs=[[LIKPreferences alloc] initWithDefaults:[NSUserDefaults standardUserDefaults] namespace:@"deck.v1"];
    self.secrets=[[LIKKeychain alloc] initWithService:@"uk.co.ryvor.wirelessdeck"];
    self.pages=[NSMutableArray new]; id saved=[self.prefs objectForKey:@"pages"];
    if ([saved isKindOfClass:[NSArray class]]) for (id d in saved) { WDPage *p=[WDPage fromDictionary:d]; if(p) [self.pages addObject:p]; }
    if (!self.pages.count) [self.pages addObject:[WDPage pageWithName:@"Home"]];
    self.current=MAX(0,MIN((NSInteger)self.pages.count-1,[[self.prefs objectForKey:@"current"] integerValue]));
    self.keys=[NSMutableArray new]; self.tools=[NSMutableArray new];
    self.heading=[UILabel new]; self.heading.textColor=[UIColor whiteColor]; self.heading.font=[UIFont boldSystemFontOfSize:25]; [self.view addSubview:self.heading];
    self.status=[UILabel new]; self.status.textColor=color(@"AAB5C5"); self.status.font=[UIFont systemFontOfSize:15]; [self.view addSubview:self.status];
    self.status.text=@"Edit to configure your deck";
    [self rebuild];
}
- (void)save {
    NSMutableArray *data=[NSMutableArray new]; for(WDPage *p in self.pages) [data addObject:[p dictionary]];
    [self.prefs setObject:data forKey:@"pages"]; [self.prefs setObject:@(self.current) forKey:@"current"];
}
- (void)rebuild {
    for (UIView *v in self.keys) [v removeFromSuperview]; [self.keys removeAllObjects];
    for (UIView *v in self.tools) [v removeFromSuperview]; [self.tools removeAllObjects];
    WDPage *p=[self page]; self.heading.text=[NSString stringWithFormat:@"%@  ·  %ld/%lu",p.name,(long)self.current+1,(unsigned long)self.pages.count];
    NSArray *titles=@[@"‹",@"›",self.editing?@"Done":@"Edit",@"Grid",@"Pages"];
    NSArray *selectors=@[@"previous",@"next",@"toggleEdit",@"grid",@"pageMenu"];
    for (NSInteger i=0;i<5;i++) {
        UIButton *b=button(titles[i],self,NSSelectorFromString(selectors[i])); [self.tools addObject:b]; [self.view addSubview:b];
        b.hidden=(i>=3 && !self.editing);
    }
    for (NSInteger r=0;r<p.rows;r++) for (NSInteger c=0;c<p.columns;c++) {
        NSString *key=[p keyForRow:r column:c]; NSDictionary *d=p.slots[key];
        NSString *title=d?[NSString stringWithFormat:@"%@%@%@",d[@"icon"],[d[@"icon"] length]?@"\n":@"",d[@"title"]]:self.editing?@"+":@"";
        UIButton *b=button(title,self,@selector(tap:)); b.tag=r*8+c; b.titleLabel.numberOfLines=3;
        b.titleLabel.textAlignment=NSTextAlignmentCenter; b.titleLabel.adjustsFontSizeToFitWidth=YES; b.titleLabel.minimumScaleFactor=0.5;
        b.backgroundColor=color(d[@"background"] ?: @"232933"); [b setTitleColor:color(d[@"foreground"] ?: @"FFFFFF") forState:UIControlStateNormal];
        b.layer.borderWidth=self.editing?1:0; b.layer.borderColor=color([key isEqual:self.moving]?@"FFB347":@"465264").CGColor;
        b.accessibilityLabel=d[@"title"] ?: [NSString stringWithFormat:@"Empty slot %ld %ld",(long)r+1,(long)c+1];
        b.enabled=self.editing || d!=nil; [self.keys addObject:b]; [self.view addSubview:b];
    }
    [self.view setNeedsLayout];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews]; CGFloat w=self.view.bounds.size.width,h=self.view.bounds.size.height;
    CGFloat top=MAX(20,self.topLayoutGuide.length);
    self.heading.frame=CGRectMake(16,top+8,w-32,32);
    CGFloat tw=(w-32-4*8)/5;
    for (NSInteger i=0;i<self.tools.count;i++) [self.tools[i] setFrame:CGRectMake(16+i*(tw+8),top+48,tw,42)];
    self.status.frame=CGRectMake(16,h-34,w-32,24);
    WDPage *p=[self page]; CGFloat gap=8, y=top+102;
    CGFloat bw=(w-32-(p.columns-1)*gap)/p.columns,bh=MAX(1,(h-y-44-(p.rows-1)*gap)/p.rows);
    for (UIButton *b in self.keys) b.frame=CGRectMake(16+(b.tag%8)*(bw+gap),y+(b.tag/8)*(bh+gap),bw,bh);
}
- (void)previous { if(self.busy) return; self.moving=nil; self.current=(self.current+self.pages.count-1)%self.pages.count; [self save]; [self rebuild]; }
- (void)next { if(self.busy) return; self.moving=nil; self.current=(self.current+1)%self.pages.count; [self save]; [self rebuild]; }
- (void)toggleEdit { if(self.busy) return; self.editing=!self.editing; self.moving=nil; self.status.text=self.editing?@"Tap any key to customise":@"Ready"; [self rebuild]; }
- (void)message:(NSString *)text { self.status.text=text; }
- (void)ask:(NSString *)title value:(NSString *)value secret:(BOOL)secret done:(void(^)(NSString *))done {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){ f.text=value; f.secureTextEntry=secret; f.autocorrectionType=UITextAutocorrectionTypeNo; f.autocapitalizationType=UITextAutocapitalizationTypeNone; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){done(a.textFields.firstObject.text ?: @"");}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)grid {
    if(!self.editing || self.busy) return;
    WDPage *p=[self page];
    [self ask:@"Rows (1–8)" value:[NSString stringWithFormat:@"%ld",(long)p.rows] secret:NO done:^(NSString *v){
        NSInteger n=v.integerValue; if(n<1||n>8) { [self message:@"Rows must be 1–8"]; return; }
        dispatch_async(dispatch_get_main_queue(), ^{ [self ask:@"Columns (1–8)" value:[NSString stringWithFormat:@"%ld",(long)p.columns] secret:NO done:^(NSString *s){
            NSInteger c=s.integerValue; if(c<1||c>8) { [self message:@"Columns must be 1–8"]; return; }
            p.rows=n;p.columns=c;[self save];[self rebuild];[self message:@"Grid saved; hidden keys retained"];
        }]; });
    }];
}
- (void)pageMenu {
    if(!self.editing || self.busy) return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Pages" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Add page" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        if(self.pages.count>=32) { [self message:@"32 page limit"]; return; }
        dispatch_async(dispatch_get_main_queue(), ^{[self ask:@"Page name" value:@"New page" secret:NO done:^(NSString *s){ if(!s.length)return;[self.pages addObject:[WDPage pageWithName:s]];self.current=self.pages.count-1;self.moving=nil;[self save];[self rebuild];}];});
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Rename page" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        dispatch_async(dispatch_get_main_queue(), ^{[self ask:@"Page name" value:[self page].name secret:NO done:^(NSString *s){if(!s.length)return;[self page].name=s;[self save];[self rebuild];}];});
    }]];
    if(self.pages.count>1) [a addAction:[UIAlertAction actionWithTitle:@"Delete this page and its keys" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){
        for(NSDictionary *d in [[self page].slots allValues]) [self.secrets removeDataForKey:d[@"id"]];
        [self.pages removeObjectAtIndex:self.current];self.current=MAX(0,self.current-1);self.moving=nil;[self save];[self rebuild];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (NSMutableDictionary *)draft:(NSString *)key {
    NSDictionary *old=[self page].slots[key];
    return old?[old mutableCopy]:[@{@"id":[[NSUUID UUID] UUIDString],@"title":@"New key",@"icon":@"",@"background":@"343D4D",@"foreground":@"FFFFFF",@"kind":@"none",@"endpoint":@"",@"payload":@"{}"} mutableCopy];
}
- (void)store:(NSDictionary *)d key:(NSString *)key { [self page].slots[key]=[d copy];[self save];[self rebuild];[self message:@"Key saved"]; }
- (void)editor:(NSString *)key {
    NSMutableDictionary *d=[self draft:key];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:d[@"title"] message:@"Choose a property to edit. Changes save individually." preferredStyle:UIAlertControllerStyleAlert];
    NSDictionary *fields=@{@"Title":@"title",@"Text icon":@"icon",@"Background hex":@"background",@"Text hex":@"foreground",@"Endpoint / page number":@"endpoint",@"JSON body":@"payload"};
    for(NSString *label in @[@"Title",@"Text icon",@"Background hex",@"Text hex",@"Endpoint / page number",@"JSON body"]) {
        NSString *field=fields[label];
        [a addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
            dispatch_async(dispatch_get_main_queue(), ^{[self ask:label value:d[field] secret:NO done:^(NSString *s){
                if(([field isEqual:@"background"]||[field isEqual:@"foreground"])&&!WDValidHex(s)){[self message:@"Use six hex digits"];return;}
                if(s.length>65536){[self message:@"Value too long"];return;}
                d[field]=s;[self store:d key:key];
            }];});
        }]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Action type" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        dispatch_async(dispatch_get_main_queue(), ^{[self chooseAction:d key:key];});
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Set / replace bearer token" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        dispatch_async(dispatch_get_main_queue(), ^{[self ask:@"Token (blank removes it)" value:@"" secret:YES done:^(NSString *s){
            OSStatus result=s.length?[self.secrets saveData:[s dataUsingEncoding:NSUTF8StringEncoding] forKey:d[@"id"]]:[self.secrets removeDataForKey:d[@"id"]];
            if(result==errSecSuccess||(!s.length&&result==errSecItemNotFound)){[self store:d key:key];}else [self message:@"Keychain operation failed"];
        }];});
    }]];
    if([self page].slots[key]) {
        [a addAction:[UIAlertAction actionWithTitle:@"Move / swap key" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){self.moving=key;[self rebuild];[self message:@"Tap destination key"];}]];
        [a addAction:[UIAlertAction actionWithTitle:@"Clear key" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){
            [self.secrets removeDataForKey:d[@"id"]];[[self page].slots removeObjectForKey:key];[self save];[self rebuild];
        }]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)chooseAction:(NSMutableDictionary *)d key:(NSString *)key {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Action type" message:nil preferredStyle:UIAlertControllerStyleAlert];
    NSArray *names=@[@"None",@"Jump to page (number)",@"Home Assistant service",@"Bitfocus Companion press",@"JSON GET",@"JSON POST",@"Open app URL"];
    NSArray *kinds=@[@"none",@"page",@"ha",@"companion",@"get",@"post",@"app"];
    for(NSInteger i=0;i<names.count;i++){
        NSString *kind=kinds[i];
        [a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){d[@"kind"]=kind;[self store:d key:key];}]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];
}
- (void)send:(NSURLRequest *)r insecure:(BOOL)insecure companion:(BOOL)companion {
    if(self.busy)return;self.busy=YES;[self message:@"Sending…"];
    LIKHTTPClient *client=[[LIKHTTPClient alloc] initWithAllowsInsecureHTTP:insecure];
    [client sendRequest:r completion:^(id json,NSInteger status,NSError *error){
        self.busy=NO;
        // Companion can return plain text. Its accepted HTTP status is sufficient only if JSON decoding failed.
        BOOL accepted=status>=200&&status<300&&(!error||(companion&&[error.domain isEqual:NSCocoaErrorDomain]&&error.code==3840));
        [self message:accepted?@"Request accepted":@"Request failed or result unknown; no retry"];
    }];
}
- (void)tap:(UIButton *)sender {
    if(self.busy)return;WDPage *p=[self page];NSString *key=[p keyForRow:sender.tag/8 column:sender.tag%8];
    if(self.editing){
        if(self.moving){[p swapKey:self.moving withKey:key];self.moving=nil;[self save];[self rebuild];[self message:@"Key moved"];}
        else [self editor:key];return;
    }
    NSDictionary *d=p.slots[key];NSString *kind=d[@"kind"];if(!d||[kind isEqual:@"none"])return;
    if([kind isEqual:@"page"]){
        NSInteger n=[d[@"endpoint"] integerValue];if(n<1||n>self.pages.count){[self message:@"Invalid page number"];return;}
        self.current=n-1;[self save];[self rebuild];return;
    }
    if([kind isEqual:@"app"]){
        NSURL *u=[NSURL URLWithString:d[@"endpoint"]];
        if(!u.scheme.length||u.user||u.password||[u.scheme.lowercaseString isEqual:@"file"]){[self message:@"Invalid app URL"];return;}
        BOOL ok=[[UIApplication sharedApplication] openURL:u];[self message:ok?@"Opened app":@"App not available"];return;
    }
    OSStatus status=errSecSuccess;NSData *secret=[self.secrets dataForKey:d[@"id"] status:&status];
    if(status!=errSecSuccess&&status!=errSecItemNotFound){[self message:@"Keychain unavailable"];return;}
    NSString *token=secret?[[NSString alloc] initWithData:secret encoding:NSUTF8StringEncoding]:@"";
    if(!token){[self message:@"Invalid credential"];return;}
    BOOL insecure=NO;NSURLRequest *r=WDRequest(d,token,&insecure);
    if(!r){[self message:@"Invalid endpoint, token or JSON. Check edit settings."];return;}
    BOOL companion=[kind isEqual:@"companion"];
    if(insecure){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Unencrypted LAN request" message:[NSString stringWithFormat:@"Send to %@? Only proceed on a trusted network.",r.URL.host] preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Send" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self send:r insecure:YES companion:companion];}]];
        [self presentViewController:a animated:YES completion:nil];
    }else [self send:r insecure:NO companion:companion];
}
@end
@interface WDApp : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation WDApp
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window=[[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];self.window.rootViewController=[WDController new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([WDApp class]));}}
