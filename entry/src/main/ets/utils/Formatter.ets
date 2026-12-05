export class Formatter {
  static pad(value: number): string {
    return value < 10 ? '0' + value.toString() : value.toString();
  }

  static time(ms: number): string {
    const d = new Date(ms);
    return Formatter.pad(d.getHours()) + ':' + Formatter.pad(d.getMinutes());
  }

  static timeWithSeconds(ms: number): string {
    const d = new Date(ms);
    return Formatter.pad(d.getHours()) + ':' + Formatter.pad(d.getMinutes()) + ':' + Formatter.pad(d.getSeconds());
  }

  static date(ms: number): string {
    const d = new Date(ms);
    return d.getFullYear().toString() + '-' + Formatter.pad(d.getMonth() + 1) + '-' + Formatter.pad(d.getDate());
  }

  static dateTime(ms: number): string {
    return Formatter.date(ms) + ' ' + Formatter.time(ms);
  }

  static monthDay(ms: number): string {
    const d = new Date(ms);
    return Formatter.pad(d.getMonth() + 1) + '/' + Formatter.pad(d.getDate());
  }

  static number(value: number, digits: number): string {
    return value.toFixed(digits);
  }

  static light(value: number): string {
    if (value >= 10000) {
      return (value / 1000).toFixed(1) + 'k';
    }
    return Math.round(value).toString();
  }

  static duration(minutes: number): string {
    const total = Math.max(0, Math.round(minutes));
    if (total < 60) {
      return total.toString() + ' 分钟';
    }
    const hours = Math.floor(total / 60);
    const mins = total % 60;
    if (mins === 0) {
      return hours.toString() + ' 小时';
    }
    return hours.toString() + ' 小时 ' + mins.toString() + ' 分钟';
  }

  static days(value: number): string {
    return Math.max(0, Math.floor(value)).toString() + ' 天';
  }

  static percent(value: number): string {
    return Math.round(value).toString() + '%';
  }

  static signed(value: number, digits: number): string {
    const text = value.toFixed(digits);
    if (value > 0) {
      return '+' + text;
    }
    return text;
  }
}
