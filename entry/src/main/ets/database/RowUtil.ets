import { relationalStore } from '@kit.ArkData';

export class RowUtil {
  static str(rs: relationalStore.ResultSet, column: string): string {
    const index = rs.getColumnIndex(column);
    if (index < 0) {
      return '';
    }
    return rs.getString(index);
  }

  static num(rs: relationalStore.ResultSet, column: string): number {
    const index = rs.getColumnIndex(column);
    if (index < 0) {
      return 0;
    }
    return rs.getDouble(index);
  }

  static bool(rs: relationalStore.ResultSet, column: string): boolean {
    return RowUtil.num(rs, column) === 1;
  }
}
