# Gmail Behavior Compatibility

## Barewords After Operator Values

In Gmail, barewords (unquoted text) that follow an operator value are **separate search terms**. Only the first token after the colon belongs to the operator, and our parser does the same.

An earlier version of the parser collected all barewords into the operator value, and this document used to describe that as Gmail's behavior. It was not. See `GREEDY_VS_NON_GREEDY_TOKENIZATION.md` for the change.

## Examples

| Query | Parsed As |
|-------|-----------|
| `label:Cora/Google Drive label:Notes` | `label: "Cora/Google"`, `"Drive"`, `label: "Notes"` |
| `subject:urgent meeting important` | `subject: "urgent"`, `"meeting"`, `"important"` |
| `label:test one two three label:another` | `label: "test"`, `"one"`, `"two"`, `"three"`, `label: "another"` |
| `subject:urgent meeting OR subject:important call` | (`subject: "urgent"`, `"meeting"`) OR (`subject: "important"`, `"call"`) |
| `in:anywhere movie` | `in: "anywhere"`, `"movie"` |

## Values of More Than One Word

Use quotes if the words have to follow each other, or parentheses if they don't:

```ruby
GmailSearchSyntax.parse!('label:"Cora/Google Drive"')
# => #<Operator label: "Cora/Google Drive">

GmailSearchSyntax.parse!("subject:(dinner movie)")
# => #<Operator subject: #<And #<LooseWord "dinner"> AND #<LooseWord "movie">>>
```

Hyphens do not end the value, so `label:work-projects` needs no quotes.

## Testing

Tests verifying this in `test/gmail_search_syntax_test.rb`:
- `test_in_anywhere`
- `test_label_with_space_separated_value_gmail_behavior`
- `test_subject_with_barewords_gmail_behavior`
- `test_multiple_barewords_between_operators_gmail_behavior`
- `test_barewords_stop_at_special_operators`
- `test_barewords_with_mixed_tokens`
