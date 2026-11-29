# Inside the Unix-like domain the concern is the directory and the class is the file

date: 2026-09-12
scope: unixlike
status: accepted
reopen-when: most feature files write into exactly one platform class and no concern spans two, so that a class has become the larger grouping.
source: 959db15:docs/design/unixlike-restructure-study.md § Why the Unix-like domain's shape costs what it does

Keep a program's suppliers, preferences and native configuration together.
A program can contribute to more than one evaluator. A class-first directory
layout would split related changes across several trees.

Program values declare their own ID and selection group. The group directory
organizes related definitions for browsing. Environment modules live in a
separate tree so selection of a session or platform can compose several
programs. Stable import keys preserve list merge order when a program moves
between group directories. See the [module layout](../../architecture.md#unix-like-module-layout).
