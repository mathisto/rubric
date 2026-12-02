# How the book is written

This is the working process for writing Rubric's chapters, including the autonomous run that carries the [roadmap](roadmap.md) to its finish line. The [Colophon](../book/colophon.md) describes the same process for readers; this page adds the working rules.

## One chapter, two commits

1. **Plan.** Read the chapter's row in the roadmap and its part of [design.md](design.md). Note any choice design.md doesn't cover.
2. **Prose.** Write the chapter: decision sections first, then one rule per section, each with transcript or program examples whose answers are worked out by hand. The chapter starts with `<!-- prose only -->`. Add it to `book/SUMMARY.md`, run the gate, commit, push.
3. **Code.** Write the implementation into the chapter, under the rule each part carries out, using slots where code grows inside earlier code. Remove the marker. Run `tools/extract.sh`, then the gate, until every example in the book answers exactly as written. Commit, push.
4. **Record.** Update the chapter's status in the roadmap, design.md if anything changed, and the Incipit's status when a milestone lands.

## Making decisions without stopping

- A choice that design.md covers is written as a decision section with its stated status: accepted for Matt's decisions, proposed for drafted ones.
- A choice nobody has made yet is ours to make. Write it as a proposed decision, with the forces and options, and keep going. Add it to design.md under "Drafted".
- Reverse an earlier decision only with a new decision section that points back to it. Never edit an accepted decision silently.
- Stop and ask Matt only for things no rule here allows: credentials, tags, changing the repository's visibility, DNS, deleting anything we didn't create, or a choice that would contradict one of Matt's decisions.

## The gate is the definition of correct

`tools/gate.sh` must pass before every push. It checks the prose, and formats and builds the code. It extracts the book and compares it with `gen`, and checks that every rule has an example or a test. Then it plays every transcript, and builds and checks the program at the end of every chapter.

- An example's answer is worked out from the rules before the code exists. When the code disagrees, decide which one is wrong; never change an answer only to make it pass.
- Every new error code appears in at least one `rubric error` example.
- New words for the prose checks go in `styles/config/vocabularies/Rubric/accept.txt`, and only real words or names.

## Building politely

Builds run on hopper, Matt's workstation, so they must not get in the way.

- Every script in `tools/` lowers its own priority through `tools/polite.sh`: `nice -n 19`, plus the utility class on macOS. A warm gate takes about seven seconds either way.
- `RUBRIC_QUIET=1` runs builds in the background class instead, on the efficiency cores only. It is gentlest and about ten times slower; use it when hopper is busy.
- Never delete `.build/` or Zig's cache in `~/.cache/zig`. A cold gate costs about a minute of processor time; a warm one about six seconds. Together they take under 200 MB.
- Run the gate once per commit, not after every edit. Use `rubric "LINE"` to try a single line.
- CI runs the same gate on GitHub's machines, which costs hopper nothing.
- Anything that runs longer than a few minutes goes in a labeled Rex session on hopper, so Matt can see it.

## Committing and pushing

- Commits are authored as Matt Kelly and carry no AI credit lines of any kind.
- Before every push: `git log --all -i --grep='co-authored-by\|claude\|anthropic'` returns nothing, and the author and committer are Matt.
- Push to both remotes, `origin` (GitHub) and `marge`, once the gate passes. Then check that CI passes and the site shows the change.
- Write commit messages to a file and pass it with `git commit -F -`; an apostrophe inside a quoted shell command has broken messages before.

## Voice

The [Colophon](../book/colophon.md) is the style guide, and Vale enforces its mechanical part. Write as "we"; name Matt instead of using pronouns; prefer plain words; American spelling.
