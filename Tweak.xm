#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString *HNDocsPath(void) {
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
