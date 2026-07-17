Output demo.gif

Set Shell "bash"
Set FontSize 16
Set Width 1000
Set Height 560
Set Theme "Dracula"
Set Padding 20
Set TypingSpeed 60ms

Type "gbm"
Enter
Sleep 1s

# nav demo: index 0 -> 5 -> 3
Down 5
Sleep 400ms
Up 2
Sleep 600ms

# filter demo: 16 branches -> "feature" (2 results) -> clear (back to 16, selected stays index 0)
Type "/"
Sleep 300ms
Type "feature"
Sleep 700ms
Enter
Sleep 1200ms

Type "/"
Sleep 300ms
Enter
Sleep 500ms

# selected is now index 0 (bugfix/header-crash) since filtered list had only 2 items.
# move to index 13 (spike/new-cache) for a safe delete
Down 13
Sleep 500ms
Type "d"
Sleep 1200ms

# list is now 15 items (spike/new-cache removed), index 13 is now test/e2e-coverage.
# move down 1 more to wip/refactor-auth (index 14) for a force delete
Down 1
Sleep 500ms
Type "D"
Sleep 900ms
Type "y"
Sleep 1200ms

Type "q"
Sleep 500ms
