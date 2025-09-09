import gleam/dict.{type Dict}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result

pub opaque type Iterator(a) {
  Iterator(next: fn() -> Option(#(a, Iterator(a))))
}

pub fn from_list(list: List(a)) -> Iterator(a) {
  case list {
    [] -> Iterator(fn() { None })
    [x, ..rest] -> Iterator(fn() { Some(#(x, from_list(rest))) })
  }
}

pub fn from_dict(dict: Dict(a, b)) -> Iterator(#(a, b)) {
  dict
  |> dict.to_list
  |> from_list
}

pub fn next(it: Iterator(a)) -> Option(#(a, Iterator(a))) {
  it.next()
}

pub fn done(it: Iterator(a)) -> Bool {
  case it.next() {
    None -> True
    Some(_) -> False
  }
}

pub fn skip(it: Iterator(a), count: Int) -> Iterator(a) {
  case count {
    0 -> it
    n ->
      Iterator(fn() {
        case it.next() {
          None -> None
          Some(#(_, rest)) -> skip(rest, n - 1).next()
        }
      })
  }
}

pub fn nth(it: Iterator(a), n: Int) -> Option(a) {
  case it.next() {
    None -> None
    Some(#(v, rest)) ->
      case n {
        0 -> Some(v)
        _ -> nth(rest, n - 1)
      }
  }
}

pub fn fold(it: Iterator(a), acc: b, f: fn(b, a) -> b) -> b {
  case it.next() {
    None -> acc
    Some(#(v, rest)) -> fold(rest, f(acc, v), f)
  }
}

pub fn for_each(it: Iterator(a), f: fn(a) -> Nil) -> Nil {
  case it.next() {
    None -> Nil
    Some(#(v, rest)) -> {
      f(v)
      for_each(rest, f)
    }
  }
}

pub fn map(it: Iterator(a), f: fn(a) -> b) -> Iterator(b) {
  Iterator(fn() {
    case it.next() {
      None -> None
      Some(#(v, rest)) -> Some(#(f(v), map(rest, f)))
    }
  })
}

pub fn filter(it: Iterator(a), f: fn(a) -> Bool) -> Iterator(a) {
  Iterator(fn() {
    case it.next() {
      None -> None
      Some(#(v, rest)) ->
        case f(v) {
          True -> Some(#(v, filter(rest, f)))
          False -> filter(rest, f).next()
        }
    }
  })
}

pub fn map_values(it: Iterator(#(k, v)), f: fn(v) -> w) -> Iterator(#(k, w)) {
  map(it, fn(pair) {
    let #(k, v) = pair
    #(k, f(v))
  })
}

pub fn filter_values(
  it: Iterator(#(k, v)),
  f: fn(v) -> Bool,
) -> Iterator(#(k, v)) {
  filter(it, fn(pair) {
    let #(_, v) = pair
    f(v)
  })
}

pub fn take(it: Iterator(a), count: Int) -> Iterator(a) {
  case count {
    0 -> Iterator(fn() { None })
    _ -> {
      Iterator(fn() {
        case it.next() {
          None -> None
          Some(#(v, rest)) -> Some(#(v, take(rest, count - 1)))
        }
      })
    }
  }
}

pub fn take_while(it: Iterator(a), f: fn(a) -> Bool) -> Iterator(a) {
  Iterator(fn() {
    case it.next() {
      None -> None
      Some(#(v, rest)) ->
        case f(v) {
          True -> Some(#(v, take_while(rest, f)))
          False -> None
        }
    }
  })
}

pub fn any(it: Iterator(a), f: fn(a) -> Bool) -> Bool {
  case it.next() {
    None -> False
    Some(#(v, rest)) -> f(v) || any(rest, f)
  }
}

pub fn all(it: Iterator(a), f: fn(a) -> Bool) -> Bool {
  case it.next() {
    None -> False
    Some(#(v, rest)) -> f(v) && all(rest, f)
  }
}

pub fn find(it: Iterator(a), f: fn(a) -> Bool) -> Option(a) {
  case it.next() {
    None -> None
    Some(#(v, rest)) ->
      case f(v) {
        True -> Some(v)
        False -> find(rest, f)
      }
  }
}

pub fn chain(left: Iterator(a), right: Iterator(a)) -> Iterator(a) {
  Iterator(fn() {
    case left.next() {
      None -> right.next()
      Some(#(v, rest)) -> Some(#(v, chain(rest, right)))
    }
  })
}

pub fn zip(it1: Iterator(a), it2: Iterator(b)) -> Iterator(#(a, b)) {
  Iterator(fn() {
    case it1.next(), it2.next() {
      Some(#(a, rest1)), Some(#(b, rest2)) ->
        Some(#(#(a, b), zip(rest1, rest2)))
      _, _ -> None
    }
  })
}

pub fn enumerate(it: Iterator(a), start: Int) -> Iterator(#(Int, a)) {
  Iterator(fn() {
    case it.next() {
      None -> None
      Some(#(v, rest)) -> Some(#(#(start, v), enumerate(rest, start + 1)))
    }
  })
}

pub fn count(it: Iterator(a)) -> Int {
  fold(it, 0, fn(acc, _) { acc + 1 })
}

pub fn naturals(start: Int) -> Iterator(Int) {
  Iterator(fn() { Some(#(start, naturals(start + 1))) })
}

pub fn cycle(list: List(a)) -> Iterator(a) {
  case list {
    [] -> Iterator(fn() { None })
    // cycling empty list = empty iterator
    _ -> cycle_inner(list, list)
  }
}

fn cycle_inner(original: List(a), remaining: List(a)) -> Iterator(a) {
  case remaining {
    [] -> cycle_inner(original, original).next |> Iterator
    [x, ..rest] -> Iterator(fn() { Some(#(x, cycle_inner(original, rest))) })
  }
}

pub fn partition(it: Iterator(a), f: fn(a) -> Bool) -> #(List(a), List(a)) {
  case it.next() {
    None -> #([], [])
    Some(#(v, rest)) -> {
      let #(left, right) = partition(rest, f)
      case f(v) {
        True -> #([v, ..left], right)
        False -> #(left, [v, ..right])
      }
    }
  }
}

pub fn partition_result(it: Iterator(Result(a, b))) -> #(List(a), List(b)) {
  partition(it, result.is_ok)
  |> fn(values) {
    let #(oks, errors) = values
    let oks =
      list.filter_map(oks, fn(res) {
        case res {
          Ok(v) -> Ok(v)
          e -> e
        }
      })
    let errors =
      list.filter_map(errors, fn(res) {
        case res {
          Error(e) -> Ok(e)
          v -> Error(v)
        }
      })

    #(oks, errors)
  }
}

pub fn to_list(it: Iterator(a)) -> List(a) {
  case it.next() {
    None -> []
    Some(#(v, rest)) -> [v, ..to_list(rest)]
  }
}

pub fn to_dict(it: Iterator(#(a, b))) -> Dict(a, b) {
  case it.next() {
    None -> dict.new()
    Some(#(#(k, v), rest)) -> dict.insert(to_dict(rest), k, v)
  }
}
