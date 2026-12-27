import app/sql
import gleam/dynamic/decode
import gleam/list
import gleam/option
import parrot/dev
import sqlight

pub fn main() {
  use on <- sqlight.with_connection("./file.db")

  let #(sql, with) = sql.create_user("danny")
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok(_) =
    sqlight.query(sql, on:, with:, expecting: decode.success(""))

  let #(sql, with, expecting) = sql.count_users()
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok([sql.CountUsers(4)]) =
    sqlight.query(sql, on:, with:, expecting:)

  let #(sql, with, expecting) = sql.get_user_by_username("alice")
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok([
    sql.GetUserByUsername(
      3,
      "alice",
      option.Some(_),
      0.0,
      option.None,
      option.None,
      option.Some(<<31, 128>>),
      option.None,
    ),
  ]) = sqlight.query(sql, on:, with:, expecting:)

  let assert Ok(_) =
    sqlight.exec(
      "insert into posts (title, user_id) values ('a', 1), ('b', 2), ('c', 2)",
      on,
    )

  // `sqlc.slice` expands to one placeholder per list item
  let #(sql, with, expecting) = sql.posts_by_ids([2])
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok([sql.PostsByIds(2), sql.PostsByIds(3)]) =
    sqlight.query(sql, on:, with:, expecting:)

  let #(sql, with, expecting) = sql.posts_by_ids([1, 2])
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok([sql.PostsByIds(1), sql.PostsByIds(2), sql.PostsByIds(3)]) =
    sqlight.query(sql, on:, with:, expecting:)

  let #(sql, with, expecting) = sql.multiple_slices(["a", "b"], [1, 2])
  let with = list.map(with, parrot_to_sqlight)
  let assert Ok([sql.MultipleSlices(1), sql.MultipleSlices(2)]) =
    sqlight.query(sql, on:, with:, expecting:)
}

fn parrot_to_sqlight(param: dev.Param) -> sqlight.Value {
  case param {
    dev.ParamBool(x) -> sqlight.bool(x)
    dev.ParamFloat(x) -> sqlight.float(x)
    dev.ParamInt(x) -> sqlight.int(x)
    dev.ParamString(x) -> sqlight.text(x)
    dev.ParamBitArray(x) -> sqlight.blob(x)
    dev.ParamNullable(x) -> sqlight.nullable(fn(a) { parrot_to_sqlight(a) }, x)
    dev.ParamList(_) -> panic as "sqlite does not implement lists"
    dev.ParamDate(_) -> panic as "date parameter needs to be implemented"
    dev.ParamTimestamp(_) -> panic as "sqlite does not support timestamps"
    dev.ParamDynamic(_) -> panic as "cannot process dynamic parameter"
  }
}
