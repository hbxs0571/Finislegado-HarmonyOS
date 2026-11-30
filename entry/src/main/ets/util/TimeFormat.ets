/**
 * 相对时间格式化。
 *
 * 列表里的时间不该显示成 "2026-11-21 14:32"——用户关心的是「多久以前」，
 * 精确时刻只在详情页才有意义。
 *
 * 阈值按使用直觉定：1 分钟内「刚刚」，1 小时内按分钟，当天按小时，
 * 更早按天，超过 30 天退回日期。H4
 */
export function relativeTime(timestamp: number, now: number = Date.now()): string {
  const diff = now - timestamp;
  if (diff < 0) {
    return '刚刚';
  }
  const minute = 60 * 1000;
  const hour = 60 * minute;
  const day = 24 * hour;

  if (diff < minute) {
    return '刚刚';
  }
  if (diff < hour) {
    return `${Math.floor(diff / minute)} 分钟前`;
  }
  if (diff < day) {
    return `${Math.floor(diff / hour)} 小时前`;
  }
  if (diff < 30 * day) {
    return `${Math.floor(diff / day)} 天前`;
  }
  const date = new Date(timestamp);
  const month = date.getMonth() + 1;
  const dayOfMonth = date.getDate();
  return `${month} 月 ${dayOfMonth} 日`;
}
