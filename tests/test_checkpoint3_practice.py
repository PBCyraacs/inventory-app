# Checkpoint 3: a practice test that you can break on purpose, to see what a failed build looks like.
# It passes unless BREAK_ME is true. It checks nothing about the app.
import os


def test_break_me():
    assert os.environ.get("BREAK_ME", "false") != "true", "You broke this on purpose with BREAK_ME=true"
