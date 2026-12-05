import { Theme } from '../utils/Theme';

@Component
export struct LineChart {
  @Prop values: number[] = [];
  @Prop startLabel: string = '';
  @Prop endLabel: string = '';
  @Prop lineColor: string = Theme.green;
  @Prop fillColor: string = 'rgba(67, 160, 71, 0.16)';
  @Prop @Watch('onRedrawKeyChange') redrawKey: number = 0;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private onRedrawKeyChange(): void {
    this.draw();
  }

  private draw(): void {
    const ctx = this.ctx;
    const width = ctx.width;
    const height = ctx.height;
    ctx.clearRect(0, 0, width, height);
    if (width <= 0 || height <= 0) {
      return;
    }
    const left = 38;
    const right = 10;
    const top = 12;
    const bottom = 22;
    const chartW = width - left - right;
    const chartH = height - top - bottom;

    ctx.strokeStyle = '#EDF2EE';
    ctx.lineWidth = 1;
    for (let i = 0; i <= 4; i++) {
      const y = top + chartH * i / 4;
      ctx.beginPath();
      ctx.moveTo(left, y);
      ctx.lineTo(left + chartW, y);
      ctx.stroke();
    }

    const n = this.values.length;
    if (n < 2) {
      ctx.fillStyle = '#9AA79D';
      ctx.font = '11px sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('暂无足够的历史数据', width / 2, height / 2);
      return;
    }

    let min = this.values[0];
    let max = this.values[0];
    for (let i = 1; i < n; i++) {
      if (this.values[i] < min) {
        min = this.values[i];
      }
      if (this.values[i] > max) {
        max = this.values[i];
      }
    }
    if (max - min < 0.001) {
      max += 1;
      min -= 1;
    }
    const pad = (max - min) * 0.12;
    max += pad;
    min -= pad;

    const pointsX: number[] = [];
    const pointsY: number[] = [];
    for (let i = 0; i < n; i++) {
      pointsX.push(left + chartW * i / (n - 1));
      pointsY.push(top + chartH - (this.values[i] - min) / (max - min) * chartH);
    }

    const gradient = ctx.createLinearGradient(0, top, 0, top + chartH);
    gradient.addColorStop(0, this.fillColor);
    gradient.addColorStop(1, 'rgba(255, 255, 255, 0)');
    ctx.beginPath();
    ctx.moveTo(pointsX[0], top + chartH);
    ctx.lineTo(pointsX[0], pointsY[0]);
    for (let i = 1; i < n; i++) {
      ctx.lineTo(pointsX[i], pointsY[i]);
    }
    ctx.lineTo(pointsX[n - 1], top + chartH);
    ctx.closePath();
    ctx.fillStyle = gradient;
    ctx.fill();

    ctx.beginPath();
    ctx.moveTo(pointsX[0], pointsY[0]);
    for (let i = 1; i < n; i++) {
      ctx.lineTo(pointsX[i], pointsY[i]);
    }
    ctx.strokeStyle = this.lineColor;
    ctx.lineWidth = 2.2;
    ctx.lineJoin = 'round';
    ctx.lineCap = 'round';
    ctx.stroke();

    ctx.beginPath();
    ctx.arc(pointsX[n - 1], pointsY[n - 1], 3.6, 0, Math.PI * 2);
    ctx.fillStyle = this.lineColor;
    ctx.fill();

    ctx.font = '9px sans-serif';
    ctx.fillStyle = '#9AA79D';
    ctx.textAlign = 'right';
    ctx.fillText(max.toFixed(1), left - 6, top + 3);
    ctx.fillText(min.toFixed(1), left - 6, top + chartH + 3);

    if (this.startLabel.length > 0) {
      ctx.textAlign = 'left';
      ctx.fillText(this.startLabel, left, height - 5);
    }
    if (this.endLabel.length > 0) {
      ctx.textAlign = 'right';
      ctx.fillText(this.endLabel, left + chartW, height - 5);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(176)
      .onReady(() => {
        this.draw();
      })
      .onAreaChange((oldArea: Area, newArea: Area) => {
        this.draw();
      })
  }
}
