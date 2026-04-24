#import "SettingsViewController.h"
#import "AudioEngine.h"
#import "FMSynthesizer.h"

@interface SettingsViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, strong) NSArray *presetNames;

@end

@implementation SettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    self.title = @"设置";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    
    self.presetNames = @[@"钢琴", @"风琴", @"贝斯", @"铜管", @"弦乐", @"电子"];
    
    self.sections = @[
        @{@"title": @"音色", @"rows": self.presetNames},
        @{@"title": @"音量", @"rows": @[@"主音量"]},
        @{@"title": @"效果", @"rows": @[@"混响", @"合唱"]}
    ];
    
    [self setupTableView];
}

- (void)setupTableView {
    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    [self.view addSubview:self.tableView];
    
    [self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:@"Cell"];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSDictionary *sectionDict = self.sections[section];
    NSArray *rows = sectionDict[@"rows"];
    return rows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *sectionDict = self.sections[section];
    return sectionDict[@"title"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    NSDictionary *sectionDict = self.sections[indexPath.section];
    NSArray *rows = sectionDict[@"rows"];
    NSString *title = rows[indexPath.row];
    
    cell.textLabel.text = title;
    
    if (indexPath.section == 0) {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 150, 30)];
        slider.tag = indexPath.section * 100 + indexPath.row;
        [slider addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
        slider.value = 0.5;
        cell.accessoryView = slider;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    if (indexPath.section == 0) {
        [self selectPreset:indexPath.row];
    }
}

- (void)selectPreset:(NSInteger)presetIndex {
    FMSynthesizerPreset preset = (FMSynthesizerPreset)presetIndex;
    
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc postNotificationName:@"PresetChangedNotification" object:nil userInfo:@{@"preset": @(preset)}];
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"音色已切换" message:self.presetNames[presetIndex] preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)sliderValueChanged:(UISlider *)sender {
    CGFloat value = sender.value;
    
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (sender.tag == 100) {
        [nc postNotificationName:@"VolumeChangedNotification" object:nil userInfo:@{@"volume": @(value)}];
    } else if (sender.tag == 200) {
        [nc postNotificationName:@"ReverbChangedNotification" object:nil userInfo:@{@"reverb": @(value)}];
    } else if (sender.tag == 201) {
        [nc postNotificationName:@"ChorusChangedNotification" object:nil userInfo:@{@"chorus": @(value)}];
    }
}

@end
