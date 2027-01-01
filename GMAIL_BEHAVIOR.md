# How Gmail behaves in real life

The [official description](https://support.google.com/mail/answer/7190) leaves a lot open. This is what we know beyond it, and how we know it.

## AROUND

From the official description:

- `holiday AROUND 10 vacation` finds messages which have both words, at most 10 words apart. Either one can come first.
- `"secret AROUND 25 birthday"`, with quotes around all of it, only finds messages where `secret` comes first.

Tried in Gmail:

- `red AROUND 3 blue AROUND 3 green` finds a message with the text `red one two blue one two green`. So more than one `AROUND` in a row is fine, and the words `AROUND` and `3` are not searched for. We did not try a message where the words are too far apart.

Not described and not tried, so these are our assumptions:

- Without a number the distance is 5.
- `AROUND` has to be in capitals. `a around 3 b` searches for four words.
- It binds tighter than `AND` and `OR`: `x a AROUND 3 b` is `x AND (a AROUND 3 b)`.
- Several in a row nest to the left: `(red AROUND 3 blue) AROUND 3 green`.

### How to implement it

If you evaluate the AST yourself, this is a reasonable reading of `Around(left, distance, right)`:

1. Split the subject and the body into words, and do not match across the two.
2. Find all the positions of both operands. A phrase takes up a range of positions, and so does a nested `Around`: from its first word to its last.
3. It is a match if there are at most `distance` words between the end of one and the start of the other, in any order. In `red one two blue` there are 2 words between `red` and `blue`.

Whether Gmail counts the words in between, or the steps from one word to the other (3 in this example), we do not know. It only makes a difference right at the limit.

### What this gem does

| Query | Parser | SQL |
|---|---|---|
| `a AROUND 3 b` | `Around` | Finds nothing, as the condition is `(1 = 0)` |
| `a AROUND 3 b AROUND 3 c` | Nested `Around` | Finds nothing |
| `-(a AROUND 3 b)` | `Not` with an `Around` | Finds **everything**, being the opposite of nothing |
| `"a AROUND 3 b"` | One `ExactWord`, **not** an `Around` | Searches for that literal text |

`LIKE` can't measure the distance between words. With SQLite the way to go would be `NEAR(a b, 3)` of FTS5, and with Postgres `tsquery`, where `<N>` stands for an exact distance and in a fixed order, so you need one for every distance in both directions.

## Tried in a Gmail account

With 8 small messages, in January 2027. `test_finds_what_gmail_finds` has the same messages and queries.

| Query | What Gmail does |
|---|---|
| `apple - banana` | A hyphen with spaces around it is ignored |
| `(-apple banana)`, `{-apple banana}` | A minus right after a bracket negates |
| `(apple OR)` | An `OR` with nothing behind it is ignored |
| `from:` | An operator without a value is ignored |
| `0612345678` | Does not find `612345678` |
| `10:30` | Does not find `room 30 seats 10` |
| `-label:a` | Also finds messages without any labels, and not the ones which have `a` next to another label |
| `label:a label:b` | Finds messages which have both |
| `(label:a OR green)` | Also finds messages without labels |
| `from:someone@example.com` | Only looks at the sender. A message with the address in Cc is **not** found |
| `cc:someone@example.com` | Does find that message |
| `in:INBOX` | Accepted in capitals |
| `in:sent` | Finds messages you sent to yourself |
| `after:MM/DD/YYYY` | The month goes first. Messages of that same day are found |
| `in:anywhere apple` | Can be combined with words |

The three labeled messages did not come up for `in:INBOX`. Most likely labeling them had moved them out of the inbox, as "Move to" does.
