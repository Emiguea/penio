#import "ViewController.h"
#import "PianoViewController.h"
#import "SettingsViewController.h"

@interface ViewController ()

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    PianoViewController *pianoVC = [[PianoViewController alloc] init];
    pianoVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"钢琴" image:[UIImage systemImageNamed:@"pianokeys"] tag:0];
    
    SettingsViewController *settingsVC = [[SettingsViewController alloc] init];
    settingsVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"设置" image:[UIImage systemImageNamed:@"gear"] tag:1];
    
    self.viewControllers = @[pianoVC, settingsVC];
    
    self.tabBar.tintColor = [UIColor systemBlueColor];
    if (@available(iOS 13.0, *)) {
        self.tabBar.unselectedItemTintColor = [UIColor systemGrayColor];
    }
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
}

@end
