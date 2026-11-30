import { FontSize, Radius } from '../theme/Tokens';

/**
 * 半圆进度环（今日阅读目标卡用）。
 *
 * 上游就是 Canvas 手绘（`legado-with-MD3/.../ui/main/home/HomeScreen.kt:1120-1167`）：
 * 轨道 `surfaceContainerHighest`、进度 `primary`、`strokeWidth 14dp`、
 * 起止角 180°→360°（上半圆）、`StrokeCap.Round`。
 *
 * 为什么最终回到 Canvas（走过 Shape + Path 的弯路）：
 * `Shape` 会把 `Path` 的几何包围盒**归一化到组件左上角**，圆头（`LineCapStyle.Round`
 * 向四周各扩 `strokeWidth/2`）永远贴在 Shape 的左/上边界，被切成平口
 * （用户 m17498「这个半圆弧是不是该整体缩小一点？我看他有被裁剪」）。
 * 试过缩半径、加 `ringHeight` 余量、设 `viewPort`，都绕不开这个归一化 ——
 * 因为它按几何 bounds 平移，与留白无关。Canvas 的坐标系就是组件像素本身，
 * 不归一化，圆头四周的留白由圆心位置直接决定。
 */
@Component
export struct GoalRing {
  /** 已完成比例 0..1 */
  @Prop @Watch('onRatioChange') ratio: number = 0;
  /** 环宽（vp） */
  @Prop ringWidth: number = 240;
  /** 线宽（vp）。上游 14dp，本地按用户要求收细到 8vp。 */
  @Prop strokeWidth: number = 8;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  /** 半径：左右各留一整个线宽的余量，圆头才不会被裁 */
  private radius(): number {
    return (this.ringWidth - this.strokeWidth * 2) / 2;
  }

  /** 圆心 y：上方留一个线宽的余量 */
  private centerY(): number {
    return this.radius() + this.strokeWidth;
  }

  /** 画布高：上方留一个线宽、下方留一个线宽 */
  private ringHeight(): number {
    return this.radius() + this.strokeWidth * 2;
  }

  /** 比例变化时重绘 */
  onRatioChange(): void {
    this.draw();
  }

  /**
   * 把系统资源色取成 Canvas 能用的字符串。
   * `ctx.strokeStyle` 不接受 `Resource`，只能给颜色字符串。
   *
   * **必须保留 alpha**：`sys.color.comp_background_tertiary` 这类色本身是半透明白
   * （ARGB 约 `#0DFFFFFF`）。只取低 24 位会把它变成 100% 纯白 —— 实测轨道渲染成
   * 一条刺眼的白弧（用户 m17498 那一版截图可见）。
   */
  private colorOf(res: Resource): string {
    const host: Context | undefined = this.getUIContext().getHostContext();
    if (host === undefined) {
      return 'rgba(0,0,0,0)';
    }
    const argb: number = host.resourceManager.getColorSync(res.id);
    const a: number = (argb >>> 24) & 0xFF;
    const r: number = (argb >>> 16) & 0xFF;
    const g: number = (argb >>> 8) & 0xFF;
    const b: number = argb & 0xFF;
    return `rgba(${r},${g},${b},${(a / 255).toFixed(3)})`;
  }

  private draw(): void {
    const s: number = this.strokeWidth;
    const r: number = this.radius();
    const cx: number = this.ringWidth / 2;
    const cy: number = this.centerY();

    this.ctx.clearRect(0, 0, this.ringWidth, this.ringHeight());
    this.ctx.lineWidth = s;
    this.ctx.lineCap = 'round';

    // 轨道：完整上半圆
    this.ctx.beginPath();
    this.ctx.strokeStyle = this.colorOf($r('sys.color.comp_background_tertiary'));
    this.ctx.arc(cx, cy, r, Math.PI, Math.PI * 2);
    this.ctx.stroke();

    // 进度：从 180° 顺时针走到按比例截断的角度
    const p: number = Math.min(Math.max(this.ratio, 0), 1);
    if (p > 0) {
      this.ctx.beginPath();
      this.ctx.strokeStyle = this.colorOf($r('sys.color.brand'));
      this.ctx.arc(cx, cy, r, Math.PI, Math.PI + Math.PI * p);
      this.ctx.stroke();
    }
  }

  build() {
    Canvas(this.ctx)
      .width(this.ringWidth)
      .height(this.ringHeight())
      .onReady(() => {
        this.draw();
      })
  }
}

/** 目标卡里环中央的文字：两行（「今日 18/30」+「分钟」） */
@Component
export struct GoalRingLabel {
  @Prop text: string = '';
  @Prop unit: string = '分钟';

  build() {
    Column({ space: 2 }) {
      Text(this.text)
        .fontSize(FontSize.TITLE)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
      Text(this.unit)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .borderRadius(Radius.S)
  }
}
