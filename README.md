# iterators

[![Package Version](https://img.shields.io/hexpm/v/iterators)](https://hex.pm/packages/iterators)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/iterators/)
![Erlang-compatible](https://img.shields.io/badge/target-erlang-b83998)
![JavaScript-compatible](https://img.shields.io/badge/target-javascript-f1e05a)

```sh
gleam add iterators@1
```
```gleam
import iterators

pub fn main() {
  echo iterators.cycle([1, 2, 3, 4])
    |> iterators.take(8)
    |> iterators.enumerate(0)
    |> iterators.map(fn(pair) {
      let #(idx, v) = pair
      idx + v * 2
    })
    |> iterators.to_list
}
```

Further documentation can be found at <https://hexdocs.pm/iterators>.
