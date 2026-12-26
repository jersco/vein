# What a plain row costs a web app

A new app loaded 797 KB (December 2026). Cut out one at a time, of what a plain row brings and never uses: swipe actions
and the held menu 36 KB, the detail line 3, `flash` 1, a picture from an address 1; letters as a picture, a split view's
chosen row, the turning arrow, the menu arrow and rolling digits 0 each.
Do not try again to link swipe and menu only where an app writes a `RowAction` (tried with Blood 0.0.22): the action has
to hold those functions. A named generic function cannot be kept in a field, and its type cannot name `RowAction`, so it
takes a second struct with copies both ways; the field cannot be `priv`, or apps cannot write `RowAction`; `RowAction`,
`Row` and `Cell` need more bounds; and then the compiler takes a copied action for a borrowed one. No app with an action
ever compiled that way.
