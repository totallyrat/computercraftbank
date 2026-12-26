# Outdated tests

FoxyOS 19 redrew every screen, and these scripts tap buttons and look for
words that are no longer there. They are not run by `tools/run_tests.sh`.

What stands in for them: `host_ui_walk_test.lua` taps through every app and
device at random and fails if anything stops, `host_paying_test.lua` spends
money through the real screens and checks the Bank, and
`host_typing_test.lua` types a long message. What the Bank and the servers do
is still covered by their own tests, which did not change.

To bring one back: move it to `tests/`, run it with `TRACE=1`, and give it
the names of the new buttons.
