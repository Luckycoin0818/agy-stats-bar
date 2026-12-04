ObjC.import('Cocoa');
ObjC.import('WebKit');
ObjC.import('Foundation');

var baseDir = ObjC.unwrap($.NSHomeDirectory()) + '/.local/share/agy-stats-bar';
var collectScript = baseDir + '/collect.rb';
var htmlPath = baseDir + '/index.html';

function runCollect() {
  try {
    var task = $.NSTask.alloc.init;
    task.setLaunchPath('/usr/bin/ruby');
    task.setArguments([collectScript]);
    var pipe = $.NSPipe.pipe;
    task.setStandardOutput(pipe);
    task.launch;
    task.waitUntilExit;
    var data = pipe.fileHandleForReading.readDataToEndOfFile;
    var str = $.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding);
    return ObjC.unwrap(str).trim();
  } catch (e) {
    return '';
  }
}

var app = $.NSApplication.sharedApplication;
app.setActivationPolicy($.NSApplicationActivationPolicyAccessory);

var statusItem = $.NSStatusBar.systemStatusBar.statusItemWithLength($.NSSquareStatusItemLength);

function createMenuIcon() {
  var size = $.NSMakeSize(16, 16);
  var img = $.NSImage.alloc.initWithSize(size);
  img.lockFocus;
  $.NSColor.blackColor.setFill;
  // 极简 3 根圆角柱状图图标
  var bars = [
    $.NSMakeRect(2.5, 3, 2.8, 5.5),
    $.NSMakeRect(6.6, 3, 2.8, 10.0),
    $.NSMakeRect(10.7, 3, 2.8, 7.5)
  ];
  for (var i = 0; i < bars.length; i++) {
    var path = $.NSBezierPath.bezierPathWithRoundedRectXRadiusYRadius(bars[i], 1.1, 1.1);
    path.fill;
  }
  img.unlockFocus;
  img.setTemplate(true);
  return img;
}

statusItem.button.image = createMenuIcon();
statusItem.button.title = '';
statusItem.button.toolTip = 'Antigravity 用量统计';

var popover = $.NSPopover.alloc.init;
popover.setContentSize($.NSMakeSize(396, 468));
popover.setBehavior($.NSPopoverBehaviorTransient);
popover.setAnimates(true);

var vc = $.NSViewController.alloc.init;
var webConfig = $.WKWebViewConfiguration.alloc.init;
var webView = $.WKWebView.alloc.initWithFrameConfiguration($.NSMakeRect(0, 0, 396, 468), webConfig);
webView.setValueForKey($.NSNumber.numberWithBool(false), 'drawsBackground');
vc.setView(webView);
popover.setContentViewController(vc);

var fileUrl = $.NSURL.fileURLWithPath(htmlPath);
var dirUrl = $.NSURL.fileURLWithPath(baseDir);
webView.loadFileURLAllowingReadAccessToURL(fileUrl, dirUrl);

function refreshData(openPopover) {
  var jsonStr = runCollect();
  if (jsonStr) {
    try {
      var parsed = JSON.parse(jsonStr);
      if (parsed.today) {
        var costStr = '$' + Number(parsed.today.cost || 0).toFixed(2);
        var hitStr = Number(parsed.today.cache_hit_rate || 0).toFixed(1) + '%';
        statusItem.button.toolTip = '今日费用: ' + costStr + ' · 缓存命中: ' + hitStr;
      }
    } catch (e) {}
  }
  if (openPopover) {
    webView.reloadFromOrigin;
    if (!popover.isShown) {
      app.activateIgnoringOtherApps(true);
      popover.showRelativeToRectOfViewPreferredEdge(
        statusItem.button.bounds,
        statusItem.button,
        $.NSRectEdgeMinY
      );
    }
  }
}

ObjC.registerSubclass({
  name: 'AGYStatsBarDelegate',
  superclass: 'NSObject',
  methods: {
    'togglePopover:': {
      types: ['void', ['id']],
      implementation: function(sender) {
        if (popover.isShown) {
          popover.performClose(sender);
        } else {
          refreshData(true);
        }
      }
    },
    'timerTick:': {
      types: ['void', ['id']],
      implementation: function(timer) {
        refreshData(false);
      }
    }
  }
});

var delegate = $.AGYStatsBarDelegate.alloc.init;
statusItem.button.setTarget(delegate);
statusItem.button.setAction('togglePopover:');

// 首次刷新与每 30 秒定时刷新顶部菜单栏数值
$.NSTimer.scheduledTimerWithTimeIntervalTargetSelectorUserInfoRepeats(
  1.0, delegate, 'timerTick:', null, false
);
$.NSTimer.scheduledTimerWithTimeIntervalTargetSelectorUserInfoRepeats(
  30.0, delegate, 'timerTick:', null, true
);

app.run;
