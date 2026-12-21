/// DateTime<FixedOffset> is used to store time internally
///
use std::collections::HashMap;

use chrono::{DateTime, Datelike, Duration, FixedOffset, Local, LocalResult, NaiveDate, TimeZone, Timelike, Weekday};
use cirru_edn::{Edn, EdnMapView, EdnTag};
use std::ops::Add;

/// calcit represents DateTime in f64
/// nil for no format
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

pub fn now_bang(_args: Vec<Edn>) -> Result<Edn, String> {
  Ok(Edn::Number(Local::now().timestamp_millis() as f64))
}

/// TODO currently only return self, no offset involved yet
pub fn get_timestamp(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 1 {
    match &args[0] {
      Edn::Number(n) => Ok(Edn::Number(*n)),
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

/// nil for no format
pub fn format_time(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 2 {
    let raw_time = match &args[0] {
      Edn::AnyRef(r) => Some(r.clone()),
      Edn::Number(n) => {
        let s = (*n / 1000.0) as i64;
        let ns = ((*n % 1000.0) * 1_000_000.0) as u32;
        match FixedOffset::east_opt(0).unwrap().timestamp_opt(s, ns) {
          LocalResult::Single(time) => {
            if let Edn::AnyRef(r) = Edn::any_ref(time) {
              Some(r)
            } else {
              None
            }
          }
          _ => None,
        }
      }
      Edn::Struct(record) if record.name.as_ref() == "Date" => {
        let mut found = None;
        for entry in &record.pairs {
          if entry.0 == EdnTag::new("date") {
            match &entry.1 {
              Edn::AnyRef(r) => {
                found = Some(r.clone());
              }
              Edn::Number(n) => {
                let s = (*n / 1000.0) as i64;
                let ns = ((*n % 1000.0) * 1_000_000.0) as u32;
                if let LocalResult::Single(time) = FixedOffset::east_opt(0).unwrap().timestamp_opt(s, ns) {
                  #[allow(clippy::collapsible_if)]
                  if let Edn::AnyRef(r) = Edn::any_ref(time) {
                    found = Some(r);
                  }
                }
              }
              _ => {}
            }
            break;
          }
        }
        found
      }
      _ => None,
    };

    match raw_time {
      Some(r) => {
        let v = r.0.read().unwrap();
        if let Some(time) = v.as_any().downcast_ref::<DateTime<FixedOffset>>() {
          match &args[1] {
            Edn::Nil => Ok(Edn::Str(time.to_rfc3339().into())),
            Edn::Enum(option) if option.variant.as_ref() == "none" && option.extra.is_empty() => Ok(Edn::Str(time.to_rfc3339().into())),
            Edn::Enum(option) if option.variant.as_ref() == "some" && option.extra.len() == 1 => match &option.extra[0] {
              Edn::Str(format) => Ok(Edn::Str(time.format(format).to_string().into())),
              value => Err(format!("format-time expected Option<String>, got some({value})")),
            },
            Edn::Str(format) => Ok(Edn::Str(time.format(format).to_string().into())),
            _ => Err(format!("format-time expected Option<String>, got: {args:?}")),
          }
        } else {
          Err(format!("format-time expected DateTime, got: {v:?}"))
        }
      }
      None => Err(format!("format-time expected any-ref, got: {args:?}")),
    }
  } else {
    Err(format!("format-time expected 2 args, got: {args:?}"))
  }
}

/// nil for no format
pub fn extract_time(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 1 {
    match &args[0] {
      Edn::Number(n) => {
        let seconds = (*n / 1000.0) as i64;
        let nanos = ((*n % 1000.0) * 1_000_000.0) as u32;
        match FixedOffset::east_opt(0).unwrap().timestamp_opt(seconds, nanos) {
          LocalResult::Single(time) => extract_time(vec![Edn::any_ref(time)]),
          _ => Err(format!("extract-time expected timestamp, got: {n}")),
        }
      }
      Edn::AnyRef(r) => {
        let v = r.0.read().unwrap();
        if let Some(time) = v.as_any().downcast_ref::<DateTime<FixedOffset>>() {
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

          Ok(Edn::Map(EdnMapView(data)))
        } else {
          Err(format!("extract-time expected DateTime, got: {v:?}"))
        }
      }
      _ => Err(format!("extract-time expected DateTime reference, got: {args:?}")),
    }
  } else {
    Err(format!("extract-time expected 1 arg, got: {args:?}"))
  }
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

/// create date from year/month/day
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

/// create date from year/week/day (weekday: 0=Sunday .. 6=Saturday)
pub fn from_ywd(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    match (&args[0], &args[1], &args[2]) {
      (Edn::Number(y), Edn::Number(w), Edn::Number(d)) => {
        let year = parse_exact_i32(*y, "from-ywd year")?;
        let week = parse_exact_u32(*w, "from-ywd week")?;
        let weekday_digit = parse_exact_u32(*d, "from-ywd weekday")?;
        let weekday = match weekday_digit {
          0 => Weekday::Sun,
          1 => Weekday::Mon,
          2 => Weekday::Tue,
          3 => Weekday::Wed,
          4 => Weekday::Thu,
          5 => Weekday::Fri,
          6 => Weekday::Sat,
          _ => {
            return Err(format!(
              "from-ywd expected integer weekday in 0..=6 (0=Sunday), got: {weekday_digit}"
            ));
          }
        };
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

pub fn add_duration(args: Vec<Edn>) -> Result<Edn, String> {
  if args.len() == 3 {
    let d = match &args[0] {
      Edn::AnyRef(r) => {
        let v = r.0.read().unwrap();
        if let Some(time) = v.as_any().downcast_ref::<DateTime<FixedOffset>>() {
          time.timestamp_millis() as f64
        } else {
          return Err(format!("add-duration expected DateTime, got: {v:?}"));
        }
      }
      Edn::Number(n) => *n,
      a => return Err(format!("add-duration expected date or number, got: {a}")),
    };

    match (&args[1], &args[2]) {
      (Edn::Number(n), Edn::Tag(k)) => {
        let s = (d / 1000.0) as i64;
        let ns = ((d % 1000.0) * 1_000_000.0) as u32;
        let time = match FixedOffset::east_opt(0).unwrap().timestamp_opt(s, ns) {
          LocalResult::Single(d) => d,
          LocalResult::None => return Err(format!("add-duration out of range: {d}")),
          LocalResult::Ambiguous(min_time, max_time) => return Err(format!("add-duration ambiguous: {min_time} {max_time}")),
        };

        match k.arc_str().as_ref() {
          "week" | "weeks" => Ok(Edn::Number(time.add(Duration::weeks(*n as i64)).timestamp_millis() as f64)),
          "day" | "days" => Ok(Edn::Number(time.add(Duration::days(*n as i64)).timestamp_millis() as f64)),
          "h" | "hour" | "hours" => Ok(Edn::Number(time.add(Duration::hours(*n as i64)).timestamp_millis() as f64)),
          "min" | "minute" | "minutes" => Ok(Edn::Number(time.add(Duration::minutes(*n as i64)).timestamp_millis() as f64)),
          "second" | "seconds" => Ok(Edn::Number(time.add(Duration::seconds(*n as i64)).timestamp_millis() as f64)),
          "milli" | "millisecond" | "milliseconds" => {
            Ok(Edn::Number(time.add(Duration::milliseconds(*n as i64)).timestamp_millis() as f64))
          }
          a => Err(format!("unknown duration unit: {a}")),
        }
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

  #[test]
  fn local_result_encodes_ambiguous_variant_distinct_from_single() {
    let tz = FixedOffset::east_opt(0).expect("utc");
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
}
