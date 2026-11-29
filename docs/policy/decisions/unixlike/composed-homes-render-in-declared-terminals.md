# Hosts coordinate terminal appearance

date: 2026-09-05
scope: unixlike
status: accepted
issue: #156

A consumer can use the same home in different terminals. A fixed theme for an
application depends on the palette and background of the terminal displaying
it. The host owns coordinated palette choices for its terminals, Zellij and
other terminal applications. A reusable program can follow terminal ANSI
colors or offer a named preference. Windows terminal settings remain part of
the independent Windows configuration.
