//! Date/time helpers backed by `chrono`.
//!
//! `Date0` stores a Unix epoch millisecond instant (`f64`).
//! - `now_bang`, `parse_time`, `format_time`, `extract_time`, and `add_duration` operate on UTC instants (`+00:00`).
//! - `format_time_offset`, `extract_time_offset`, `from_ymd_offset`, and `from_ywd_offset` operate at an explicit
//!   `FixedOffset` given in integer minutes east of UTC (use `0` for UTC).
//! - `format_time_local`, `extract_time_local`, `from_ymd`, and `from_ywd` operate in the host `Local` timezone.

use std::collections::HashMap;
use std::fmt::Display;

use chrono::{DateTime, Datelike, Duration, FixedOffset, Local, LocalResult, NaiveDate, Offset, TimeZone, Timelike, Utc, Weekday};
use cirru_edn::{Edn, EdnMapView, EdnTag};

fn utc_offset() -> FixedOffset {
  FixedOffset::east_opt(0).expect("UTC offset +00:00 is always valid")
}

fn parse_exact_i32(value: f64, label: &str) -> Result<i32, String> {
  if !value.is_finite() || value.fract() != 0.0 || value < f64::from(i32::MIN) || value > f64::from(i32::MAX) {
    return Err(format!("{label} expected an exact 32-bit integer, got: {value}"));
  }
  Ok(value as i32)
}

fn parse_exact_u32(value: f64, label: &str) -> Result<u32, String> {
  if !value.is_finite() || value.fract() != 0.0 || value < 0.0 || value > f64::from(u32::MAX) {
    return Err(format!("{label} expected a non-negative integer, got: {value}"));
  }
  Ok(value as u32)
}

fn parse_exact_i64(value: f64, label: &str) -> Result<i64, String> {
  const MAX_EXCLUSIVE_I64_F64: f64 = 9_223_372_036_854_775_808.0; // 2^63
  if !value.is_finite() || value.fract() != 0.0 || value < i64::MIN as f64 || value >= MAX_EXCLUSIVE_I64_F64 {
    return Err(format!("{label} expected an exact 64-bit integer, got: {value}"));
  }
  Ok(value as i64)
}

fn parse_fixed_offset_minutes(value: f64, label: &str) -> Result<FixedOffset, String> {
  let minutes = parse_exact_i32(value, label)?;
  let seconds = minutes
    .checked_mul(60)
    .ok_or_else(|| format!("{label} offset minutes out of range: {minutes}"))?;
  FixedOffset::east_opt(seconds)
    .ok_or_else(|| format!("{label} expected integer offset minutes strictly between -1440 and 1440, got: {minutes}"))
}

fn extract_timestamp_ms(value: &Edn, label: &str) -> Result<f64, String> {
  match value {
    Edn::Number(n) => {
      if !n.is_finite() {
        return Err(format!("{label} expected a finite timestamp in milliseconds, got: {n}"));
      }
      Ok(*n)
    }
    Edn::AnyRef(r) => {
      let v = r.0.read().unwrap();
      if let Some(time) = v.as_any().downcast_ref::<DateTime<FixedOffset>>() {
        Ok(time.timestamp_millis() as f64)
      } else {
        Err(format!("{label} expected DateTime, got: {v:?}"))
      }
    }
    Edn::Struct(record) if record.name.as_ref() == "Date" || record.name.as_ref() == "Date0" => {
      for (field, field_val) in &record.pairs {
        if *field == EdnTag::new("date") {
          return extract_timestamp_ms(field_val, label);
        }
      }
      Err(format!("{label} expected Date struct with :date field, got: {value:?}"))
    }
    other => Err(format!("{label} expected timestamp or Date, got: {other:?}")),
  }
}

fn timestamp_ms_to_secs_nanos(ms: f64, label: &str) -> Result<(i64, u32), String> {
  const MAX_EXCLUSIVE_I64_F64: f64 = 9_223_372_036_854_775_808.0; // 2^63
  if !ms.is_finite() {
    return Err(format!("{label} expected a finite timestamp in milliseconds, got: {ms}"));
  }
  let secs_f64 = (ms / 1000.0).floor();
  if secs_f64 < i64::MIN as f64 || secs_f64 >= MAX_EXCLUSIVE_I64_F64 {
    return Err(format!("{label} timestamp out of range: {ms}"));
  }
  let mut secs = secs_f64 as i64;
  let rem_ms = ms - secs_f64 * 1000.0;
  let mut nanos = (rem_ms * 1_000_000.0).round() as i64;
  if nanos >= 1_000_000_000 {
    secs = secs.checked_add(1).ok_or_else(|| format!("{label} timestamp out of range: {ms}"))?;
    nanos -= 1_000_000_000;
  } else if nanos < 0 {
    secs = secs.checked_sub(1).ok_or_else(|| format!("{label} timestamp out of range: {ms}"))?;
    nanos += 1_000_000_000;
  }
  Ok((secs, nanos as u32))
}

fn timestamp_ms_to_fixed_offset(ms: f64, offset: FixedOffset, label: &str) -> Result<DateTime<FixedOffset>, String> {
  let (secs, nanos) = timestamp_ms_to_secs_nanos(ms, label)?;
  match offset.timestamp_opt(secs, nanos) {
    LocalResult::Single(dt) => Ok(dt),
    LocalResult::None => Err(format!("{label} timestamp out of range: {ms}")),
    LocalResult::Ambiguous(a, b) => Err(format!("{label} timestamp ambiguous: {a} {b}")),
  }
}

fn timestamp_ms_to_local(ms: f64, label: &str) -> Result<DateTime<Local>, String> {
  let (secs, nanos) = timestamp_ms_to_secs_nanos(ms, label)?;
  match Local.timestamp_opt(secs, nanos) {
    LocalResult::Single(dt) => Ok(dt),
    LocalResult::None => Err(format!("{label} timestamp out of range: {ms}")),
    LocalResult::Ambiguous(a, b) => Err(format!("{label} timestamp ambiguous: {a} {b}")),
  }
}

fn format_datetime_with_option<Tz: TimeZone>(time: &DateTime<Tz>, fmt_arg: &Edn, label: &str) -> Result<Edn, String>
where
  Tz::Offset: Display,
{
  match fmt_arg {
    Edn::Nil => Ok(Edn::Str(time.to_rfc3339().into())),
    Edn::Enum(option) if option.variant.as_ref() == "none" && option.extra.is_empty() => Ok(Edn::Str(time.to_rfc3339().into())),
    Edn::Enum(option) if option.variant.as_ref() == "some" && option.extra.len() == 1 => match &option.extra[0] {
      Edn::Str(format) => Ok(Edn::Str(time.format(format).to_string().into())),
      value => Err(format!("{label} expected Option<String>, got some({value})")),
    },
    Edn::Str(format) => Ok(Edn::Str(time.format(format).to_string().into())),
    _ => Err(format!("{label} expected Option<String>, got: {fmt_arg:?}")),
  }
}

fn extract_datetime_components<Tz: TimeZone>(time: &DateTime<Tz>, include_offset: bool) -> Edn {
  #[allow(clippy::mutable_key_type)]
  let mut data: HashMap<Edn, Edn> = HashMap::new();
  data.insert(Edn::tag("year"), Edn::Number(time.date_naive().year() as f64));
  data.insert(Edn::tag("month"), Edn::Number(time.date_naive().month() as f64));
  data.insert(Edn::tag("month0"), Edn::Number(time.date_naive().month0() as f64));
  data.insert(Edn::tag("day"), Edn::Number(time.date_naive().day() as f64));
  data.insert(Edn::tag("hour"), Edn::Number(time.time().hour() as f64));
  data.insert(Edn::tag("minute"), Edn::Number(time.time().minute() as f64));
  data.insert(Edn::tag("second"), Edn::Number(time.time().second() as f64));
  data.insert(
    Edn::tag("weekday"),
    Edn::Number(time.date_naive().weekday().num_days_from_sunday() as f64),
  );
  data.insert(Edn::tag("week"), Edn::Number(time.date_naive().iso_week().week() as f64));
  data.insert(Edn::tag("week0"), Edn::Number(time.date_naive().iso_week().week0() as f64));
  if include_offset {
    let offset_minutes = time.offset().fix().local_minus_utc() / 60;
    data.insert(Edn::tag("offset-minutes"), Edn::Number(offset_minutes as f64));
  }
  Edn::Map(EdnMapView(data))
}

fn parse_weekday_digit(value: f64, label: &str) -> Result<Weekday, String> {
  let weekday_digit = parse_exact_u32(value, label)?;
  match weekday_digit {
    0 => Ok(Weekday::Sun),
    1 => Ok(Weekday::Mon),
    2 => Ok(Weekday::Tue),
    3 => Ok(Weekday::Wed),
    4 => Ok(Weekday::Thu),
    5 => Ok(Weekday::Fri),
    6 => Ok(Weekday::Sat),
    _ => Err(format!(
      "{label} expected integer weekday in 0..=6 (0=Sunday), got: {weekday_digit}"
    )),
  }
}

fn encode_local_result<Tz: TimeZone>(result: LocalResult<DateTime<Tz>>) -> Edn {
  match result {
    LocalResult::None => Edn::enum_value("none", vec![]),
    LocalResult::Single(d) => Edn::enum_value("single", vec![Edn::Number(d.timestamp_millis() as f64)]),
    LocalResult::Ambiguous(d, d2) => Edn::enum_value(
      "ambiguous",
      vec![Edn::Number(d.timestamp_millis() as f64), Edn::Number(d2.timestamp_millis() as f64)],
    ),
  }
}

/// Parse a timestamp string into Unix epoch milliseconds (UTC instant).
/// Pass `Edn::Nil` as format for RFC3339, or a `chrono::strftime` format string including an offset.
pub fn parse_time(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 2 {
    match (&args[0], &args[1]) {
      (Edn::Str(s), Edn::Nil) => match DateTime::parse_from_rfc3339(s) {
        Ok(time) => Ok(Edn::Number(time.timestamp_millis() as f64)),
        Err(e) => Err(format!("parse-time failed, {e}")),
      },
      (Edn::Str(s), Edn::Str(f)) => match DateTime::parse_from_str(s, f) {
        Ok(time) => Ok(Edn::Number(time.timestamp_millis() as f64)),
        Err(e) => Err(format!("parse-time failed, {s} {f} {e}")),
      },
      (_, _) => Err(format!("parse-time expected 2 arguments, got: {args:?}")),
    }
  } else {
    Err(format!("parse-time expected 2 arguments, got: {args:?}"))
  }
}

/// Return the current system instant as Unix epoch milliseconds (UTC).
pub fn now_bang(_args: Vec<Edn>) -> Result<Edn, String> {
  Ok(Edn::Number(Utc::now().timestamp_millis() as f64))
}

/// Extract Unix epoch milliseconds from a timestamp number or `DateTime<FixedOffset>` reference.
pub fn get_timestamp(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 1 {
    match &args[0] {
      Edn::Number(n) => {
        if !n.is_finite() {
          return Err(format!("get-timestamp expected a finite timestamp, got: {n}"));
        }
        Ok(Edn::Number(*n))
      }
      Edn::AnyRef(r) => {
        let v = r.0.read().unwrap();
        if let Some(time) = v.as_any().downcast_ref::<DateTime<FixedOffset>>() {
          Ok((time.timestamp_millis() as f64).into())
        } else {
          Err(format!("get-timestamp expected DateTime, got: {v:?}"))
        }
      }
      _ => Err(format!("get-timestamp expected any-ref, got: {args:?}")),
    }
  } else {
    Err(format!("expected 1 arguments: {args:?}"))
  }
}

/// Format a timestamp or `Date0` in UTC (`+00:00`).
pub fn format_time(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 2 {
    let ms = extract_timestamp_ms(&args[0], "format-time")?;
    let time = timestamp_ms_to_fixed_offset(ms, utc_offset(), "format-time")?;
    format_datetime_with_option(&time, &args[1], "format-time")
  } else {
    Err(format!("format-time expected 2 args, got: {args:?}"))
  }
}

/// Format a timestamp or `Date0` at an explicit `FixedOffset` (integer minutes east of UTC).
pub fn format_time_offset(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    let ms = extract_timestamp_ms(&args[0], "format-time-offset")?;
    let Edn::Number(offset_raw) = &args[2] else {
      return Err(format!("format-time-offset expected offset minutes number, got: {:?}", args[2]));
    };
    let offset = parse_fixed_offset_minutes(*offset_raw, "format-time-offset")?;
    let time = timestamp_ms_to_fixed_offset(ms, offset, "format-time-offset")?;
    format_datetime_with_option(&time, &args[1], "format-time-offset")
  } else {
    Err(format!("format-time-offset expected 3 args, got: {args:?}"))
  }
}

/// Format a timestamp or `Date0` in the host `Local` timezone.
pub fn format_time_local(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 2 {
    let ms = extract_timestamp_ms(&args[0], "format-time-local")?;
    let time = timestamp_ms_to_local(ms, "format-time-local")?;
    format_datetime_with_option(&time, &args[1], "format-time-local")
  } else {
    Err(format!("format-time-local expected 2 args, got: {args:?}"))
  }
}

/// Extract calendar components of a timestamp or `Date0` in UTC (`+00:00`).
pub fn extract_time(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 1 {
    let ms = extract_timestamp_ms(&args[0], "extract-time")?;
    let time = timestamp_ms_to_fixed_offset(ms, utc_offset(), "extract-time")?;
    Ok(extract_datetime_components(&time, false))
  } else {
    Err(format!("extract-time expected 1 arg, got: {args:?}"))
  }
}

/// Extract calendar components (including `:offset-minutes`) at an explicit `FixedOffset` (minutes east of UTC).
pub fn extract_time_offset(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 2 {
    let ms = extract_timestamp_ms(&args[0], "extract-time-offset")?;
    let Edn::Number(offset_raw) = &args[1] else {
      return Err(format!("extract-time-offset expected offset minutes number, got: {:?}", args[1]));
    };
    let offset = parse_fixed_offset_minutes(*offset_raw, "extract-time-offset")?;
    let time = timestamp_ms_to_fixed_offset(ms, offset, "extract-time-offset")?;
    Ok(extract_datetime_components(&time, true))
  } else {
    Err(format!("extract-time-offset expected 2 args, got: {args:?}"))
  }
}

/// Extract calendar components (including `:offset-minutes`) in the host `Local` timezone.
pub fn extract_time_local(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 1 {
    let ms = extract_timestamp_ms(&args[0], "extract-time-local")?;
    let time = timestamp_ms_to_local(ms, "extract-time-local")?;
    Ok(extract_datetime_components(&time, true))
  } else {
    Err(format!("extract-time-local expected 1 arg, got: {args:?}"))
  }
}

/// Create midnight in the host `Local` timezone from year/month/day.
pub fn from_ymd(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    match (&args[0], &args[1], &args[2]) {
      (Edn::Number(y), Edn::Number(m), Edn::Number(d)) => {
        let year = parse_exact_i32(*y, "from-ymd year")?;
        let month = parse_exact_u32(*m, "from-ymd month")?;
        let day = parse_exact_u32(*d, "from-ymd day")?;
        let naive = NaiveDate::from_ymd_opt(year, month, day)
          .ok_or_else(|| format!("from-ymd got out-of-range calendar date: {year}-{month}-{day}"))?
          .and_hms_opt(0, 0, 0)
          .ok_or("from_ymd got none")?;
        Ok(encode_local_result(Local.from_local_datetime(&naive)))
      }
      (a, b, c) => Err(format!("from-ymd expected 3 numbers, got: {a} {b} {c}")),
    }
  } else {
    Err(format!("from-ymd expected 3 args, got: {args:?}"))
  }
}

/// Create midnight at an explicit `FixedOffset` (integer minutes east of UTC) from year/month/day.
/// Fixed offsets are never DST-ambiguous and always return a single epoch millisecond timestamp.
pub fn from_ymd_offset(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 4 {
    match (&args[0], &args[1], &args[2], &args[3]) {
      (Edn::Number(y), Edn::Number(m), Edn::Number(d), Edn::Number(offset_raw)) => {
        let year = parse_exact_i32(*y, "from-ymd-offset year")?;
        let month = parse_exact_u32(*m, "from-ymd-offset month")?;
        let day = parse_exact_u32(*d, "from-ymd-offset day")?;
        let offset = parse_fixed_offset_minutes(*offset_raw, "from-ymd-offset")?;
        let naive = NaiveDate::from_ymd_opt(year, month, day)
          .ok_or_else(|| format!("from-ymd-offset got out-of-range calendar date: {year}-{month}-{day}"))?
          .and_hms_opt(0, 0, 0)
          .ok_or("from-ymd-offset got none")?;
        match offset.from_local_datetime(&naive) {
          LocalResult::Single(dt) => Ok(Edn::Number(dt.timestamp_millis() as f64)),
          _ => Err(format!("from-ymd-offset failed to construct date: {year}-{month}-{day}")),
        }
      }
      _ => Err(format!("from-ymd-offset expected 4 numbers, got: {args:?}")),
    }
  } else {
    Err(format!("from-ymd-offset expected 4 args, got: {args:?}"))
  }
}

/// Create midnight in the host `Local` timezone from ISO year/week/weekday (0=Sunday .. 6=Saturday).
pub fn from_ywd(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    match (&args[0], &args[1], &args[2]) {
      (Edn::Number(y), Edn::Number(w), Edn::Number(d)) => {
        let year = parse_exact_i32(*y, "from-ywd year")?;
        let week = parse_exact_u32(*w, "from-ywd week")?;
        let weekday = parse_weekday_digit(*d, "from-ywd weekday")?;
        match NaiveDate::from_isoywd_opt(year, week, weekday) {
          Some(time) => {
            let naive = time.and_hms_opt(0, 0, 0).ok_or("hms got none")?;
            Ok(encode_local_result(Local.from_local_datetime(&naive)))
          }
          None => Err(format!("from-ywd got invalid args: {year} {week} {weekday}")),
        }
      }
      (a, b, c) => Err(format!("from-ywd expected 3 numbers, got: {a} {b} {c}")),
    }
  } else {
    Err(format!("from-ywd expected 3 args, got: {args:?}"))
  }
}

/// Create midnight at an explicit `FixedOffset` (integer minutes east of UTC) from ISO year/week/weekday.
pub fn from_ywd_offset(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 4 {
    match (&args[0], &args[1], &args[2], &args[3]) {
      (Edn::Number(y), Edn::Number(w), Edn::Number(d), Edn::Number(offset_raw)) => {
        let year = parse_exact_i32(*y, "from-ywd-offset year")?;
        let week = parse_exact_u32(*w, "from-ywd-offset week")?;
        let weekday = parse_weekday_digit(*d, "from-ywd-offset weekday")?;
        let offset = parse_fixed_offset_minutes(*offset_raw, "from-ywd-offset")?;
        let date = NaiveDate::from_isoywd_opt(year, week, weekday)
          .ok_or_else(|| format!("from-ywd-offset got invalid args: {year} {week} {weekday}"))?;
        let naive = date.and_hms_opt(0, 0, 0).ok_or("from-ywd-offset hms got none")?;
        match offset.from_local_datetime(&naive) {
          LocalResult::Single(dt) => Ok(Edn::Number(dt.timestamp_millis() as f64)),
          _ => Err(format!("from-ywd-offset failed to construct date: {year} {week} {weekday}")),
        }
      }
      _ => Err(format!("from-ywd-offset expected 4 numbers, got: {args:?}")),
    }
  } else {
    Err(format!("from-ywd-offset expected 4 args, got: {args:?}"))
  }
}

pub fn add_duration(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    let ms = extract_timestamp_ms(&args[0], "add-duration")?;
    let time = timestamp_ms_to_fixed_offset(ms, utc_offset(), "add-duration")?;

    match (&args[1], &args[2]) {
      (Edn::Number(n), Edn::Tag(k)) => {
        let amount = parse_exact_i64(*n, "add-duration amount")?;
        let delta = match k.arc_str().as_ref() {
          "week" | "weeks" => Duration::try_weeks(amount),
          "day" | "days" => Duration::try_days(amount),
          "h" | "hour" | "hours" => Duration::try_hours(amount),
          "min" | "minute" | "minutes" => Duration::try_minutes(amount),
          "second" | "seconds" => Duration::try_seconds(amount),
          "milli" | "millisecond" | "milliseconds" => Duration::try_milliseconds(amount),
          a => return Err(format!("unknown duration unit: {a}")),
        }
        .ok_or_else(|| format!("add-duration amount out of range: {amount} :{k}"))?;

        let result = time
          .checked_add_signed(delta)
          .ok_or_else(|| format!("add-duration result out of range: {ms} + {amount} :{k}"))?;
        Ok(Edn::Number(result.timestamp_millis() as f64))
      }
      (b, c) => Err(format!("add-duration expected number and keyword, got: {b} {c}")),
    }
  } else {
    Err(format!("add-duration expected 3 args, got: {args:?}"))
  }
}

#[cfg(test)]
mod tests {
  use super::*;

  fn none() -> Edn {
    Edn::enum_value("none", vec![])
  }

  fn some(value: Edn) -> Edn {
    Edn::enum_value("some", vec![value])
  }

  #[test]
  fn local_result_encodes_ambiguous_variant_distinct_from_single() {
    let tz = utc_offset();
    let t1 = tz.timestamp_millis_opt(1_000).single().expect("t1");
    let t2 = tz.timestamp_millis_opt(2_000).single().expect("t2");

    assert_eq!(
      encode_local_result(LocalResult::Ambiguous(t1, t2)),
      Edn::enum_value("ambiguous", vec![Edn::Number(1_000.0), Edn::Number(2_000.0)])
    );
    assert_eq!(
      encode_local_result(LocalResult::Single(t1)),
      Edn::enum_value("single", vec![Edn::Number(1_000.0)])
    );
    assert_eq!(
      encode_local_result::<FixedOffset>(LocalResult::None),
      Edn::enum_value("none", vec![])
    );
  }

  #[test]
  fn from_ywd_validates_weekday_bounds_and_integer_inputs() {
    assert!(from_ywd(vec![Edn::Number(2024.0), Edn::Number(1.0), Edn::Number(1.0)]).is_ok());
    for invalid_day in [7.0, -1.0, 1.5, f64::NAN, f64::INFINITY] {
      assert!(
        from_ywd(vec![Edn::Number(2024.0), Edn::Number(1.0), Edn::Number(invalid_day)]).is_err(),
        "expected invalid weekday {invalid_day} to fail"
      );
    }
    assert!(from_ymd(vec![Edn::Number(2024.0), Edn::Number(2.0), Edn::Number(30.0)]).is_err());
    assert!(from_ymd(vec![Edn::Number(2024.0), Edn::Number(1.5), Edn::Number(1.0)]).is_err());
  }

  #[test]
  fn utc_format_and_extract_handle_pre_epoch_negative_timestamps() {
    // 1969-12-31T23:59:59.500+00:00
    let ms = Edn::Number(-500.0);
    assert_eq!(
      format_time(vec![ms.clone(), some(Edn::str("%Y-%m-%d %H:%M:%S%.3f %z"))]).unwrap(),
      Edn::str("1969-12-31 23:59:59.500 +0000")
    );
    let Edn::Map(parts) = extract_time(vec![ms]).unwrap() else {
      panic!("extract_time should return map");
    };
    assert_eq!(parts.0.get(&Edn::tag("year")), Some(&Edn::Number(1969.0)));
    assert_eq!(parts.0.get(&Edn::tag("month")), Some(&Edn::Number(12.0)));
    assert_eq!(parts.0.get(&Edn::tag("day")), Some(&Edn::Number(31.0)));
    assert_eq!(parts.0.get(&Edn::tag("hour")), Some(&Edn::Number(23.0)));
    assert_eq!(parts.0.get(&Edn::tag("minute")), Some(&Edn::Number(59.0)));
    assert_eq!(parts.0.get(&Edn::tag("second")), Some(&Edn::Number(59.0)));
    assert_eq!(
      format_time(vec![Edn::Number(0.5), some(Edn::str("%f"))]).unwrap(),
      Edn::str("000500000")
    );
    assert_eq!(
      format_time(vec![Edn::Number(-0.5), some(Edn::str("%Y-%m-%d %H:%M:%S.%f"))]).unwrap(),
      Edn::str("1969-12-31 23:59:59.999500000")
    );
  }

  #[test]
  fn fixed_offset_format_extract_and_constructors_are_consistent() {
    // 2024-03-15 00:00:00 +08:00 == 2024-03-14 16:00:00 +00:00
    let ts_plus8 = from_ymd_offset(vec![Edn::Number(2024.0), Edn::Number(3.0), Edn::Number(15.0), Edn::Number(480.0)]).unwrap();
    assert_eq!(
      format_time(vec![ts_plus8.clone(), some(Edn::str("%Y-%m-%d %H:%M %z"))]).unwrap(),
      Edn::str("2024-03-14 16:00 +0000")
    );
    assert_eq!(
      format_time_offset(vec![ts_plus8.clone(), some(Edn::str("%Y-%m-%d %H:%M %z")), Edn::Number(480.0),]).unwrap(),
      Edn::str("2024-03-15 00:00 +0800")
    );
    assert_eq!(
      format_time_offset(vec![ts_plus8.clone(), some(Edn::str("%Y-%m-%d %H:%M %z")), Edn::Number(-300.0),]).unwrap(),
      Edn::str("2024-03-14 11:00 -0500")
    );

    let Edn::Map(parts) = extract_time_offset(vec![ts_plus8, Edn::Number(480.0)]).unwrap() else {
      panic!("extract_time_offset should return map");
    };
    assert_eq!(parts.0.get(&Edn::tag("year")), Some(&Edn::Number(2024.0)));
    assert_eq!(parts.0.get(&Edn::tag("month")), Some(&Edn::Number(3.0)));
    assert_eq!(parts.0.get(&Edn::tag("day")), Some(&Edn::Number(15.0)));
    assert_eq!(parts.0.get(&Edn::tag("hour")), Some(&Edn::Number(0.0)));
    assert_eq!(parts.0.get(&Edn::tag("offset-minutes")), Some(&Edn::Number(480.0)));

    // 2024-W01-1 (Monday) at UTC == 2024-01-01 00:00:00 +00:00
    let ywd_utc = from_ywd_offset(vec![Edn::Number(2024.0), Edn::Number(1.0), Edn::Number(1.0), Edn::Number(0.0)]).unwrap();
    let ymd_utc = from_ymd_offset(vec![Edn::Number(2024.0), Edn::Number(1.0), Edn::Number(1.0), Edn::Number(0.0)]).unwrap();
    assert_eq!(ywd_utc, ymd_utc);
    assert_eq!(ywd_utc, Edn::Number(1_704_067_200_000.0));
  }

  #[test]
  fn local_format_and_extract_succeed_and_include_offset() {
    let ts = Edn::Number(1_704_067_200_000.0);
    let formatted = format_time_local(vec![ts.clone(), none()]).unwrap();
    assert!(matches!(formatted, Edn::Str(_)));
    let Edn::Map(parts) = extract_time_local(vec![ts]).unwrap() else {
      panic!("extract_time_local should return map");
    };
    assert!(parts.0.contains_key(&Edn::tag("year")));
    assert!(parts.0.contains_key(&Edn::tag("offset-minutes")));
  }

  #[test]
  fn rejects_invalid_offsets_and_non_finite_timestamps() {
    for bad in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
      assert!(format_time(vec![Edn::Number(bad), none()]).is_err());
      assert!(extract_time(vec![Edn::Number(bad)]).is_err());
      assert!(add_duration(vec![Edn::Number(bad), Edn::Number(1.0), Edn::tag("days")]).is_err());
    }
    for bad_offset in [1440.0, -1440.0, 1.5, f64::NAN, f64::INFINITY] {
      assert!(format_time_offset(vec![Edn::Number(0.0), none(), Edn::Number(bad_offset)]).is_err());
      assert!(extract_time_offset(vec![Edn::Number(0.0), Edn::Number(bad_offset)]).is_err());
      assert!(
        from_ymd_offset(vec![
          Edn::Number(2024.0),
          Edn::Number(1.0),
          Edn::Number(1.0),
          Edn::Number(bad_offset),
        ])
        .is_err()
      );
    }
    assert!(add_duration(vec![Edn::Number(0.0), Edn::Number(1.5), Edn::tag("days")]).is_err());
    assert!(add_duration(vec![Edn::Number(0.0), Edn::Number(1.0), Edn::tag("centuries")]).is_err());
  }
}
