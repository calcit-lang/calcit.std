use rand::prelude::*;

use cirru_edn::Edn;

pub fn rand_number(n: f64) -> f64 {
  let mut rng = rand::thread_rng();
  let y: f64 = rng.r#gen(); // generates a float between 0 and 1
  y * n
}

fn validate_finite_number(value: f64, name: &str) -> Result<f64, String> {
  if !value.is_finite() {
    return Err(format!("{name} expected a finite number, got: {value}"));
  }
  Ok(value)
}

fn validate_finite_integer(value: f64, name: &str) -> Result<f64, String> {
  if !value.is_finite() || value.fract() != 0.0 {
    return Err(format!("{name} expected a finite integer, got: {value}"));
  }
  Ok(value)
}

fn option_number(value: &Edn, name: &str) -> Result<Option<f64>, String> {
  match value {
    Edn::Nil => Ok(None),
    Edn::Number(n) => validate_finite_number(*n, name).map(Some),
    Edn::Enum(option) if option.variant.as_ref() == "none" && option.extra.is_empty() => Ok(None),
    Edn::Enum(option) if option.variant.as_ref() == "some" && option.extra.len() == 1 => match &option.extra[0] {
      Edn::Number(n) => validate_finite_number(*n, name).map(Some),
      inner => Err(format!("{name} expected Option<Number>, got some({inner})")),
    },
    other => Err(format!("{name} expected Option<Number>, got: {other}")),
  }
}

fn option_string(value: &Edn, name: &str) -> Result<Option<String>, String> {
  match value {
    Edn::Nil => Ok(None),
    Edn::Str(s) => Ok(Some(s.to_string())),
    Edn::Enum(option) if option.variant.as_ref() == "none" && option.extra.is_empty() => Ok(None),
    Edn::Enum(option) if option.variant.as_ref() == "some" && option.extra.len() == 1 => match &option.extra[0] {
      Edn::Str(s) => Ok(Some(s.to_string())),
      inner => Err(format!("{name} expected Option<String>, got some({inner})")),
    },
    other => Err(format!("{name} expected Option<String>, got: {other}")),
  }
}

pub fn rand(xs: Vec<Edn>) -> Result<Edn, String> {
  if xs.len() == 2 {
    match (option_number(&xs[0], "rand from")?, option_number(&xs[1], "rand to")?) {
      (None, None) => Ok(Edn::Number(rand_number(100.0))),
      (Some(n), None) => {
        if n < 0.0 {
          return Err(format!("rand expected upper bound >= 0, got: {n}"));
        }
        Ok(Edn::Number(rand_number(n)))
      }
      (Some(from), Some(to)) => {
        if from > to {
          return Err(format!("rand expected from <= to, got: {from}..{to}"));
        }
        let delta = validate_finite_number(to - from, "rand range")?;
        Ok(Edn::Number(from + rand_number(delta)))
      }
      (None, Some(to)) => Err(format!("rand requires from when to is some({to})")),
    }
  } else {
    Err(format!("rand expected 2 numbers: {xs:?}"))
  }
}

pub fn rand_int(xs: Vec<Edn>) -> Result<Edn, String> {
  if xs.len() == 2 {
    match (option_number(&xs[0], "rand-int from")?, option_number(&xs[1], "rand-int to")?) {
      (None, None) => Ok(Edn::Number(rand_number(100.0).floor())),
      (Some(n), None) => {
        let upper = validate_finite_integer(n, "rand-int upper bound")?;
        if upper <= 0.0 {
          return Err(format!("rand-int expected upper bound > 0, got: {upper}"));
        }
        Ok(Edn::Number(rand_number(upper).floor()))
      }
      (Some(from), Some(to)) => {
        let lo = validate_finite_integer(from, "rand-int from")?;
        let hi = validate_finite_integer(to, "rand-int to")?;
        if lo >= hi {
          return Err(format!("rand-int expected from < to, got: {lo}..{hi}"));
        }
        let delta = validate_finite_number(hi - lo, "rand-int range")?;
        Ok(Edn::Number((lo + rand_number(delta)).floor()))
      }
      (None, Some(to)) => Err(format!("rand-int requires from when to is some({to})")),
    }
  } else {
    Err(format!("rand-int expected 2 arguments, got: {xs:?}"))
  }
}

pub fn f64_to_usize(f: f64) -> Result<usize, String> {
  if !f.is_finite() {
    return Err(format!("usize expected a finite non-negative integer, but got: {f}"));
  }
  if f.fract() == 0.0 {
    let exclusive_upper = 2.0_f64.powi(usize::BITS as i32);
    if (0.0..exclusive_upper).contains(&f) {
      Ok(f as usize)
    } else {
      Err(format!("usize expected a non-negative integer in range, but got: {f}"))
    }
  } else {
    Err(format!("cannot extract usize from float: {f}"))
  }
}

pub fn call_nanoid(xs: Vec<Edn>) -> Result<Edn, String> {
  if xs.len() == 2 {
    let size = option_number(&xs[0], "nanoid! size")?.map(f64_to_usize).transpose()?;
    let chars = option_string(&xs[1], "nanoid! chars")?;

    match (size, chars) {
      (None, None) => Ok(Edn::Str(nanoid!().into())),
      (Some(n), None) => Ok(Edn::Str(nanoid!(n).into())),
      (Some(n), Some(s)) => {
        let mut charset: Vec<char> = vec![];
        for c in s.chars() {
          charset.push(c);
        }
        Ok(Edn::Str(nanoid!(n, &charset).into()))
      }
      (None, Some(_)) => Err("nanoid! requires size when chars is present".to_owned()),
    }
  } else {
    Err(format!("nanoid! expected 2 args, got: {xs:?}"))
  }
}

// cheap way creating hex color
pub fn rand_hex_color(_xs: Vec<Edn>) -> Result<Edn, String> {
  let mut rng = rand::thread_rng();
  let y: u32 = rng.r#gen();
  Ok(Edn::str(format!("#{:06x}", y >> 8)))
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
  fn decodes_calcit_option_values() {
    assert_eq!(option_number(&none(), "number").unwrap(), None);
    assert_eq!(option_number(&some(Edn::Number(5.0)), "number").unwrap(), Some(5.0));
    assert_eq!(option_string(&some(Edn::str("abc")), "string").unwrap(), Some("abc".to_owned()));
  }

  #[test]
  fn random_exports_accept_option_arguments() {
    let Edn::Number(value) = rand(vec![some(Edn::Number(10.0)), none()]).unwrap() else {
      panic!("rand should return a number");
    };
    assert!((0.0..10.0).contains(&value));

    assert_eq!(
      call_nanoid(vec![some(Edn::Number(5.0)), some(Edn::str("a"))]).unwrap(),
      Edn::str("aaaaa")
    );
  }

  #[test]
  fn random_exports_reject_non_finite_and_invalid_integer_bounds() {
    for bad in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
      assert!(rand(vec![some(Edn::Number(bad)), none()]).is_err());
      assert!(rand_int(vec![some(Edn::Number(0.0)), some(Edn::Number(bad))]).is_err());
      assert!(call_nanoid(vec![some(Edn::Number(bad)), none()]).is_err());
    }
    assert!(rand(vec![some(Edn::Number(-1.0)), none()]).is_err());
    assert!(rand(vec![some(Edn::Number(10.0)), some(Edn::Number(5.0))]).is_err());
    assert!(rand(vec![some(Edn::Number(-1e308)), some(Edn::Number(1e308))]).is_err());
    assert_eq!(
      rand(vec![some(Edn::Number(5.0)), some(Edn::Number(5.0))]).unwrap(),
      Edn::Number(5.0)
    );

    assert!(rand_int(vec![some(Edn::Number(0.0)), none()]).is_err());
    assert!(rand_int(vec![some(Edn::Number(-5.0)), none()]).is_err());
    assert!(rand_int(vec![some(Edn::Number(1.5)), none()]).is_err());
    assert!(rand_int(vec![some(Edn::Number(1.5)), some(Edn::Number(3.0))]).is_err());
    assert!(rand_int(vec![some(Edn::Number(5.0)), some(Edn::Number(5.0))]).is_err());
    assert!(rand_int(vec![some(Edn::Number(10.0)), some(Edn::Number(5.0))]).is_err());

    assert!(call_nanoid(vec![some(Edn::Number(-1.0)), none()]).is_err());
    assert!(call_nanoid(vec![some(Edn::Number(2.5)), none()]).is_err());
    assert!(f64_to_usize(2.0_f64.powi(usize::BITS as i32)).is_err());
  }
}
