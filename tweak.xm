#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Вспомогательная функция для получения путей внутри песочницы игры
static NSString *HNDocsPath() {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

static NSString *HNModsDirForExtension(NSString *ext) {
    NSString *docs = HNDocsPath();
    NSString *lower = ext.lowercaseString;
    if ([lower isEqualToString:@"pak"]) {
        return [docs stringByAppendingPathComponent:@"HelloNeighbor/Content/Paks/~mods"];
    } else if ([lower isEqualToString:@"ini"]) {
        return [docs stringByAppendingPathComponent:@"HelloNeighbor/Saved/Config/IOS"];
    } else if ([lower isEqualToString:@"sav"]) {
        return [docs stringByAppendingPathComponent:@"HelloNeighbor/Saved/SaveGames"];
    }
    return [docs stringByAppendingPathComponent:@"Mods"];
}

// Контроллер меню модов
@interface HNModMenuVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *installedFiles;
@end

@implementation HNModMenuVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.95];
    self.title = @"Модификации HN";
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть"
                                                                             style:UIBarButtonItemStyleDone
                                                                            target:self
                                                                            action:@selector(closeMenu)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"+ Добавить"
                                                                              style:UIBarButtonItemStylePlain
                                                                             target:self
                                                                             action:@selector(pickFile)];

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.tableView];

    [self reloadFiles];
}

- (void)closeMenu {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)reloadFiles {
    self.installedFiles = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *exts = @[@"pak", @"ini", @"sav"];

    for (NSString *ext in exts) {
        NSString *dir = HNModsDirForExtension(ext);
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSArray *items = [fm contentsOfDirectoryAtPath:dir error:nil];
        for (NSString *name in items) {
            if ([name.lowercaseString hasSuffix:ext]) {
                NSString *fullPath = [dir stringByAppendingPathComponent:name];
                [self.installedFiles addObject:@{@"name": name, @"path": fullPath, @"type": ext.uppercaseString}];
            }
        }
    }
    [self.tableView reloadData];
}

- (void)pickFile {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = YES;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSURL *url in urls) {
        NSString *ext = url.pathExtension.lowercaseString;
        if (![@[@"pak", @"ini", @"sav"] containsObject:ext]) {
            continue;
        }
        NSString *destDir = HNModsDirForExtension(ext);
        [fm createDirectoryAtPath:destDir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *destPath = [destDir stringByAppendingPathComponent:url.lastPathComponent];

        if ([fm fileExistsAtPath:destPath]) {
            [fm removeItemAtPath:destPath error:nil];
        }
        [fm copyItemAtPath:url.path toPath:destPath error:nil];
    }
    [self reloadFiles];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Готово"
                                                                   message:@"Файлы скопированы. Перезапусти игру, чтобы изменения применились."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"ОК" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - TableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.installedFiles.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"Установленные файлы (.pak / .ini / .sav)";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"ModCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellId];
        cell.backgroundColor = [UIColor colorWithWhite:0.18 alpha:1.0];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [UIColor lightGrayColor];
    }
    NSDictionary *item = self.installedFiles[indexPath.row];
    cell.textLabel.text = item[@"name"];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"Тип: %@", item[@"type"]];
    return cell;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *item = self.installedFiles[indexPath.row];
        [[NSFileManager defaultManager] removeItemAtPath:item[@"path"] error:nil];
        [self.installedFiles removeObjectAtIndex:indexPath.row];
        [tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}

@end

// Плавающая кнопка поверх игры
@interface HNOverlayManager : NSObject
@property (nonatomic, strong) UIButton *modButton;
+ (instancetype)shared;
- (void)attachButton;
@end

@implementation HNOverlayManager

+ (instancetype)shared {
    static HNOverlayManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[HNOverlayManager alloc] init];
    });
    return instance;
}

- (UIWindow *)activeWindow {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *win in ws.windows) {
                if (win.isKeyWindow) return win;
            }
            return ws.windows.firstObject;
        }
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

- (void)attachButton {
    UIWindow *win = [self activeWindow];
    if (!win || self.modButton.superview == win) return;

    if (!self.modButton) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(20, 40, 110, 36);
        btn.backgroundColor = [UIColor colorWithRed:0.95 green:0.35 blue:0.15 alpha:0.9];
        [btn setTitle:@"МОДЫ" forState:UIControlStateNormal];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        btn.layer.cornerRadius = 18;
        btn.layer.borderWidth = 1.5;
        btn.layer.borderColor = [UIColor whiteColor].CGColor;
        btn.layer.zPosition = 9999;

        [btn addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [btn addGestureRecognizer:pan];
        self.modButton = btn;
    }

    [win addSubview:self.modButton];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    CGPoint delta = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + delta.x, v.center.y + delta.y);
    [pan setTranslation:CGPointZero inView:v.superview];
}

- (void)openMenu {
    UIWindow *win = [self activeWindow];
    UIViewController *root = win.rootViewController;
    while (root.presentedViewController) {
        root = root.presentedViewController;
    }
    if (!root) return;

    HNModMenuVC *vc = [[HNModMenuVC alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [root presentViewController:nav animated:YES completion:nil];
}

@end

%ctor {
    // Показываем кнопку с небольшой задержкой после запуска игры
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[HNOverlayManager shared] attachButton];
    });
}
