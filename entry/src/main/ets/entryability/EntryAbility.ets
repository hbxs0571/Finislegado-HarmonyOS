import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';

/**
 * 外壳启动入口。
 * 现阶段只加载书架页——它是本项目的第一个验证页面。
 */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // 全屏必须在 loadContent **之前**设置：页面首次布局就按沉浸式排布，
    // 否则页面已经按安全区内布局完成，事后再改窗口属性不会让根节点上移到 y=0
    // （实测：在 loadContent 回调里调，dumpLayout 里 root 仍停在 [0,137]）。
    try {
      windowStage.getMainWindowSync().setWindowLayoutFullScreen(true)
        .catch((e: Error) => {
          hilog.warn(DOMAIN, TAG, 'setWindowLayoutFullScreen failed: %{public}s', JSON.stringify(e));
        });
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'getMainWindowSync failed: %{public}s', JSON.stringify(e as Error));
    }
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent ok');
      this.applySystemBarStyle(windowStage);
    });
  }

  /**
   * 顶栏做成透明玻璃后，页面内容会顶到状态栏下面。
   * 系统按窗口背景自行判定状态栏文字冷暖，判错时黑字压在深色书上就看不清，
   * 这里显式指定成浅色。setWindowSystemBarProperties 只收字符串色，是整套窗口 API 的口径，
   * 不属于「页面里自造字面色」。
   *
   * 系统栏底色显式给成与页面底色同色（深色主题下 background_primary = #000000）。
   * 不设时系统落默认深灰（实测 #101111），与纯黑页面之间有可见色差，
   * 那一条就是用户报的「上下黑色遮挡」。
   *
   * 未验：浅色主题下这里仍写死 #000000，会与浅色页面形成反差；
   * 要做对得按当前主题取 sys.color.background_primary 的实值，本轮没做。
   *
   * 真沉浸式（layoutFullScreen + 系统栏全透明 + 内容铺到 0）试过并已撤回：
   * HdsNavigation 的 titleBar 在 MINI 模式下高度固定 56vp
   * （@hms.hds.hdsBaseComponent.d.ets:866），装不下「状态栏 136px + 标题行」，
   * 让 Tabs 上移后标题必然压在状态栏上。
   */
  private applySystemBarStyle(windowStage: window.WindowStage): void {
    windowStage.getMainWindow().then((win: window.Window) => {
      // 窗口背景色才是「那条黑边」的真身：
      // setWindowLayoutFullScreen(true) 之后状态栏与手势条底下没有系统自己的底色，
      // 露出来的就是窗口背景（实测默认 #0E0E0E，页面底色 #020202，差 12 阶，
      // 那条灰带就是用户报的「上下黑色遮挡」）。
      // 给成与页面底色同色就连续了。
      // 窗口背景/状态栏文字改成按当前颜色模式取，否则「深色模式条」切到浅色时
      // 这层写死的黑会变成一整片黑边、白图标也压不住浅色页面。
      const isDark: boolean = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      win.setWindowBackgroundColor(isDark ? '#000000' : '#F1F3F5');
      win.setWindowSystemBarProperties({
        statusBarContentColor: isDark ? '#FFFFFF' : '#000000',
        navigationBarContentColor: isDark ? '#FFFFFF' : '#000000',
        statusBarColor: '#00000000',
        navigationBarColor: '#00000000'
      }).catch((e: Error) => {
        hilog.warn(DOMAIN, TAG, 'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(e));
      });
    }).catch((e: Error) => {
      hilog.warn(DOMAIN, TAG, 'getMainWindow failed: %{public}s', JSON.stringify(e));
    });
  }

  /**
   * 深色模式条切了颜色模式之后系统会回调这里。
   * 窗口背景与状态栏文字色是创建时一次性设的，不在这里重设就会停在旧模式上
   * （例如切到浅色后窗口还是一片黑）。
   */
  onConfigurationUpdate(newConfig: Configuration): void {
    hilog.info(DOMAIN, TAG, 'onConfigurationUpdate colorMode=%{public}d', newConfig.colorMode);
    const isDark: boolean = newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    window.getLastWindow(this.context).then((win: window.Window) => {
      win.setWindowBackgroundColor(isDark ? '#000000' : '#F1F3F5');
      win.setWindowSystemBarProperties({
        statusBarContentColor: isDark ? '#FFFFFF' : '#000000',
        navigationBarContentColor: isDark ? '#FFFFFF' : '#000000',
        statusBarColor: '#00000000',
        navigationBarColor: '#00000000'
      }).catch((e: Error) => {
        hilog.warn(DOMAIN, TAG, 'onConfigurationUpdate setWindowSystemBarProperties failed: %{public}s',
          JSON.stringify(e));
      });
    }).catch((e: Error) => {
      hilog.warn(DOMAIN, TAG, 'onConfigurationUpdate getLastWindow failed: %{public}s', JSON.stringify(e));
    });
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'onDestroy');
  }
}
