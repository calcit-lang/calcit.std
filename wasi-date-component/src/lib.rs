use chrono::format::{Item, StrftimeItems};
use chrono::{DateTime, Datelike, FixedOffset, LocalResult, SecondsFormat, TimeZone, Timelike, Utc};

wit_bindgen::generate!({
  path: "../wit/date.wit",
  world: "std-date-ops",
});

use exports::calcit::std_date::ops::{DateParts, Guest};

/// Maximum exact integer representable in IEEE-754 `f64` (`2^53 - 1`), matching Calcit `Int64` refinement bounds.
const MAX_SAFE_INTEGER_MS: i64 = 9_007_199_254_740_991;

struct StdDateComponent;

fn timestamp_ms_to_utc(timestamp_ms: i64) -> Result<DateTime<Utc>, String> {
  match Utc.timestamp_millis_opt(timestamp_ms) {
    LocalResult::Single(dt) => Ok(dt),
    LocalResult::None => Err(format!("timestamp-ms out of range: {timestamp_ms}")),
    LocalResult::Ambiguous(a, b) => Err(format!("timestamp-ms ambiguous: {a} / {b}")),
  }
}

fn parse_fixed_offset(offset_minutes: i32) -> Result<FixedOffset, String> {
  let seconds = offset_minutes
    .checked_mul(60)
    .ok_or_else(|| format!("offset-minutes out of range: {offset_minutes}"))?;
  FixedOffset::east_opt(seconds)
    .ok_or_else(|| format!("expected offset-minutes strictly between -1440 and 1440, got: {offset_minutes}"))
}

fn timestamp_ms_to_offset(timestamp_ms: i64, offset_minutes: i32) -> Result<DateTime<FixedOffset>, String> {
  let offset = parse_fixed_offset(offset_minutes)?;
  match offset.timestamp_millis_opt(timestamp_ms) {
    LocalResult::Single(dt) => Ok(dt),
    LocalResult::None => Err(format!("timestamp-ms out of range: {timestamp_ms}")),
    LocalResult::Ambiguous(a, b) => Err(format!("timestamp-ms ambiguous: {a} / {b}")),
  }
}

fn format_with_pattern<Tz: TimeZone>(dt: &DateTime<Tz>, pattern: &str) -> Result<String, String>
where
  Tz::Offset: core::fmt::Display,
{
  let items: Vec<Item<'_>> = StrftimeItems::new(pattern).collect();
  if items.iter().any(|item| matches!(item, Item::Error)) {
    return Err(format!("invalid strftime pattern: {pattern}"));
  }
  let mut out = String::new();
  core::fmt::write(&mut out, format_args!("{}", dt.format_with_items(items.iter())))
    .map_err(|_| format!("failed to format timestamp with pattern: {pattern}"))?;
  Ok(out)
}

fn extract_date_parts<Tz: TimeZone>(dt: &DateTime<Tz>) -> DateParts {
  let date = dt.date_naive();
  let time = dt.time();
  let millisecond = (time.nanosecond() % 1_000_000_000) / 1_000_000;
  DateParts {
    year: date.year(),
    month: date.month(),
    day: date.day(),
    hour: time.hour(),
    minute: time.minute(),
    second: time.second(),
    millisecond,
    weekday_mon0: date.weekday().num_days_from_monday(),
  }
}

fn format_utc_impl(timestamp_ms: i64, pattern: &str) -> Result<String, String> {
  let dt = timestamp_ms_to_utc(timestamp_ms)?;
  format_with_pattern(&dt, pattern)
}

fn format_offset_impl(timestamp_ms: i64, offset_minutes: i32, pattern: &str) -> Result<String, String> {
  let dt = timestamp_ms_to_offset(timestamp_ms, offset_minutes)?;
  format_with_pattern(&dt, pattern)
}

fn to_rfc3339_utc_impl(timestamp_ms: i64) -> Result<String, String> {
  let dt = timestamp_ms_to_utc(timestamp_ms)?;
  Ok(dt.to_rfc3339_opts(SecondsFormat::Millis, true))
}

fn parse_rfc3339_ms_impl(text: &str) -> Result<i64, String> {
  let dt = DateTime::parse_from_rfc3339(text).map_err(|e| format!("invalid RFC 3339 timestamp '{text}': {e}"))?;
  let ms = dt.timestamp_millis();
  if !(-MAX_SAFE_INTEGER_MS..=MAX_SAFE_INTEGER_MS).contains(&ms) {
    return Err(format!("parsed timestamp-ms exceeds safe 53-bit integer range: {ms}"));
  }
  Ok(ms)
}

fn utc_parts_impl(timestamp_ms: i64) -> Result<DateParts, String> {
  let dt = timestamp_ms_to_utc(timestamp_ms)?;
  Ok(extract_date_parts(&dt))
}

fn offset_parts_impl(timestamp_ms: i64, offset_minutes: i32) -> Result<DateParts, String> {
  let dt = timestamp_ms_to_offset(timestamp_ms, offset_minutes)?;
  Ok(extract_date_parts(&dt))
}

impl Guest for StdDateComponent {
  fn format_utc(timestamp_ms: i64, pattern: String) -> Result<String, String> {
    format_utc_impl(timestamp_ms, &pattern)
  }

  fn format_offset(timestamp_ms: i64, offset_minutes: i32, pattern: String) -> Result<String, String> {
    format_offset_impl(timestamp_ms, offset_minutes, &pattern)
  }

  fn to_rfc3339_utc(timestamp_ms: i64) -> Result<String, String> {
    to_rfc3339_utc_impl(timestamp_ms)
  }

  fn parse_rfc3339_ms(text: String) -> Result<i64, String> {
    parse_rfc3339_ms_impl(&text)
  }

  fn utc_parts(timestamp_ms: i64) -> Result<DateParts, String> {
    utc_parts_impl(timestamp_ms)
  }

  fn offset_parts(timestamp_ms: i64, offset_minutes: i32) -> Result<DateParts, String> {
    offset_parts_impl(timestamp_ms, offset_minutes)
  }
}

export!(StdDateComponent);

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn formats_utc_and_offset_and_rfc3339_roundtrip() {
    let ts: i64 = 1_700_000_000_123;
    assert_eq!(to_rfc3339_utc_impl(ts).unwrap(), "2023-11-14T22:13:20.123Z");
    assert_eq!(
      format_utc_impl(ts, "%Y-%m-%d %H:%M:%S%.3f %z").unwrap(),
      "2023-11-14 22:13:20.123 +0000"
    );
    assert_eq!(
      format_offset_impl(ts, 480, "%Y-%m-%d %H:%M:%S%.3f %:z").unwrap(),
      "2023-11-15 06:13:20.123 +08:00"
    );
    assert_eq!(
      format_offset_impl(ts, -300, "%Y-%m-%d %H:%M:%S %:z").unwrap(),
      "2023-11-14 17:13:20 -05:00"
    );
    assert_eq!(parse_rfc3339_ms_impl("2023-11-14T22:13:20.123Z").unwrap(), ts);
    assert_eq!(parse_rfc3339_ms_impl("2023-11-15T06:13:20.123+08:00").unwrap(), ts);
  }

  #[test]
  fn extracts_utc_and_offset_parts_including_negative_timestamps() {
    let ts: i64 = 1_700_000_000_123;
    let utc = utc_parts_impl(ts).unwrap();
    assert_eq!(utc.year, 2023);
    assert_eq!(utc.month, 11);
    assert_eq!(utc.day, 14);
    assert_eq!(utc.hour, 22);
    assert_eq!(utc.minute, 13);
    assert_eq!(utc.second, 20);
    assert_eq!(utc.millisecond, 123);
    assert_eq!(utc.weekday_mon0, 1); // Tuesday

    let plus8 = offset_parts_impl(ts, 480).unwrap();
    assert_eq!(plus8.year, 2023);
    assert_eq!(plus8.month, 11);
    assert_eq!(plus8.day, 15);
    assert_eq!(plus8.hour, 6);
    assert_eq!(plus8.minute, 13);
    assert_eq!(plus8.second, 20);
    assert_eq!(plus8.millisecond, 123);
    assert_eq!(plus8.weekday_mon0, 2); // Wednesday

    let neg = utc_parts_impl(-500).unwrap();
    assert_eq!(neg.year, 1969);
    assert_eq!(neg.month, 12);
    assert_eq!(neg.day, 31);
    assert_eq!(neg.hour, 23);
    assert_eq!(neg.minute, 59);
    assert_eq!(neg.second, 59);
    assert_eq!(neg.millisecond, 500);
    assert_eq!(neg.weekday_mon0, 2); // Wednesday
  }

  #[test]
  fn returns_err_without_panicking_on_invalid_inputs_and_extreme_bounds() {
    assert!(format_utc_impl(0, "%Q").is_err());
    assert!(format_utc_impl(0, "%Y-%m-%").is_err());
    assert!(format_offset_impl(0, 1440, "%Y").is_err());
    assert!(format_offset_impl(0, -1440, "%Y").is_err());
    assert!(format_offset_impl(0, i32::MIN, "%Y").is_err());
    assert!(offset_parts_impl(0, 1440).is_err());
    assert!(parse_rfc3339_ms_impl("not-rfc3339").is_err());
    assert!(parse_rfc3339_ms_impl("2023-02-30T00:00:00Z").is_err());
    assert!(format_utc_impl(i64::MAX, "%Y").is_err());
    assert!(format_utc_impl(i64::MIN, "%Y").is_err());
    assert!(to_rfc3339_utc_impl(i64::MAX).is_err());
    assert!(to_rfc3339_utc_impl(i64::MIN).is_err());
    assert!(utc_parts_impl(i64::MAX).is_err());
    // Year > 9999 and year < 0 in to_rfc3339_utc_impl
    assert!(to_rfc3339_utc_impl(300_000_000_000_000).is_ok());
    assert!(to_rfc3339_utc_impl(-70_000_000_000_000).is_ok());
  }
}
