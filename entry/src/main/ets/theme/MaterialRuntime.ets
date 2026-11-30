import { deviceInfo } from '@kit.BasicServicesKit';
import { hdsMaterial } from '@kit.UIDesignKit';

/**
 * HDS 能力探测层。
 *
 * 结构参照 qingye-reader 的 ImmersiveMaterialRuntime（只学思路，不抄代码）。
 * 三条硬约束：
 * 1. 不在模块静态初始化时访问 hdsMaterial 的枚举 —— 旧系统可能没有该模块，
 *    import 时求值会崩。所有 hdsMaterial 的求值都发生在函数体内、首次调用时。
 * 2. 探测结果缓存，不每次 build 都调 getSystemMaterialTypes()。
 * 3. 异常一律降级为 false / NONE 并打 warn，不把异常抛到 UI。
 */
export class MaterialRuntime {
  // 顶层静态字段只作类型标注，初值均为 null；不允许写 = hdsMaterial.Xxx.NNN。
  private static resolvedType: hdsMaterial.MaterialType | null = null;
  private static tabsSupported: boolean | null = null;

  /**
   * HDS 页签能力闸。
   *
   * 判据是设备 API 版本 >= 23，不是 HDS 库的版本号：
   * HDS tabs / 悬浮栏 / 系统材质都从 HarmonyOS 6 / API 23 起。
   */
  static supportsHdsTabs(): boolean {
    if (MaterialRuntime.tabsSupported === null) {
      MaterialRuntime.tabsSupported = deviceInfo.sdkApiVersion >= 23;
    }
    return MaterialRuntime.tabsSupported;
  }

  /**
   * 本任务恒返回 true —— 五个 tab 首版固定走 HDS。
   * 留这个函数是为了将来接「底栏样式」设置项时，
   * 把设置值并进来改一处即可（上游 useFloatingBottomBar 默认 false）。
   */
  static useFloatingTabs(): boolean {
    return MaterialRuntime.supportsHdsTabs();
  }

  /** 材质类型：IMMERSIVE 优先，其次 ADAPTIVE，都没有则 NONE。结果缓存。 */
  static materialType(): hdsMaterial.MaterialType {
    if (MaterialRuntime.resolvedType !== null) {
      return MaterialRuntime.resolvedType;
    }
    let picked: hdsMaterial.MaterialType = hdsMaterial.MaterialType.NONE;
    try {
      const types: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
      if (types.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
        picked = hdsMaterial.MaterialType.IMMERSIVE;
      } else if (types.indexOf(hdsMaterial.MaterialType.ADAPTIVE) >= 0) {
        picked = hdsMaterial.MaterialType.ADAPTIVE;
      }
    } catch (e) {
      console.warn('[MaterialRuntime] getSystemMaterialTypes threw: ' + JSON.stringify(e));
    }
    MaterialRuntime.resolvedType = picked;
    return picked;
  }

  /**
   * 材质档位。本任务恒 ADAPTIVE（= 跟随系统）。
   * 将来接到用户档位设置时，在这里把 weak / balanced / high 映射成
   * SMOOTH / GENTLE / EXQUISITE，并按 qingye 的规则处理「弱档设备露出背景」。
   */
  static materialLevel(): hdsMaterial.MaterialLevel {
    return hdsMaterial.MaterialLevel.ADAPTIVE;
  }
}
