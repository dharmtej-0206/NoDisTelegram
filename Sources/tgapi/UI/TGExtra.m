#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "Headers.h"

#define TGLoc(key) [TGExtraLocalization localizedStringForKey:(key)]

static CGPathRef TGExtraCreateCursivePath(NSString *text, CGFloat fontSize) {
    CTFontRef font = CTFontCreateWithName(CFSTR("SnellRoundhand-Bold"), fontSize, NULL);
    if (!font) font = CTFontCreateWithName(CFSTR("SnellRoundhand"), fontSize, NULL);
    if (!font) font = CTFontCreateWithName(CFSTR("Zapfino"), fontSize * 0.7, NULL);
    if (!font) font = CTFontCreateWithName(CFSTR("Georgia-Italic"), fontSize, NULL);
    if (!font) return CGPathCreateMutable();

    NSDictionary *attrs = @{ (__bridge NSString *)kCTFontAttributeName: (__bridge id)font };
    NSAttributedString *attrStr = [[NSAttributedString alloc] initWithString:text attributes:attrs];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attrStr);
    CGMutablePathRef letters = CGPathCreateMutable();

    CFArrayRef runs = CTLineGetGlyphRuns(line);
    for (CFIndex i = 0; i < CFArrayGetCount(runs); i++) {
        CTRunRef run = (CTRunRef)CFArrayGetValueAtIndex(runs, i);
        CTFontRef runFont = (CTFontRef)CFDictionaryGetValue(CTRunGetAttributes(run), kCTFontAttributeName);
        CFIndex glyphCount = CTRunGetGlyphCount(run);
        for (CFIndex j = 0; j < glyphCount; j++) {
            CFRange range = CFRangeMake(j, 1);
            CGGlyph glyph;
            CGPoint pos;
            CTRunGetGlyphs(run, range, &glyph);
            CTRunGetPositions(run, range, &pos);
            CGPathRef letter = CTFontCreatePathForGlyph(runFont, glyph, NULL);
            if (letter) {
                CGAffineTransform t = CGAffineTransformMakeTranslation(pos.x, pos.y);
                CGPathAddPath(letters, &t, letter);
                CGPathRelease(letter);
            }
        }
    }
    CFRelease(line);
    CFRelease(font);

    CGRect bbox = CGPathGetPathBoundingBox(letters);
    if (CGRectIsEmpty(bbox) || CGRectIsNull(bbox)) {
        return letters;
    }
    CGAffineTransform norm = CGAffineTransformIdentity;
    norm = CGAffineTransformScale(norm, 1.0, -1.0);
    norm = CGAffineTransformTranslate(norm, -CGRectGetMidX(bbox), -CGRectGetMidY(bbox));
    CGPathRef finalPath = CGPathCreateCopyByTransformingPath(letters, &norm);
    CGPathRelease(letters);
    return finalPath;
}

@interface TGExtraOLEDHeaderView : UIView
@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) CALayer *animContainer;
@property (nonatomic, assign) BOOL builtLayers;
@end

@implementation TGExtraOLEDHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _cardView = [[UIView alloc] initWithFrame:CGRectZero];
        _cardView.backgroundColor = [UIColor blackColor];
        _cardView.layer.cornerRadius = 20.0;
        _cardView.layer.masksToBounds = YES;
        _cardView.layer.borderWidth = 0.5;
        _cardView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
        [self addSubview:_cardView];

        _animContainer = [CALayer layer];
        [_cardView.layer addSublayer:_animContainer];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat insetX = 20.0;
    CGFloat insetY = 10.0;
    self.cardView.frame = CGRectInset(self.bounds, insetX, insetY);
    self.animContainer.frame = self.cardView.bounds;
    if (CGRectGetWidth(self.cardView.bounds) > 60.0) {
        self.animContainer.sublayers = nil;
        self.builtLayers = YES;
        [self buildOLEDAnimation];
    }
}

- (void)buildOLEDAnimation {
    CGRect b = self.animContainer.bounds;
    CGPoint center = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
    CGFloat rx = MIN(CGRectGetWidth(b) * 0.40, 128.0);
    CGFloat ry = MIN(CGRectGetHeight(b) * 0.34, 48.0);

    CGFloat angles[2] = { -0.22, 0.24 };
    CFTimeInterval durations[2] = { 6.5, 8.2 };
    for (int i = 0; i < 2; i++) {
        UIBezierPath *oval = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(-rx, -ry, rx * 2.0, ry * 2.0)];
        CGAffineTransform rot = CGAffineTransformMakeRotation(angles[i]);
        CGAffineTransform tr = CGAffineTransformMakeTranslation(center.x, center.y);
        CGAffineTransform xform = CGAffineTransformConcat(rot, tr);
        [oval applyTransform:xform];

        CAShapeLayer *track = [CAShapeLayer layer];
        track.path = oval.CGPath;
        track.fillColor = [UIColor clearColor].CGColor;
        track.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.13].CGColor;
        track.lineWidth = 1.0;
        [self.animContainer addSublayer:track];

        CAShapeLayer *comet = [CAShapeLayer layer];
        comet.path = oval.CGPath;
        comet.fillColor = [UIColor clearColor].CGColor;
        comet.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.88].CGColor;
        comet.lineWidth = 1.6;
        comet.lineCap = kCALineCapRound;
        comet.strokeStart = 0.0;
        comet.strokeEnd = 0.14;
        comet.shadowColor = [UIColor whiteColor].CGColor;
        comet.shadowRadius = 5.0;
        comet.shadowOpacity = 0.85;
        comet.shadowOffset = CGSizeZero;
        [self.animContainer addSublayer:comet];

        CABasicAnimation *startAnim = [CABasicAnimation animationWithKeyPath:@"strokeStart"];
        CABasicAnimation *endAnim = [CABasicAnimation animationWithKeyPath:@"strokeEnd"];
        if (i == 0) {
            startAnim.fromValue = @(0.0);
            startAnim.toValue = @(0.86);
            endAnim.fromValue = @(0.14);
            endAnim.toValue = @(1.0);
        } else {
            startAnim.fromValue = @(0.86);
            startAnim.toValue = @(0.0);
            endAnim.fromValue = @(1.0);
            endAnim.toValue = @(0.14);
        }
        CAAnimationGroup *grp = [CAAnimationGroup animation];
        grp.animations = @[startAnim, endAnim];
        grp.duration = durations[i];
        grp.repeatCount = HUGE_VALF;
        grp.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        grp.autoreverses = YES;
        grp.removedOnCompletion = NO;
        [comet addAnimation:grp forKey:@"orbit"];
    }

    CGPoint stars[] = {
        { -0.42, -0.36 }, { 0.44, -0.32 }, { -0.38, 0.36 },
        { 0.36, 0.38 }, { -0.18, -0.42 }, { 0.22, -0.40 },
        { -0.46, 0.04 }, { 0.46, -0.05 }
    };
    for (int s = 0; s < 8; s++) {
        CALayer *dot = [CALayer layer];
        CGFloat sz = (s % 2 == 0) ? 2.6 : 1.8;
        dot.frame = CGRectMake(center.x + stars[s].x * CGRectGetWidth(b) - sz * 0.5,
                               center.y + stars[s].y * CGRectGetHeight(b) - sz * 0.5,
                               sz, sz);
        dot.cornerRadius = sz * 0.5;
        dot.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.85].CGColor;
        [self.animContainer addSublayer:dot];

        CABasicAnimation *twinkle = [CABasicAnimation animationWithKeyPath:@"opacity"];
        twinkle.fromValue = @(0.15);
        twinkle.toValue = @(0.95);
        twinkle.duration = 1.6 + (s % 4) * 0.55;
        twinkle.autoreverses = YES;
        twinkle.repeatCount = HUGE_VALF;
        twinkle.beginTime = CACurrentMediaTime() + (s * 0.28);
        twinkle.removedOnCompletion = NO;
        [dot addAnimation:twinkle forKey:@"twinkle"];
    }

    CGPathRef rawPath = TGExtraCreateCursivePath(@"Dharmtej", 46.0);
    if (rawPath) {
        CGRect pBox = CGPathGetPathBoundingBox(rawPath);
        CGFloat maxW = CGRectGetWidth(b) * 0.78;
        CGFloat scale = (CGRectGetWidth(pBox) > maxW && CGRectGetWidth(pBox) > 0) ? (maxW / CGRectGetWidth(pBox)) : 1.0;
        CGAffineTransform place = CGAffineTransformMakeTranslation(center.x, center.y);
        place = CGAffineTransformScale(place, scale, scale);
        CGPathRef positioned = CGPathCreateCopyByTransformingPath(rawPath, &place);
        CGPathRelease(rawPath);

        CAShapeLayer *textLayer = [CAShapeLayer layer];
        textLayer.path = positioned;
        textLayer.fillColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;
        textLayer.strokeColor = [UIColor whiteColor].CGColor;
        textLayer.lineWidth = 1.6;
        textLayer.lineCap = kCALineCapRound;
        textLayer.lineJoin = kCALineJoinRound;
        textLayer.shadowColor = [UIColor whiteColor].CGColor;
        textLayer.shadowRadius = 7.0;
        textLayer.shadowOpacity = 0.75;
        textLayer.shadowOffset = CGSizeZero;
        [self.animContainer addSublayer:textLayer];
        CGPathRelease(positioned);

        CAKeyframeAnimation *draw = [CAKeyframeAnimation animationWithKeyPath:@"strokeEnd"];
        draw.values = @[ @(0.0), @(1.0), @(1.0), @(1.0) ];
        draw.keyTimes = @[ @(0.0), @(0.38), @(0.88), @(1.0) ];
        draw.duration = 7.5;
        draw.repeatCount = HUGE_VALF;
        draw.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        draw.removedOnCompletion = NO;
        [textLayer addAnimation:draw forKey:@"draw"];

        CABasicAnimation *glow = [CABasicAnimation animationWithKeyPath:@"shadowOpacity"];
        glow.fromValue = @(0.35);
        glow.toValue = @(0.92);
        glow.duration = 2.6;
        glow.autoreverses = YES;
        glow.repeatCount = HUGE_VALF;
        glow.removedOnCompletion = NO;
        [textLayer addAnimation:glow forKey:@"glow"];
    }
}

@end

@interface TGExtra ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSString *cacheSize;
@end

@implementation TGExtra

- (void)viewDidLoad {
	[super viewDidLoad];
	[self setupTableView];
	[self setupIconAsHeader];
	[self setupApplyButton];
	self.title = @"TGExtra";
	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(dismissSelf)];

	[[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(didChangeLanguage)
                                                 name:@"LanguageChangedNotification"
                                               object:nil];

	[[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(didChangeFakeLocation)
                                                 name:@"TGExtraLocationChanged"
                                               object:nil];
}

- (void)dismissSelf {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)didChangeLanguage {
	[self.tableView reloadData];
}

- (void)didChangeFakeLocation {
	NSIndexSet *section = [NSIndexSet indexSetWithIndex:4];
	[self.tableView reloadSections:section withRowAnimation:UITableViewRowAnimationAutomatic];
}

- (void)setupTableView {
	self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
	self.tableView.delegate = self;
	self.tableView.dataSource = self;
	self.tableView.translatesAutoresizingMaskIntoConstraints = NO;

	[self.view addSubview:self.tableView];

	[NSLayoutConstraint activateConstraints:@[
    	[self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
		[self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
		[self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
	]];
}

- (void)setupIconAsHeader {
    CGFloat width = UIScreen.mainScreen.bounds.size.width;
    TGExtraOLEDHeaderView *oledHeader = [[TGExtraOLEDHeaderView alloc] initWithFrame:CGRectMake(0, 0, width, 164)];
    self.tableView.tableHeaderView = oledHeader;
}

- (void)setupApplyButton {
	UIButton *applyChangesButton = [UIButton buttonWithType:UIButtonTypeSystem];
	UIImage *applyImage = [UIImage systemImageNamed:@"checkmark.square"];
	applyImage = [applyImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
	applyChangesButton.tintColor = [UIColor systemPinkColor];
	[applyChangesButton setImage:applyImage forState:UIControlStateNormal];
	[applyChangesButton addTarget:self action:@selector(applyChanges) forControlEvents:UIControlEventTouchUpInside];
	UIBarButtonItem *applyButtonItem = [[UIBarButtonItem alloc] initWithCustomView:applyChangesButton];
	self.navigationItem.rightBarButtonItems = @[applyButtonItem];
}

- (void)applyChanges {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:TGLoc(@"APPLY")
                                                                   message:TGLoc(@"APPLY_CHANGES")
                                                            preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction *okAction = [UIAlertAction actionWithTitle:TGLoc(@"OK")
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(UIAlertAction * _Nonnull action) {
		[[UIApplication sharedApplication] performSelector:@selector(suspend)];
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
			exit(0);
		});
	}];

    [alert addAction:okAction];

    UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:TGLoc(@"CANCEL")
                                                           style:UIAlertActionStyleCancel
                                                         handler:nil];
    [alert addAction:cancelAction];
    [self presentViewController:alert animated:YES completion:nil];
}

- (UIColor *)dynamicColorBW {
    static dispatch_once_t token;
    static UIColor *cached;
    dispatch_once(&token, ^{
        cached = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            if (trait.userInterfaceStyle == UIUserInterfaceStyleDark) {
                return [UIColor whiteColor];
            } else {
                return [UIColor blackColor];
            }
        }];
    });
    return cached;
}

# pragma mark - UITableViewDataSource

typedef NS_ENUM(NSInteger, TABLE_VIEW_SECTIONS) {
    GHOST_MODE = 0,
    READ_RECEIPT = 1,
    MISC = 2,
    FILE_FIXER = 3,
    FAKE_LOCATION = 4,
    LANGUAGE = 5,
};

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 6;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	switch (section) {
		case GHOST_MODE:
		   return 17;
		case READ_RECEIPT:
		   return 2;
		case MISC:
		   return 5;
		case FILE_FIXER:
		   return 2;
		case FAKE_LOCATION:
		   return 2;
		case LANGUAGE:
		   return 1;
		default:
		   return 0;
	}
	return 0;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {

	switch (section) {
		case GHOST_MODE:
		   return TGLoc(@"GHOST_MODE_SECTION_HEADER");
		case READ_RECEIPT:
		   return TGLoc(@"READ_RECEIPT_SECTION_HEADER");
		case MISC:
		   return TGLoc(@"MISC_SECTION_HEADER");
		case FILE_FIXER:
		   return TGLoc(@"FILE_FIXER_SECTION_HEADER");
		case FAKE_LOCATION:
		   return TGLoc(@"FAKE_LOCATION_SECTION_HEADER");
		case LANGUAGE:
		   return TGLoc(@"LANGUAGE_SECTION_HEADER");
		default:
		   return nil;
	}
	return nil;
}

- (UITableViewCell *)switchCellFromTableView:(UITableView *)tableView {
	UITableViewCell *switchCell = [tableView dequeueReusableCellWithIdentifier:@"switchCell"];
	if (!switchCell) {
		switchCell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"switchCell"];
	}

	return switchCell;
}

- (UITableViewCell *)normalCellFromTableView:(UITableView *)tableView {
	UITableViewCell *normalCell = [tableView dequeueReusableCellWithIdentifier:@"normalCell"];
	if (!normalCell) {
		normalCell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"normalCell"];
	}

	return normalCell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell;

	if (indexPath.section == 0) { // GHOST MOODE
		cell = [self switchCellFromTableView:tableView];
		cell.imageView.image = nil;

		if (indexPath.row == 0) {
			cell.textLabel.text = TGLoc(@"DISABLE_ONLINE_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_ONLINE_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 1) {
			cell.textLabel.text = TGLoc(@"DISABLE_TYPING_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_TYPING_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 2) {
			cell.textLabel.text = TGLoc(@"DISABLE_RECORDING_VIDEO_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_RECORDING_VIDEO_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 3) {
			cell.textLabel.text = TGLoc(@"DISABLE_UPLOADING_VIDEO_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_UPLOADING_VIDEO_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 4) {
			cell.textLabel.text = TGLoc(@"DISABLE_VC_MESSAGE_RECORDING_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_VC_MESSAGE_RECORDING_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 5) {
			cell.textLabel.text = TGLoc(@"DISABLE_VC_MESSAGE_UPLOADING_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_VC_MESSAGE_UPLOADING_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 6) {
			cell.textLabel.text = TGLoc(@"DISABLE_UPLOADING_PHOTO_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_UPLOADING_PHOTO_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 7) {
			cell.textLabel.text = TGLoc(@"DISABLE_UPLOADING_FILE_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_UPLOADING_FILE_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 8) {
			cell.textLabel.text = TGLoc(@"DISABLE_CHOOSING_LOCATION_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_CHOOSING_LOCATION_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 9) {
			cell.textLabel.text = TGLoc(@"DISABLE_CHOOSING_CONTACT_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_CHOOSING_CONTACT_SUBTITLE");
		}
		else if (indexPath.row == 10) {
			cell.textLabel.text = TGLoc(@"DISABLE_PLAYING_GAME_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_PLAYING_GAME_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 11) {
			cell.textLabel.text = TGLoc(@"DISABLE_RECORDING_ROUND_VIDEO_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_RECORDING_ROUND_VIDEO_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 12) {
			cell.textLabel.text = TGLoc(@"DISABLE_UPLOADING_ROUND_VIDEO_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_UPLOADING_ROUND_VIDEO_STATUS_TITLE");
		}
		else if (indexPath.row == 13) {
			cell.textLabel.text = TGLoc(@"DISABLE_SPEAKING_IN_GROUP_CALL_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_SPEAKING_IN_GROUP_CALL_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 14) {
			cell.textLabel.text = TGLoc(@"DISABLE_CHOOSING_STICKER_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_CHOOSING_STICKER_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 15) {
			cell.textLabel.text = TGLoc(@"DISABLE_EMOJI_INTERACTION_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_EMOJI_INTERACTION_STATUS_SUBTITLE");
		}
		else if (indexPath.row == 16) {
			cell.textLabel.text = TGLoc(@"DISABLE_EMOJI_ACKNOWLEDGEMENT_STATUS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_EMOJI_ACKNOWLEDGEMENT_STATUS_SUBTITLE");
		}

		UISwitch *toggle = (UISwitch *)cell.accessoryView;
		if (!toggle || ![toggle isKindOfClass:[UISwitch class]]) {
			toggle = [[UISwitch alloc] init];
		}

		NSString *switchKey = [self switchKeyForIndexPath:indexPath];
		toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:switchKey];
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		toggle.tag = 1000 + (indexPath.section *1000) + indexPath.row;
		cell.accessoryView = toggle;

		cell.textLabel.numberOfLines = 0;
		cell.detailTextLabel.numberOfLines = 0;
		return cell;

	}
	else if (indexPath.section == 1) { // Read Receipts
		cell = [self switchCellFromTableView:tableView];
		cell.imageView.image = nil;

		if (indexPath.row == 0) {
			cell.textLabel.text = TGLoc(@"DISABLE_MESSAGE_READ_RECEIPT_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_MESSAGE_READ_RECEIPT_SUBTITLE");
		}
		else if (indexPath.row == 1) {
			cell.textLabel.text = TGLoc(@"DISABLE_STORY_READ_RECEIPT_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_STORY_READ_RECEIPT_SUBTITLE");
		}

		UISwitch *toggle = (UISwitch *)cell.accessoryView;
		if (!toggle || ![toggle isKindOfClass:[UISwitch class]]) {
			toggle = [[UISwitch alloc] init];
		}

		NSString *switchKey = [self switchKeyForIndexPath:indexPath];
		toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:switchKey];
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		toggle.tag = 1000 + (indexPath.section *1000) + indexPath.row;
		cell.accessoryView = toggle;

		cell.textLabel.numberOfLines = 0;
		cell.detailTextLabel.numberOfLines = 0;
		return cell;
	}
	else if (indexPath.section == 2) { // MISC
		if (indexPath.row == 4) {
			cell = [self normalCellFromTableView:tableView];
			cell.imageView.image = [UIImage systemImageNamed:@"paintpalette.fill"];
			extern UIColor *TGExtraSelectedAccentColor(void);
			cell.imageView.tintColor = TGExtraSelectedAccentColor() ?: [self dynamicColorBW];
			cell.textLabel.text = @"Accent Color";
			NSString *cur = [[NSUserDefaults standardUserDefaults] stringForKey:kAccentColorKey] ?: @"default";
			cell.detailTextLabel.text = [NSString stringWithFormat:@"Current: %@ (tap to change)", [cur capitalizedString]];
			cell.accessoryView = nil;
			cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
			cell.textLabel.numberOfLines = 0;
			cell.detailTextLabel.numberOfLines = 0;
			return cell;
		}

		cell = [self switchCellFromTableView:tableView];
		cell.imageView.image = nil;

		if (indexPath.row == 0) {
			cell.textLabel.text = TGLoc(@"DISABLE_ALL_ADS_TITLE");
			cell.detailTextLabel.text = TGLoc(@"DISABLE_ALL_ADS_SUBTITLE");
		}
		else if (indexPath.row == 1) {
			cell.textLabel.text = TGLoc(@"ENABLE_SAVING_PROTECTED_CONTENT_TITLE");
			cell.detailTextLabel.text = TGLoc(@"ENABLE_SAVING_PROTECTED_CONTENT_SUBTITLE");
		}
		else if (indexPath.row == 2) {
			cell.textLabel.text = @"OLED Dark Mode";
			cell.detailTextLabel.text = @"Uses pure pitch-black (#000000) backgrounds in dark themes";
		}
		else if (indexPath.row == 3) {
			cell.textLabel.text = @"Fast Download (No Premium)";
			cell.detailTextLabel.text = @"Prioritizes media fetch connections for faster downloads";
		}

		UISwitch *toggle = (UISwitch *)cell.accessoryView;
		if (!toggle || ![toggle isKindOfClass:[UISwitch class]]) {
			toggle = [[UISwitch alloc] init];
		}

		NSString *switchKey = [self switchKeyForIndexPath:indexPath];
		toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:switchKey];
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		toggle.tag = 1000 + (indexPath.section *1000) + indexPath.row;
		cell.accessoryView = toggle;

		cell.textLabel.numberOfLines = 0;
		cell.detailTextLabel.numberOfLines = 0;
		return cell;

	}
	if (indexPath.section == 3) { // File Picker Fix
		if (indexPath.row ==0) { //Enable File Picker Fix
			cell = [self switchCellFromTableView:tableView];

			cell.imageView.image = [UIImage systemImageNamed:@"folder.fill.badge.gear"];
			cell.imageView.tintColor = [self dynamicColorBW];
			cell.textLabel.text = TGLoc(@"FIX_FILE_PICKER_TITLE");
			cell.detailTextLabel.text = TGLoc(@"FIX_FILE_PICKER_SUBTITLE");

			UISwitch *toggle = (UISwitch *)cell.accessoryView;
			if (!toggle || ![toggle isKindOfClass:[UISwitch class]]) {
				toggle = [[UISwitch alloc] init];
			}

			NSString *switchKey = [self switchKeyForIndexPath:indexPath];
			toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:switchKey];
			[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
			toggle.tag = 1000 + (indexPath.section *1000) + indexPath.row;
			cell.accessoryView = toggle;

			cell.textLabel.numberOfLines = 0;
			cell.detailTextLabel.numberOfLines = 0;
			return cell;
		}

		if (indexPath.row == 1) {
			cell = [self normalCellFromTableView:tableView];
			cell.imageView.image = nil;

		    cell.textLabel.text = TGLoc(@"CLEAR_FILE_PICKER_CACHE_TITLE");
		    cell.detailTextLabel.text = TGLoc(@"CLEAR_FILE_PICKER_CACHE_SUBTITLE");
		    cell.imageView.image = [UIImage systemImageNamed:@"trash"];
		    cell.imageView.tintColor = [UIColor redColor];

		    // Initially show a UIActivityIndicator
		    UIActivityIndicatorView *loadingIcon = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
		    [loadingIcon startAnimating];
		    cell.accessoryView = loadingIcon;

		    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
				if (!self.cacheSize) {
					self.cacheSize = [self sizeOfUglyFileFixDirectory];
				}

		        dispatch_async(dispatch_get_main_queue(), ^{
					UITableViewCell *currentCell = [tableView cellForRowAtIndexPath:indexPath];
					if (currentCell == cell) {
						UILabel *sizeLabel = [[UILabel alloc] init];
						sizeLabel.text = self.cacheSize;
						cell.accessoryView = sizeLabel;

						[sizeLabel sizeToFit];
					}
		        });
		    });

			cell.textLabel.numberOfLines = 0;
			cell.detailTextLabel.numberOfLines = 0;
			return cell;
		}
	}

	if (indexPath.section == 4) { // Fake Location
		if (indexPath.row ==0) {
			cell = [self switchCellFromTableView:tableView];

			cell.imageView.image = [UIImage systemImageNamed:@"location.fill"];
			cell.imageView.tintColor = [self dynamicColorBW];
			cell.textLabel.text = TGLoc(@"ENABLE_FAKE_LOCATION_TITLE");
			cell.detailTextLabel.text = TGLoc(@"ENABLE_FAKE_LOCATION_SUBTITLE");

			UISwitch *toggle = (UISwitch *)cell.accessoryView;
			if (!toggle || ![toggle isKindOfClass:[UISwitch class]]) {
				toggle = [[UISwitch alloc] init];
			}

			NSString *switchKey = [self switchKeyForIndexPath:indexPath];
			toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:switchKey];
			[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
			toggle.tag = 1000 + (indexPath.section *1000) + indexPath.row;
			cell.accessoryView = toggle;
		}

		if (indexPath.row == 1) {
			cell = [self normalCellFromTableView:tableView];

			cell.imageView.image = [UIImage systemImageNamed:@"location.fill"];
			cell.imageView.tintColor = [self dynamicColorBW];
			cell.textLabel.text = TGLoc(@"SELECT_FAKE_LOCATION_TITLE");

			NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
			CGFloat savedLongitude = [defaults floatForKey:FAKE_LONGITUDE_KEY];
			CGFloat savedLatitude = [defaults floatForKey:FAKE_LATITUDE_KEY];

			NSString *savedCord = savedCord = [NSString stringWithFormat:@"lon :%f\nlat :%f", savedLongitude ? : 0, savedLatitude ? : 0];

			cell.textLabel.numberOfLines = 0;
			cell.detailTextLabel.text = savedCord;
		}
		cell.detailTextLabel.numberOfLines = 0;
		return cell;
	}

	if (indexPath.section == 5) { // Language
		cell = [self normalCellFromTableView:tableView];
		if (indexPath.row == 0) {
			cell.textLabel.text = @"Change Language";
			cell.detailTextLabel.text = @"";
			cell.imageView.image = [UIImage systemImageNamed:@"globe"];
			cell.imageView.tintColor = [self dynamicColorBW];
			cell.imageView.layer.cornerRadius = 40/8;
			cell.imageView.layer.masksToBounds = YES;
			cell.accessoryView = nil;

			cell.textLabel.numberOfLines = 0;
			cell.detailTextLabel.numberOfLines = 0;
			return cell;
		}
	}

    return cell;
}

# pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (indexPath.section == MISC && indexPath.row == 4) {
		[self showAccentColorSelector];
		return;
	}

	if (indexPath.section == FILE_FIXER) { // File Picker Fix
		if (indexPath.row == 1) {
			[self clearFilePickerFixCache];
		}
	}

	if (indexPath.section == FAKE_LOCATION) { // Fake Location
		if (indexPath.row == 1) {
			[self showLocationSelector];
		}
	}

	if (indexPath.section == LANGUAGE) { // Language
		if (indexPath.row == 0) {
			[self showLanguageSelector];
		}
	}
}

- (void)switchChanged:(UISwitch *)sender {
    NSInteger adjustedTag = sender.tag - 1000;
    NSInteger section = adjustedTag / 1000;
    NSInteger row = adjustedTag % 1000;

    NSIndexPath *indexPath = [NSIndexPath indexPathForRow:row inSection:section];
    NSString *switchKey = [self switchKeyForIndexPath:indexPath];

    if (switchKey) {
        [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:switchKey];
    }
}

- (NSString *)switchKeyForIndexPath:(NSIndexPath *)indexPath {
    switch (indexPath.section) {
        case 0:
            switch (indexPath.row) {
                case 0: return kDisableOnlineStatus;
                case 1: return kDisableTypingStatus;
                case 2: return kDisableRecordingVideoStatus;
                case 3: return kDisableUploadingVideoStatus;
                case 4: return kDisableRecordingVoiceStatus;
                case 5: return kDisableUploadingVoiceStatus;
                case 6: return kDisableUploadingPhotoStatus;
                case 7: return kDisableUploadingFileStatus;
                case 8: return kDisableChoosingLocationStatus;
                case 9: return kDisableChoosingContactStatus;
                case 10: return kDisablePlayingGameStatus;
                case 11: return kDisableRecordingRoundVideoStatus;
                case 12: return kDisableUploadingRoundVideoStatus;
                case 13: return kDisableSpeakingInGroupCallStatus;
                case 14: return kDisableChoosingStickerStatus;
                case 15: return kDisableEmojiInteractionStatus;
                case 16: return kDisableEmojiAcknowledgementStatus;
                default: return nil;
            }
        case 1:
            switch (indexPath.row) {
                case 0: return kDisableMessageReadReceipt;
                case 1: return kDisableStoriesReadReceipt;
                default: return nil;
            }
        case 2:
            switch (indexPath.row) {
                case 0: return kDisableAllAds;
                case 1: return kDisableForwardRestriction;
                case 2: return kEnableOLEDTheme;
                case 3: return kEnableFastDownload;
                default: return nil;
            }
        case 3:
            switch (indexPath.row) {
                case 0: return FILE_PICKER_FIX_KEY;
                default: return nil;
            }
        case 4:
            switch (indexPath.row) {
                case 0: return FAKE_LOCATION_ENABLED_KEY;
                default: return nil;
            }
        default:
            return nil;
    }
}

- (NSString *)sizeOfUglyFileFixDirectory {
	NSString *uglyFixDirectory = [NSTemporaryDirectory() stringByAppendingPathComponent:FILE_PICKER_PATH];

    // Calculate size of it recursively
    unsigned long long totalSize = 0;
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSArray *contents = [fileManager subpathsAtPath:uglyFixDirectory];

    for (NSString *path in contents) {
        NSString *fullPath = [uglyFixDirectory stringByAppendingPathComponent:path];
        BOOL isDirectory;
        if ([fileManager fileExistsAtPath:fullPath isDirectory:&isDirectory]) {
            if (!isDirectory) {
                NSDictionary *attributes = [fileManager attributesOfItemAtPath:fullPath error:nil];
                totalSize += [attributes fileSize];
            }
        }
    }

    // Format the size into MB or GB
    NSString *formattedSize;
    if (totalSize >= 1024 * 1024 * 1024) { // if the size is >= 1GB
        formattedSize = [NSString stringWithFormat:@"%.2f GB", totalSize / (1024.0 * 1024.0 * 1024.0)];
    } else {
        formattedSize = [NSString stringWithFormat:@"%.2f MB", totalSize / (1024.0 * 1024.0)];
    }
	return formattedSize;
}



- (void)showAccentColorSelector {
	UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Accent Color"
		message:@"Select an accent color (tap Apply to restart and apply everywhere)"
		preferredStyle:UIAlertControllerStyleActionSheet];
	NSArray<NSArray<NSString *> *> *options = @[
		@[@"Default", @"default"],
		@[@"Blue", @"blue"],
		@[@"Purple", @"purple"],
		@[@"Pink", @"pink"],
		@[@"Red", @"red"],
		@[@"Orange", @"orange"],
		@[@"Green", @"green"],
		@[@"Teal", @"teal"],
		@[@"Gold", @"gold"],
		@[@"Monochrome", @"mono"]
	];
	for (NSArray<NSString *> *opt in options) {
		[sheet addAction:[UIAlertAction actionWithTitle:opt[0] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
			[[NSUserDefaults standardUserDefaults] setObject:opt[1] forKey:kAccentColorKey];
			[self.tableView reloadSections:[NSIndexSet indexSetWithIndex:MISC] withRowAnimation:UITableViewRowAnimationAutomatic];
		}]];
	}
	[sheet addAction:[UIAlertAction actionWithTitle:TGLoc(@"CANCEL") style:UIAlertActionStyleCancel handler:nil]];
	sheet.popoverPresentationController.sourceView = self.view;
	[self presentViewController:sheet animated:YES completion:nil];
}

- (void)showLanguageSelector {
	LanguageSelector *ui = [LanguageSelector new];
	UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:ui];
	[self presentViewController:navVC animated:YES completion:nil];
}

- (void)showLocationSelector {
	LocationSelector *ui = [LocationSelector new];
	UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:ui];
	[self presentViewController:navVC animated:YES completion:nil];
}

- (void)clearFilePickerFixCache {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:TGLoc(@"CACHE_CLEAR_WARNING_TITLE")
                                                                   message:TGLoc(@"CACHE_CLEAR_WARNING_MESSAGE")
                                                            preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction *okAction = [UIAlertAction actionWithTitle:TGLoc(@"OK")
                                                       style:UIAlertActionStyleDestructive
                                                     handler:^(UIAlertAction *action) {
        NSString *uglyFixDirectory = [NSTemporaryDirectory() stringByAppendingPathComponent:@"TGExtraFileFixUsingSomeUglyHacks"];

        NSError *error = nil;
        [[NSFileManager defaultManager] removeItemAtPath:uglyFixDirectory error:&error];

        if (error) {
            NSLog(@"Failed to remove cache directory: %@", error.localizedDescription);
        } else {
            NSLog(@"Successfully cleared cache: %@", uglyFixDirectory);
        }

		self.cacheSize = @"Cleared";

        // Reload section or row as needed
        dispatch_async(dispatch_get_main_queue(), ^{
            NSIndexSet *section = [NSIndexSet indexSetWithIndex:FILE_FIXER];
            [self.tableView reloadSections:section withRowAnimation:UITableViewRowAnimationAutomatic];
        });
    }];

    UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:TGLoc(@"CANCEL")
                                                           style:UIAlertActionStyleCancel
                                                         handler:nil];

    [alert addAction:cancelAction];
    [alert addAction:okAction];

    [self presentViewController:alert animated:YES completion:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:@"LanguageChangedNotification" object:nil];

	[[NSNotificationCenter defaultCenter] removeObserver:self name:@"TGExtralocationChanged" object:nil];

}

@end
